import { mustEnv } from "./env.ts";

type HttpMethod = "GET" | "POST" | "PATCH";

export async function supabaseRest<T>(
  pathWithQuery: string,
  method: HttpMethod,
  body?: unknown,
  opts?: { useServiceRole?: boolean; preferReturnRep?: boolean },
): Promise<T> {
  const supabaseUrl = mustEnv("SUPABASE_URL");
  const serviceRole = mustEnv("SERVICE_ROLE_KEY");
  const anonKey = mustEnv("SUPABASE_ANON_KEY");

  const useServiceRole = opts?.useServiceRole ?? false;
  const key = useServiceRole ? serviceRole : anonKey;

  const headers: Record<string, string> = {
    Authorization: `Bearer ${key}`,
    apikey: key,
    "Content-Type": "application/json",
  };
  if (opts?.preferReturnRep) headers["Prefer"] = "return=representation";

  const r = await fetch(`${supabaseUrl}/rest/v1/${pathWithQuery}`, {
    method,
    headers,
    body: body === undefined ? undefined : JSON.stringify(body),
  });

  if (!r.ok) throw new Error(`Supabase REST failed: ${await r.text()}`);
  return (await r.json()) as T;
}