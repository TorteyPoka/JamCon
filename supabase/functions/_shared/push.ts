import type { SupabaseClient } from "@supabase/supabase-js";

interface ServiceAccount {
  project_id: string;
  client_email: string;
  private_key: string;
}

const googleTokens = "https://oauth2.googleapis.com/token";

/** Sends waiting notifications to phones through Firebase. */
export async function sendPushes(
  db: SupabaseClient,
  http: typeof fetch = fetch,
) {
  const json = Deno.env.get("FIREBASE_SERVICE_ACCOUNT");
  if (!json) return;
  const account: ServiceAccount = JSON.parse(json);
  const { data, error } = await db.rpc("claim_pushes");
  if (error) throw error;
  if (data.length === 0) return;

  const access = await accessToken(account, http);
  await Promise.all(data.map(async (push: Record<string, string | null>) => {
    const response = await http(
      `https://fcm.googleapis.com/v1/projects/${account.project_id}/messages:send`,
      {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          Authorization: `Bearer ${access}`,
        },
        body: JSON.stringify({
          message: {
            token: push.token,
            notification: { title: push.title, body: push.body },
            data: { kind: push.kind, booking_id: push.booking_id ?? "" },
            android: { priority: "HIGH" },
          },
        }),
      },
    );
    if (response.ok) return;
    const reason = await response.text();
    if (response.status === 404 || reason.includes("UNREGISTERED")) {
      // The app was removed from that phone.
      await db.from("device_tokens").delete().eq("token", push.token);
    } else {
      console.error("push", response.status, reason);
    }
  }));
}

async function accessToken(
  account: ServiceAccount,
  http: typeof fetch,
): Promise<string> {
  const now = Math.floor(Date.now() / 1000);
  const unsigned = [
    { alg: "RS256", typ: "JWT" },
    {
      iss: account.client_email,
      scope: "https://www.googleapis.com/auth/firebase.messaging",
      aud: googleTokens,
      iat: now,
      exp: now + 3600,
    },
  ].map((part) => base64Url(new TextEncoder().encode(JSON.stringify(part))))
    .join(".");
  const pem = account.private_key.replace(/-----[^-]+-----|\s/g, "");
  const key = await crypto.subtle.importKey(
    "pkcs8",
    Uint8Array.from(atob(pem), (c) => c.charCodeAt(0)),
    { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" },
    false,
    ["sign"],
  );
  const signature = await crypto.subtle.sign(
    "RSASSA-PKCS1-v1_5",
    key,
    new TextEncoder().encode(unsigned),
  );
  const response = await http(googleTokens, {
    method: "POST",
    body: new URLSearchParams({
      grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer",
      assertion: `${unsigned}.${base64Url(new Uint8Array(signature))}`,
    }),
  });
  const reply = await response.json();
  if (!reply.access_token) throw new Error("Firebase sign-in failed");
  return reply.access_token;
}

function base64Url(bytes: Uint8Array): string {
  return btoa(String.fromCharCode(...bytes))
    .replaceAll("+", "-").replaceAll("/", "_").replaceAll("=", "");
}
