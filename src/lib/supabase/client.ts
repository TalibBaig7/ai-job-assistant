import { createBrowserClient } from "@supabase/ssr";

import { getSupabasePublicEnv } from "./env";

/** Supabase client for Client Components. */
export function createClient() {
  const { url, anonKey } = getSupabasePublicEnv();
  return createBrowserClient(url, anonKey);
}
