console.log("WEEKLY_REFLECTION_VERSION = v2026-02-26-01");

import { serve } from "https://deno.land/std@0.168.0/http/server.ts";
import { corsHeaders, json } from "../_shared/cors.ts";
import { extractBearer, getUserIdFromJwt } from "../_shared/auth.ts";
import { callOpenAIJson } from "../_shared/openai.ts";
import { buildWeeklySystemPrompt, buildWeeklyUserPrompt } from "../_shared/prompts/weekly_prompt.ts";
import { retrieveRagContext } from "../_shared/rag/retrieve.ts";
import type { ReqBody, WeeklyResult } from "./types.ts";
import { fetchRecentDiaries, fetchUserPreferences, prefsToText, upsertWeeklyInsight } from "./db.ts";

function validateWeekly(x: any): WeeklyResult {
  const ok =
    typeof x?.weekly_summary === "string" &&
    Array.isArray(x?.themes) &&
    Array.isArray(x?.wins) &&
    Array.isArray(x?.challenges) &&
    typeof x?.reflections === "string" &&
    Array.isArray(x?.next_steps);

  if (!ok) throw new Error("OpenAI JSON missing required weekly fields");

  const cleanArr = (a: any, max: number) =>
    (Array.isArray(a) ? a.filter((t: any) => typeof t === "string") : []).slice(0, max);

  return {
    weekly_summary: x.weekly_summary,
    themes: cleanArr(x.themes, 7),
    wins: cleanArr(x.wins, 5),
    challenges: cleanArr(x.challenges, 5),
    reflections: x.reflections,
    next_steps: cleanArr(x.next_steps, 5),
  };
}

serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  if (req.method !== "POST") return json({ error: "Method not allowed" }, 405);

  try {
    const jwt = extractBearer(req);
    const userId = await getUserIdFromJwt(jwt);

    const body = (await req.json().catch(() => ({}))) as ReqBody;
    const days = Math.min(Math.max(body.days ?? 7, 1), 14);

    const prefs = await fetchUserPreferences(userId);
    const preferencesText = prefsToText(prefs);

    const diaries = await fetchRecentDiaries({ userId, days });
    // 先最低配：把最近若干条拼起来
    const entriesText = diaries
      .slice(0, 30)
      .map((d: any) => `Date: ${d.entry_date}\n${d.content ?? JSON.stringify(d.structured_data ?? {})}`)
      .join("\n\n---\n\n");

    // RAG 预留：先返回空（等你们建表再接）
    const rag = await retrieveRagContext({
      userId,
      days,
      queryText: "weekly reflection",
    });

    const system = buildWeeklySystemPrompt();
    const user = buildWeeklyUserPrompt({
      entriesText,
      preferencesText,
      ragContextText: rag.contextText,
    });

    const parsed = await callOpenAIJson<any>({ system, user, temperature: 0.4 });
    const weekly = validateWeekly(parsed);

    // 简化：start/end 先用 today-6 ~ today（你们统一规则后再精确）
    const endDate = new Date().toISOString().slice(0, 10);
    const start = new Date(Date.now() - (days - 1) * 86400000).toISOString().slice(0, 10);

    const saved = await upsertWeeklyInsight({
      userId,
      startDate: start,
      endDate,
      summary: weekly.weekly_summary,
      data: { ...weekly, source_diary_ids: diaries.map((d: any) => d.id), rag_source_ids: rag.sourceIds },
    });

    return json({ ok: true, days, weekly, saved });
  } catch (e) {
    return json({ ok: false, error: (e as Error).message ?? "Unknown error" }, 500);
  }
});