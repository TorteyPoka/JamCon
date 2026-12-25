import type { SupabaseClient } from "@supabase/supabase-js";
import { Bkash, bkashConfig, type TokenStore } from "./bkash.ts";

/** bKash with this project's settings, or null when they are not set yet. */
export function openBkash(db: SupabaseClient): Bkash | null {
  const config = bkashConfig();
  return config && new Bkash(config, tokenStore(db));
}

function tokenStore(db: SupabaseClient): TokenStore {
  return {
    async read() {
      const { data } = await db.from("service_tokens").select("token")
        .eq("name", "bkash").gt("expires_at", new Date().toISOString())
        .maybeSingle();
      return data?.token ?? null;
    },
    async write(token, lifetimeSeconds) {
      // Renewed a little early, so that it does not run out during a call.
      const end = Date.now() + (lifetimeSeconds - 120) * 1000;
      await db.from("service_tokens").upsert({
        name: "bkash",
        token,
        expires_at: new Date(end).toISOString(),
      });
    },
  };
}

/**
 * Finds out whether a payment went through and confirms its booking.
 * With [take] the money of an approved payment is taken first. The answer
 * always comes from bKash itself, never from the payer's browser.
 */
export async function settle(
  db: SupabaseClient,
  bkash: Bkash,
  paymentId: string,
  take: boolean,
): Promise<boolean> {
  let result = null;
  if (take) {
    const { data: wanted, error } = await db.rpc("payment_wanted", {
      payment_ref: paymentId,
    });
    if (error) throw error;
    // An answer can get lost after the money was taken, so ask again below.
    if (wanted) result = await bkash.execute(paymentId).catch(() => null);
  }
  result ??= await bkash.query(paymentId);
  if (!result) return false;
  const { data: status, error } = await db.rpc("confirm_payment", {
    payment_ref: paymentId,
    trx: result.trxId,
    paid: result.amount,
  });
  if (error) throw error;
  return status === "confirmed";
}

/** Looks again at payments whose answer never arrived. */
export async function settleOpenPayments(db: SupabaseClient, bkash: Bkash) {
  const ago = (minutes: number) =>
    new Date(Date.now() - minutes * 60_000).toISOString();
  const { data, error } = await db.from("payments")
    .select("provider_payment_id")
    .eq("provider", "bkash").eq("status", "created")
    .lt("created_at", ago(2)).gt("created_at", ago(30));
  if (error) throw error;
  for (const { provider_payment_id: id } of data) {
    await settle(db, bkash, id, false).catch((e) =>
      console.error("settle", id, e)
    );
  }
  await db.from("payments").update({ status: "failed" })
    .eq("status", "created").lt("created_at", ago(30));
}

export async function sendRefunds(db: SupabaseClient, bkash: Bkash) {
  const { data, error } = await db.rpc("claim_refunds");
  if (error) throw error;
  for (const payment of data) {
    try {
      const refund = await bkash.refund({
        paymentId: payment.provider_payment_id,
        trxId: payment.trx_id,
        amount: payment.amount,
        invoice: payment.id,
        reason: payment.refund_reason ?? "refund",
      });
      const { error } = await db.from("payments").update({
        status: "refunded",
        refund_trx_id: refund,
        refunded_at: new Date().toISOString(),
      }).eq("id", payment.id);
      if (error) throw error;
    } catch (e) {
      console.error("refund", payment.id, e); // Tried again in half an hour.
    }
  }
}
