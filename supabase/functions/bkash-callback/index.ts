// bKash sends the payer's browser here afterwards. Settles the payment and
// goes back to the app. The address can be typed by anybody, so nothing in it
// is believed: settle() asks bKash.
import { adminClient } from "../_shared/admin.ts";
import { openBkash, settle } from "../_shared/payments.ts";

const app = Deno.env.get("APP_RETURN_URL") ?? "com.jamcon.app://payment";

Deno.serve(async (request) => {
  const query = new URL(request.url).searchParams;
  const paymentId = query.get("paymentID");
  if (paymentId && query.get("status") === "success") {
    try {
      const db = adminClient();
      const { data: known } = await db.from("payments").select("id")
        .eq("provider_payment_id", paymentId).maybeSingle();
      const bkash = openBkash(db);
      if (known && bkash) await settle(db, bkash, paymentId, true);
    } catch (e) {
      console.error("callback", e); // The app and the timed job look again.
    }
  }
  return new Response(null, { status: 302, headers: { Location: app } });
});
