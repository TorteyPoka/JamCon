import { createClient, type SupabaseClient } from "@supabase/supabase-js";

/** A client that passes the access rules. Never hand its results on unchecked. */
export function adminClient(): SupabaseClient {
  const named = Deno.env.get("SUPABASE_SECRET_KEYS");
  const key = named
    ? JSON.parse(named)["default"]
    : Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  return createClient(Deno.env.get("SUPABASE_URL")!, key, {
    auth: { persistSession: false },
  });
}
