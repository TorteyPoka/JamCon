import { Bkash } from "../_shared/bkash.ts";
import { settle } from "../_shared/payments.ts";

type Reply = Record<string, string>;

/** A bKash that answers from a script and remembers what it was asked. */
function fake(answers: Record<string, Reply[]>) {
  const calls: { path: string; body: Reply }[] = [];
  let token: string | null = null;
  const http = ((url: string, init: RequestInit) => {
    const path = url.split("/tokenized/checkout/")[1];
    calls.push({ path, body: JSON.parse(init.body as string) });
    const reply = path === "token/grant"
      ? { id_token: "T", expires_in: "3600" }
      : answers[path].shift()!;
    return Promise.resolve(Response.json(reply));
  }) as typeof fetch;
  const bkash = new Bkash(
    {
      baseUrl: "https://x",
      username: "u",
      password: "p",
      appKey: "k",
      appSecret: "s",
    },
    {
      read: () => Promise.resolve(token),
      write: (t) => {
        token = t;
        return Promise.resolve();
      },
    },
    http,
  );
  return { bkash, calls };
}

function equal(actual: unknown, expected: unknown) {
  const [a, b] = [JSON.stringify(actual), JSON.stringify(expected)];
  if (a !== b) throw new Error(`expected ${b}, got ${a}`);
}

const done = { transactionStatus: "Completed", trxID: "TRX", amount: "750.00" };

/** The two database calls settle() makes. */
function database(wanted: boolean) {
  const confirmed: unknown[] = [];
  return {
    confirmed,
    rpc: (name: string, input: unknown) => {
      if (name === "payment_wanted") {
        return Promise.resolve({ data: wanted, error: null });
      }
      confirmed.push(input);
      return Promise.resolve({ data: "confirmed", error: null });
    },
    // deno-lint-ignore no-explicit-any
  } as any;
}

Deno.test("creates a payment and makes one token", async () => {
  const page = { paymentID: "P", bkashURL: "https://pay" };
  const { bkash, calls } = fake({ create: [page, page] });
  const input = {
    amount: 750,
    invoice: "JC-1",
    payer: "JC-1",
    callbackUrl: "c",
  };
  equal(await bkash.create(input), { paymentId: "P", url: "https://pay" });
  await bkash.create(input);
  equal(calls.map((c) => c.path), ["token/grant", "create", "create"]);
  equal(calls[1].body.amount, "750");
});

Deno.test("an approved payment confirms the booking", async () => {
  const db = database(true);
  const { bkash } = fake({ execute: [done] });
  equal(await settle(db, bkash, "P", true), true);
  equal(db.confirmed, [{ payment_ref: "P", trx: "TRX", paid: 750 }]);
});

Deno.test("an unapproved payment does not", async () => {
  const db = database(true);
  const { bkash } = fake({
    execute: [{ statusCode: "2056" }],
    "payment/status": [{ transactionStatus: "Initiated" }],
  });
  equal(await settle(db, bkash, "P", true), false);
  equal(db.confirmed, []);
});

Deno.test("no money is taken once the shift is gone", async () => {
  const { bkash, calls } = fake({
    "payment/status": [{ transactionStatus: "Initiated" }],
  });
  equal(await settle(database(false), bkash, "P", true), false);
  equal(calls.some((c) => c.path === "execute"), false);
});

Deno.test("a refund is not sent twice", async () => {
  const input = {
    paymentId: "P",
    trxId: "T",
    amount: 750,
    invoice: "i",
    reason: "r",
  };
  const first = fake({ "payment/refund": [{}, { refundTrxID: "R" }] });
  equal(await first.bkash.refund(input), "R");
  const again = fake({ "payment/refund": [{ refundTrxID: "R" }] });
  equal(await again.bkash.refund(input), "R");
  equal(again.calls.filter((c) => c.path === "payment/refund").length, 1);
});
