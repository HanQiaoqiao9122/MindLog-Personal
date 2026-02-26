console.log("GEN_ENTRY_VERSION = v2026-02-26-01");

import { serve } from "https://deno.land/std@0.168.0/http/server.ts";
import { corsHeaders, json } from "../_shared/cors.ts";
import { extractBearer, getUserIdFromJwt } from "../_shared/auth.ts";
import { callOpenAIJson } from "../_shared/openai.ts";
import { buildEntrySystemPrompt, buildEntryUserPrompt } from "../_shared/prompts/entry_prompt.ts";
import type { ReqBody, StructuredEntry } from "./types.ts";
import { fetchDiaryById, fetchUserPreferences, prefsToText, updateDiaryAfterGen } from "./db.ts";

function validateStructured(x: any): StructuredEntry {
  if (
    typeof x?.title !== "string" ||
    typeof x?.daily_summary !== "string" ||
    !Array.isArray(x?.key_moments) ||
    typeof x?.reflection !== "string"
  ) throw new Error("OpenAI JSON missing required fields");

  return {
    title: x.title,
    daily_summary: x.daily_summary,
    key_moments: x.key_moments.filter((k: any) => typeof k === "string").slice(0, 7),
    reflection: x.reflection,
  };
}

serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  if (req.method !== "POST") return json({ error: "Method not allowed" }, 405);

  try {
    const jwt = extractBearer(req);
    const userId = await getUserIdFromJwt(jwt);

    const body = (await req.json()) as ReqBody;
    if (!body.entry_id) return json({ error: "entry_id is required" }, 400);

    const attempt: 1 | 2 | 3 = (body.attempt ?? 1);
    if (![1, 2, 3].includes(attempt)) return json({ error: "attempt must be 1|2|3" }, 400);

    const diary = await fetchDiaryById({ entryId: body.entry_id, userId });
    if (!diary) return json({ error: "Diary not found" }, 404);

    // 更安全：默认用DB里的 content；前端传 raw_text 只当兜底
    const rawText = (diary.content as string) || body.raw_text || "";
    if (!rawText.trim()) return json({ error: "raw_text is empty" }, 400);

    // 限制最多3次：用 diaries.ai_count
    const currentCount = Number(diary.ai_count ?? 0);
    if (currentCount >= 3 && attempt > currentCount) {
      return json({ error: "AI retries exceeded (max 3)" }, 400);
    }

    const prefs = await fetchUserPreferences(userId);
    const preferencesText = prefsToText(prefs);

    const system = buildEntrySystemPrompt();
    const user = buildEntryUserPrompt({
      rawText,
      recentContext: body.recent_context,
      preferencesText,
      attempt,
    });

    const parsed = await callOpenAIJson<any>({ system, user, temperature: 0.4 });
    const structured = validateStructured(parsed);

    const updated = await updateDiaryAfterGen({
      entryId: body.entry_id,
      userId,
      structured,
      usedPreference: prefs,
      attempt: Math.max(currentCount, attempt), // 简单处理：取更大值
    });

    return json({ ok: true, entry_id: body.entry_id, structured, updated });
  } catch (e) {
    return json({ ok: false, error: (e as Error).message ?? "Unknown error" }, 500);
  }
});