console.log("GEN_ENTRY_VERSION = v2026-03-01-DUALMODE");

import { serve } from "https://deno.land/std@0.168.0/http/server.ts";
import { corsHeaders, json } from "../_shared/cors.ts";
import { tryExtractBearer, getUserIdFromJwt } from "../_shared/auth.ts";
import { callOpenAIJson } from "../_shared/openai.ts";
import { buildEntrySystemPrompt, buildEntryUserPrompt } from "../_shared/prompts/entry_prompt.ts";

import type { ReqBodyDirect, StructuredEntry, WebhookPayload } from "./types.ts";
import { fetchDiaryById, updateDiaryAfterGen } from "./db.ts";

function validateStructured(x: any): StructuredEntry {
  if (
    typeof x?.title !== "string" ||
    typeof x?.daily_summary !== "string" ||
    !Array.isArray(x?.key_moments) ||
    typeof x?.reflection !== "string"
  ) {
    throw new Error("OpenAI JSON missing required fields");
  }

  return {
    title: x.title,
    daily_summary: x.daily_summary,
    key_moments: x.key_moments.filter((k: any) => typeof k === "string").slice(0, 7),
    reflection: x.reflection,
  };
}

async function generateStructured(params: {
  rawText: string;
  recentContext?: string;
  attempt?: 1 | 2 | 3;
}): Promise<StructuredEntry> {
  const system = buildEntrySystemPrompt();
  const user = buildEntryUserPrompt({
    rawText: params.rawText,
    recentContext: params.recentContext,
    attempt: params.attempt ?? 1,
  });

  const parsed = await callOpenAIJson<any>({
    system,
    user,
    temperature: 0.4,
  });

  return validateStructured(parsed);
}

serve(async (req) => {
  // CORS
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  if (req.method !== "POST") return json({ error: "Method not allowed" }, 405);

  try {
    const jwt = tryExtractBearer(req);
    const payload = await req.json();

    // =========================
    // Mode A: Webhook (no JWT)
    // =========================
    if (!jwt) {
      const wh = payload as WebhookPayload;
      const record = wh.record;

      if (!record?.id || !record?.user_id) {
        return json({ ok: false, error: "Webhook missing record.id or record.user_id" }, 400);
      }

      // ✅ 防止死循环：只处理触发状态
      if (record.status !== "raw_draft" && record.status !== "need_regenerate") {
        return json({ ok: true, mode: "webhook", ignored: true, reason: "status not trigger" });
      }

      const entryId = record.id;
      const userId = record.user_id;

      // webhook 里我们优先用 record.content
      const rawText = (record.content ?? "").trim();
      if (!rawText) {
        return json({ ok: true, mode: "webhook", ignored: true, reason: "empty content" });
      }

      const structured = await generateStructured({ rawText });

      const updated = await updateDiaryAfterGen({
        entryId,
        userId,
        structured,
      });

      return json({ ok: true, mode: "webhook", entry_id: entryId, updated });
    }

    // =========================
    // Mode B: Direct call (JWT)
    // =========================
    const body = payload as ReqBodyDirect;

    if (!body.entry_id) return json({ ok: false, error: "entry_id is required" }, 400);

    const userId = await getUserIdFromJwt(jwt);

    // ✅ 更安全：优先从 DB 读 diaries.content；前端 raw_text 只当兜底
    const diary = await fetchDiaryById({ entryId: body.entry_id, userId });
    if (!diary) return json({ ok: false, error: "Diary not found" }, 404);

    const rawText = ((diary.content as string) || body.raw_text || "").trim();
    if (!rawText) return json({ ok: false, error: "raw_text is empty" }, 400);

    // ✅ attempt 默认 1，仅用于“重试思路不同”
    const attempt: 1 | 2 | 3 = body.attempt ?? 1;
    if (![1, 2, 3].includes(attempt)) {
      return json({ ok: false, error: "attempt must be 1|2|3" }, 400);
    }

    // ✅ 次数限制：diaries.ai_count >= 3 就不再允许更高 attempt
    const currentCount = Number(diary.ai_count ?? 0);
    if (currentCount >= 3 && attempt > currentCount) {
      return json({ ok: false, error: "AI retries exceeded (max 3)" }, 400);
    }

    const structured = await generateStructured({
      rawText,
      recentContext: body.recent_context,
      attempt,
    });

    const updated = await updateDiaryAfterGen({
      entryId: body.entry_id,
      userId,
      structured,
      attempt: Math.max(currentCount, attempt),
    });

    return json({ ok: true, mode: "direct", entry_id: body.entry_id, structured, updated });
  } catch (e) {
    return json({ ok: false, error: (e as Error).message ?? "Unknown error" }, 500);
  }
});