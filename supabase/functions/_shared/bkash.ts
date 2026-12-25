/** bKash Tokenized Checkout, used without a saved agreement. */

export interface BkashConfig {
  baseUrl: string;
  username: string;
  password: string;
  appKey: string;
  appSecret: string;
}

/** Keeps the access token between calls. bKash limits how often one is made. */
export interface TokenStore {
  read(): Promise<string | null>;
  write(token: string, lifetimeSeconds: number): Promise<void>;
}

type Reply = Record<string, string | undefined>;

export class BkashError extends Error {}

/** The settings from the function secrets, or null when they are not there. */
export function bkashConfig(): BkashConfig | null {
  const username = Deno.env.get("BKASH_USERNAME");
  const password = Deno.env.get("BKASH_PASSWORD");
  const appKey = Deno.env.get("BKASH_APP_KEY");
  const appSecret = Deno.env.get("BKASH_APP_SECRET");
  if (!username || !password || !appKey || !appSecret) return null;
  return {
    // Real payments need BKASH_BASE_URL set to the live address on purpose.
    baseUrl: Deno.env.get("BKASH_BASE_URL") ??
      "https://tokenized.sandbox.bka.sh/v1.2.0-beta",
    username,
    password,
    appKey,
    appSecret,
  };
}

export class Bkash {
  constructor(
    private config: BkashConfig,
    private tokens: TokenStore,
    private http: typeof fetch = fetch,
  ) {}

  /** Starts a payment. The payer continues at the returned address. */
  async create(input: {
    amount: number;
    invoice: string;
    payer: string;
    callbackUrl: string;
  }): Promise<{ paymentId: string; url: string }> {
    const reply = await this.call("create", {
      mode: "0011",
      payerReference: input.payer,
      callbackURL: input.callbackUrl,
      amount: String(input.amount),
      currency: "BDT",
      intent: "sale",
      merchantInvoiceNumber: input.invoice,
    });
    if (!reply.paymentID || !reply.bkashURL) throw failure("create", reply);
    return { paymentId: reply.paymentID, url: reply.bkashURL };
  }

  /** Takes the money of a payment that the payer approved. */
  async execute(paymentId: string): Promise<Paid | null> {
    return paid(await this.call("execute", { paymentID: paymentId }));
  }

  /** Whether the money of a payment was taken. */
  async query(paymentId: string): Promise<Paid | null> {
    return paid(await this.call("payment/status", { paymentID: paymentId }));
  }

  /** Pays back in full. Safe to repeat: an earlier refund is found first. */
  async refund(input: {
    paymentId: string;
    trxId: string;
    amount: number;
    invoice: string;
    reason: string;
  }): Promise<string> {
    const id = { paymentID: input.paymentId, trxID: input.trxId };
    const earlier = await this.call("payment/refund", id);
    if (earlier.refundTrxID) return earlier.refundTrxID;
    const reply = await this.call("payment/refund", {
      ...id,
      amount: String(input.amount),
      sku: input.invoice,
      reason: input.reason,
    });
    if (!reply.refundTrxID) throw failure("refund", reply);
    return reply.refundTrxID;
  }

  private async call(path: string, body: Reply): Promise<Reply> {
    return await this.post(path, {
      Authorization: await this.token(),
      "X-APP-Key": this.config.appKey,
    }, body);
  }

  private async token(): Promise<string> {
    const saved = await this.tokens.read();
    if (saved) return saved;
    const reply = await this.post("token/grant", {
      username: this.config.username,
      password: this.config.password,
    }, { app_key: this.config.appKey, app_secret: this.config.appSecret });
    if (!reply.id_token) throw failure("token", reply);
    await this.tokens.write(reply.id_token, Number(reply.expires_in ?? 3600));
    return reply.id_token;
  }

  private async post(
    path: string,
    headers: Record<string, string>,
    body: Reply,
  ): Promise<Reply> {
    const response = await this.http(
      `${this.config.baseUrl}/tokenized/checkout/${path}`,
      {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          Accept: "application/json",
          ...headers,
        },
        body: JSON.stringify(body),
        signal: AbortSignal.timeout(30_000),
      },
    );
    const reply = await response.json().catch(() => null);
    if (!reply) throw new BkashError(`${path}: HTTP ${response.status}`);
    return reply;
  }
}

export interface Paid {
  trxId: string;
  amount: number;
}

function paid(reply: Reply): Paid | null {
  if (reply.transactionStatus !== "Completed" || !reply.trxID) return null;
  return { trxId: reply.trxID, amount: Number(reply.amount) };
}

function failure(step: string, reply: Reply): BkashError {
  const code = reply.statusCode ?? reply.errorCode ?? "";
  const text = reply.statusMessage ?? reply.errorMessage ?? "no answer";
  return new BkashError(`${step}: ${code} ${text}`);
}
