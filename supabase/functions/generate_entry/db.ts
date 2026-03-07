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

export async function updateDiaryAfterGen(params: {
  entryId: string;
  userId: string;
  structured: StructuredEntry;
  attempt?: number; // optional
}) {
  const payload: Record<string, unknown> = {
    title: params.structured.title,
    structured_data: params.structured,
    generated_body: [
      `Summary: ${params.structured.daily_summary}`,
      `Key moments:\n- ${params.structured.key_moments.join("\n- ")}`,
      `Reflection: ${params.structured.reflection}`,
    ].join("\n\n"),
    status: "need_review", // ✅ 新流程关键：生成后变为 need_review
    updated_at: new Date().toISOString(),
  };

  // 可选：如果你想记录 ai_count（不强制）
  if (typeof params.attempt === "number") payload.ai_count = params.attempt;

  const rows = await supabaseRest<any[]>(
    `diaries?id=eq.${params.entryId}&user_id=eq.${params.userId}`,
    "PATCH",
    payload,
    { useServiceRole: true, preferReturnRep: true },
  );

  return rows?.[0] ?? null;
}