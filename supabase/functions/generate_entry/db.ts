import { supabaseRest } from "../_shared/supabase_rest.ts";
import type { StructuredEntry } from "./types.ts";

export async function fetchDiaryById(params: { entryId: string; userId: string }) {
  const rows = await supabaseRest<any[]>(
    `diaries?id=eq.${params.entryId}&user_id=eq.${params.userId}&select=*`,
    "GET",
    undefined,
    { useServiceRole: true },
  );
  return rows?.[0] ?? null;
}

export async function fetchUserPreferences(userId: string) {
  const rows = await supabaseRest<any[]>(
    `user_preferences?user_id=eq.${userId}&select=*`,
    "GET",
    undefined,
    { useServiceRole: true },
  );
  return rows?.[0] ?? null;
}

export async function updateDiaryAfterGen(params: {
  entryId: string;
  userId: string;
  structured: StructuredEntry;
  usedPreference: any;
  attempt: number;
}) {
  const payload = {
    title: params.structured.title,
    structured_data: params.structured,
    generated_body: [
      `Summary: ${params.structured.daily_summary}`,
      `Key moments:\n- ${params.structured.key_moments.join("\n- ")}`,
      `Reflection: ${params.structured.reflection}`,
    ].join("\n\n"),
    used_preference: params.usedPreference ?? null,
    ai_count: params.attempt,        // 你也可以改成 ai_count = ai_count + 1（需要 rpc 或先读再写）
    status: "ai_generated",
    updated_at: new Date().toISOString(),
  };

  const rows = await supabaseRest<any[]>(
    `diaries?id=eq.${params.entryId}&user_id=eq.${params.userId}`,
    "PATCH",
    payload,
    { useServiceRole: true, preferReturnRep: true },
  );
  return rows?.[0] ?? null;
}

export function prefsToText(prefs: any): string {
  if (!prefs) return "";
  // 先简单拼接，后面你想更精细再改
  return JSON.stringify(prefs);
}