// Runs every minute: late payment answers, refunds and phone notifications.
import { adminClient } from "../_shared/admin.ts";
import {
  openBkash,
  sendRefunds,
  settleOpenPayments,
} from "../_shared/payments.ts";
import { sendPushes } from "../_shared/push.ts";

Deno.serve(async (request) => {
  const db = adminClient();
  const { data: allowed } = await db.rpc("is_job_secret", {
    input: request.headers.get("x-job-secret") ?? "",
  });
  if (!allowed) return new Response("Forbidden", { status: 403 });

  const bkash = openBkash(db);
  const jobs = [sendPushes(db)];
  if (bkash) jobs.push(settleOpenPayments(db, bkash), sendRefunds(db, bkash));
  for (const job of await Promise.allSettled(jobs)) {
    if (job.status === "rejected") console.error("job", job.reason);
  }
  return new Response("ok");
});
