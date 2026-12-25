// Starts the bKash payment for a held shift: { booking_id } -> { url }.
// With { booking_id, check: true } it looks whether the payment went through:
// { status }, for when the payer comes back to the app another way.
// At a dummy studio no money is taken: the answer is { status } right away.
import type { SupabaseClient } from "@supabase/supabase-js";
import { adminClient } from "../_shared/admin.ts";
import { openBkash, settle } from "../_shared/payments.ts";

const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
};

const answer = (body: unknown, status = 200) =>
  Response.json(body, { status, headers: cors });

Deno.serve(async (request) => {
  if (request.method === "OPTIONS") {
    return new Response("ok", { headers: cors });
  }
  try {
    const db = adminClient();
    const token = request.headers.get("Authorization")?.replace("Bearer ", "");
    const { data: { user } } = await db.auth.getUser(token ?? "");
    if (!user) return answer({ error: "not_signed_in" }, 401);

    const { booking_id, check } = await request.json();
    const { data: booking } = await db.from("bookings")
      .select(
        "id, status, advance, reference, hold_expires_at, studios(is_dummy)",
      )
      .eq("id", booking_id).eq("artist_id", user.id).maybeSingle();
    if (!booking) return answer({ error: "booking_not_found" }, 404);

    const held = booking.status === "hold" &&
      new Date(booking.hold_expires_at) > new Date();
    // One studio for each booking, which the generated types cannot know.
    const studio = booking.studios as unknown as { is_dummy: boolean };
    if (studio.is_dummy && !check) {
      if (!held) return answer({ error: "hold_expired" }, 409);
      return answer({ status: await payTest(db, booking.id, booking.advance) });
    }

    const bkash = openBkash(db);
    if (!bkash) return answer({ error: "payments_not_set_up" }, 503);

    if (check) {
      const { data: open } = await db.from("payments")
        .select("provider_payment_id")
        .eq("booking_id", booking.id).eq("status", "created");
      for (const payment of open ?? []) {
        await settle(db, bkash, payment.provider_payment_id, false);
      }
      const { data: now } = await db.from("bookings").select("status")
        .eq("id", booking.id).single();
      return answer({ status: now!.status });
    }

    if (!held) return answer({ error: "hold_expired" }, 409);
    const payment = await bkash.create({
      amount: booking.advance,
      invoice: booking.reference,
      payer: booking.reference,
      callbackUrl: `${
        Deno.env.get("SUPABASE_URL")
      }/functions/v1/bkash-callback`,
    });
    const { error } = await db.from("payments").insert({
      booking_id: booking.id,
      provider_payment_id: payment.paymentId,
      amount: booking.advance,
    });
    if (error) throw error;
    return answer({ url: payment.url });
  } catch (e) {
    console.error("checkout", e);
    return answer({ error: "payment_unavailable" }, 502);
  }
});

/** Confirms a booking as if its advance had been paid. */
async function payTest(db: SupabaseClient, booking: string, amount: number) {
  const id = `TEST-${crypto.randomUUID()}`;
  const { error } = await db.from("payments").insert({
    booking_id: booking,
    provider: "test",
    provider_payment_id: id,
    amount,
  });
  if (error) throw error;
  const { data: status, error: failed } = await db.rpc("confirm_payment", {
    payment_ref: id,
    trx: id.slice(0, 13).toUpperCase(),
    paid: amount,
  });
  if (failed) throw failed;
  return status;
}
