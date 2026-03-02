console.log("WEEKLY_REFLECTION_VERSION = v2026-03-01-WEEKRANGE-RAGREADY");

import { serve } from "https://deno.land/std@0.168.0/http/server.ts";
import { corsHeaders, json } from "../_shared/cors.ts";
import { tryExtractBearer, getUserIdFromJwt } from "../_shared/auth.ts";
import { callOpenAIJson } from "../_shared/openai.ts";
import { buildWeeklySystemPrompt, buildWeeklyUserPrompt } from "../_shared/prompts/weekly_prompt.ts";
import { retrieveRagContext } from "../_shared/rag/retrieve.ts";
import { fetchDiariesInRange, fetchUserPreferences, insertWeeklyInsight, prefsToText } from "./db.ts";
import type { WeeklyResult } from "../_shared/prompts/weekly_prompt.ts";

type ReqBody = {
  // 可选：允许你手动指定周区间做回放（调试/补发）
  // 不传则默认“上一完整周 Mon–Sun”（Toronto）
  start_date?: string; // YYYY-MM-DD
  end_date?: string;   // YYYY-MM-DD
};

const TZ = "America/Toronto";

// 返回 Toronto “今天”的 {y,m,d, weekday}，weekday: 1=Mon ... 7=Sun
function torontoTodayParts() {
  const now = new Date();
  const dtf = new Intl.DateTimeFormat("en-CA", {
    timeZone: TZ,
    year: "numeric",
    month: "2-digit",
    day: "2-digit",
    weekday: "short",
  });

  const parts = dtf.formatToParts(now);
  const get = (type: string) => parts.find(p => p.type === type)?.value;

  const y = Number(get("year"));
  const m = Number(get("month"));
  const d = Number(get("day"));
  const wdStr = get("weekday"); // Mon/Tue/...
  const map: Record<string, number> = { Mon: 1, Tue: 2, Wed: 3, Thu: 4, Fri: 5, Sat: 6, Sun: 7 };
  const weekday = map[wdStr ?? "Mon"] ?? 1;

  return { y, m, d, weekday };
}

function toYYYYMMDD(y: number, m: number, d: number) {
  const mm = String(m).padStart(2, "0");
  const dd = String(d).padStart(2, "0");
  return `${y}-${mm}-${dd}`;
}

// 用 UTC Date 做“加减天”，起点用 Toronto 的 y-m-d
function addDaysToronto(y: number, m: number, d: number, deltaDays: number) {
  const baseUtc = new Date(Date.UTC(y, m - 1, d));
  baseUtc.setUTCDate(baseUtc.getUTCDate() + deltaDays);
  return {
    y: baseUtc.getUTCFullYear(),
    m: baseUtc.getUTCMonth() + 1,
    d: baseUtc.getUTCDate(),
  };
}

// 上一个完整周：Mon..Sun（Toronto）
function lastFullWeekRangeToronto() {
  const t = torontoTodayParts();
  // 本周周一
  const thisMon = addDaysToronto(t.y, t.m, t.d, -(t.weekday - 1));
  // 上周周日 = 本周周一 - 1
  const end = addDaysToronto(thisMon.y, thisMon.m, thisMon.d, -1);
  // 上周周一 = 上周周日 - 6
  const start = addDaysToronto(end.y, end.m, end.d, -6);

  return {
    startDate: toYYYYMMDD(start.y, start.m, start.d),
    endDate: toYYYYMMDD(end.y, end.m, end.d),
  };
}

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
  if (req.method !== "POST") return json({ ok: false, error: "Method not allowed" }, 405);

  try {
    const jwt = tryExtractBearer(req);
    if (!jwt) return json({ ok: false, error: "Missing Bearer token" }, 401);

    const userId = await getUserIdFromJwt(jwt);

    const body = (await req.json().catch(() => ({}))) as ReqBody;

    const range = (body.start_date && body.end_date)
      ? { startDate: body.start_date, endDate: body.end_date }
      : lastFullWeekRangeToronto();

    const startDate = range.startDate;
    const endDate = range.endDate;

    const prefs = await fetchUserPreferences(userId);
    const preferencesText = prefsToText(prefs);

    const diaries = await fetchDiariesInRange({ userId, startDate, endDate });

    // 拼接本周内容：优先 content，缺失再用 structured_data
    const picked = diaries
      .filter((d: any) => {
        const c = (d.content ?? "").toString().trim();
        return c.length > 0 || d.structured_data;
      })
      .slice(0, 80);

    const entriesText = picked
      .map((d: any) => {
        const text = (d.content ?? "").toString().trim() ||
          JSON.stringify(d.structured_data ?? {});
        return `Date: ${d.entry_date ?? ""}\n${text}`;
      })
      .join("\n\n---\n\n");

    if (!entriesText.trim()) {
      return json({ ok: false, error: "No diary content found in this week range" }, 400);
    }

    // ✅ RAG ready：把 startDate/endDate 传进去，后续只检索本周 chunks
    const rag = await retrieveRagContext({
      userId,
      startDate,
      endDate,
      queryText: `weekly reflection ${startDate} to ${endDate}`,
    });

    const system = buildWeeklySystemPrompt();
    const user = buildWeeklyUserPrompt({
      weekRangeText: `${startDate} to ${endDate}`,
      entriesText,
      preferencesText,
      ragContextText: rag.contextText,
    });

    const parsed = await callOpenAIJson<any>({ system, user, temperature: 0.4 });
    const weekly = validateWeekly(parsed);

    const saved = await insertWeeklyInsight({
      userId,
      startDate,
      endDate,
      summary: weekly.weekly_summary,
      data: {
        ...weekly,
        source_diary_ids: picked.map((d: any) => d.id),
        rag_source_ids: rag.sourceIds,
        week_range: { start_date: startDate, end_date: endDate, tz: TZ },
      },
    });

    return json({ ok: true, week: { start_date: startDate, end_date: endDate }, weekly, saved });
  } catch (e) {
    return json({ ok: false, error: (e as Error).message ?? "Unknown error" }, 500);
  }
});