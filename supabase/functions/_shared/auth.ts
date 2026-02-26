import { mustEnv } from "./env.ts";

export async function getUserIdFromJwt(jwt: string): Promise<string> {
  const supabaseUrl = mustEnv("SUPABASE_URL");
  const anonKey = mustEnv("SUPABASE_ANON_KEY");

  const r = await fetch(`${supabaseUrl}/auth/v1/user`, {
    headers: { Authorization: `Bearer ${jwt}`, apikey: anonKey },
  });

  if (!r.ok) throw new Error(`Auth failed: ${await r.text()}`);
  const user = await r.json();
  if (!user?.id) throw new Error("Auth failed: missing user id");
  return user.id as string;
}

export function extractBearer(req: Request): string {
  const authHeader = req.headers.get("Authorization") || "";
  const match = authHeader.match(/^Bearer\s+(.+)$/i);
  if (!match) throw new Error("Missing Bearer token");
  return match[1];
}