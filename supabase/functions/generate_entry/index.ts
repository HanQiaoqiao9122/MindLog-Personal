import { serve } from "https://deno.land/std@0.224.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2.49.1";

type DbWebhookPayload = {
  type?: string;
  table?: string;
  schema?: string;
  record?: any;
  eventType?: string;
  data?: any;
};

const json = (data: unknown, status = 200) => 
  new Response(JSON.stringify(data), { status, headers: { "content-type": "application/json" } });

const pickRecord = (p: DbWebhookPayload) => p.record ?? p.data?.record ?? p.data?.new ?? null;
const pickEventType = (p: DbWebhookPayload) => (p.type ?? p.eventType ?? p.data?.type ?? "").toUpperCase();

serve(async (req) => {
  // 1. Security check: Validate Webhook Secret
  const webhookSecret = Deno.env.get("WEBHOOK_SECRET");
  const requestSecret = req.headers.get("x-webhook-secret") || 
                        req.headers.get("Authorization")?.replace("Bearer ", "");

  if (!webhookSecret || requestSecret !== webhookSecret) {
    console.error(`Auth failed: Secret mismatch`);
    return json({ error: "Unauthorized access" }, 401);
  }

  if (req.method !== "POST") return json({ error: "Method not allowed" }, 405);

  let payload: DbWebhookPayload;
  try {
    payload = await req.json();
  } catch {
    return json({ error: "Invalid JSON body" }, 400);
  }

  const eventType = pickEventType(payload);
  const table = payload.table ?? payload.data?.table ?? "";
  const schema = payload.schema ?? payload.data?.schema ?? "";
  const record = pickRecord(payload);

  // 2. Strict filtering for table and event
  if (schema !== "public" || table !== "diaries") {
    return json({ ok: true, skipped: true, reason: "Target restricted to public.diaries" });
  }

  if (eventType !== "INSERT" && eventType !== "UPDATE") {
    return json({ ok: true, skipped: true, reason: "Event not handled" });
  }

  const diaryId = record?.id;
  const rawContent = record?.content;
  const currentStatus = record?.status;
  const entryDate = record?.entry_date;
  const userId = record?.user_id;

  if (!diaryId || !entryDate || !userId) {
    return json({ error: "Missing required record identifiers" }, 400);
  }

  // 3. Status filter: only process initial drafts or regeneration requests
  if (currentStatus !== 'raw_draft' && currentStatus !== 'need_regenerate') {
    return json({ ok: true, skipped: true, reason: "Processing not required" });
  }

  // 4. Validate raw input content
  if (!rawContent || typeof rawContent !== "string" || !rawContent.trim()) {
    return json({ ok: true, skipped: true, reason: "No content available" });
  }

  // 5. Check for required environment variables
  const OPENAI_API_KEY = Deno.env.get("OPENAI_API_KEY");
  const SUPABASE_URL = Deno.env.get("SUPABASE_URL");
  const SUPABASE_SERVICE_ROLE_KEY = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");

  if (!OPENAI_API_KEY || !SUPABASE_URL || !SUPABASE_SERVICE_ROLE_KEY) {
    console.error("One or more environment variables are missing (OPENAI_API_KEY, SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY)");
    return json({ error: "Service configuration is incomplete" }, 500);
  }

  const supabase = createClient(
    SUPABASE_URL,
    SUPABASE_SERVICE_ROLE_KEY
  );

  try {
    // 6. Fetch user's AI preferences
    const { data: prefs } = await supabase
      .from('user_preferences')
      .select('*')
      .eq('user_id', userId)
      .single();

    let preferencePrompt = "";
    if (prefs) {
      preferencePrompt = `
        Apply user preferences: 
        Tone: ${prefs.ai_tone || 'neutral'}, 
        Style: ${prefs.writing_style || 'natural'}, 
        Clarity: ${prefs.handle_unclear || 'polish'}, 
        Insight: ${prefs.insight_depth || 'summary'}.
      `;
    }

    // 7. Handle regeneration: fetch the last failed snapshot for context
    let iterationPrompt = "";
    if (currentStatus === 'need_regenerate') {
      const { data: lastGen } = await supabase
        .from('diary_ai_generations')
        .select('generated_body')
        .eq('diary_id', diaryId)
        .order('created_at', { ascending: false })
        .limit(1)
        .single();
      
      if (lastGen) {
        iterationPrompt = `User was unsatisfied with: "${lastGen.generated_body}". Provide a fresh, improved version.`;
      }
    }

    // 8. Call OpenAI API
    const aiResponse = await fetch("https://api.openai.com/v1/chat/completions", {
      method: "POST",
      headers: {
        "Authorization": `Bearer ${OPENAI_API_KEY}`,
        "Content-Type": "application/json",
      },
      body: JSON.stringify({
        model: "gpt-4o",
        messages: [
          {
            role: "system",
            content: `You are a professional journaling assistant for MindLog. ${preferencePrompt} ${iterationPrompt} Output JSON with 'title', 'summary', 'key_moments', 'emotional_snapshot', and 'reflection'.`
          },
          { role: "user", content: rawContent }
        ],
        response_format: { type: "json_object" }
      }),
    });

    if (!aiResponse.ok) {
      const errorData = await aiResponse.json();
      return json({ error: "AI provider error", detail: errorData }, 500);
    }

    const aiResult = await aiResponse.json();
    const rawAiContent = aiResult?.choices?.[0]?.message?.content;
    const structuredData = JSON.parse(rawAiContent);

    // 9. Final step: call the database RPC to complete the process
    // This RPC handles updating status to 'need_review', incrementing ai_count, and snapshotting the generation.
    const { data: rpcData, error: rpcError } = await supabase.rpc(
      'complete_ai_generation',
      {
        p_entry_date: entryDate,
        p_title: structuredData.title || "Untitled Entry",
        p_generated_body: structuredData.summary || "",
        p_user_id: userId,
        p_used_preference: prefs || null,
        p_structured_patch: structuredData 
      }
    );

    if (rpcError) {
      console.error("RPC Failure:", rpcError.message);
      throw rpcError;
    }

    return json({ ok: true, diaryId, status: "need_review", rpcData });

  } catch (err) {
    console.error("Pipeline Failure:", err.message);
    return json({ error: "Internal processing error", detail: err.message }, 500);
  }
});