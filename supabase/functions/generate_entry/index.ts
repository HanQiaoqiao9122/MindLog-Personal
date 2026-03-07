
// supabase/functions/generate_entry/index.ts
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
  // 1. Security Check: Custom Webhook Secret
  const webhookSecret = Deno.env.get("WEBHOOK_SECRET");
  
  // 尝试从 x-webhook-secret 或 Authorization 获取
  let requestSecret = req.headers.get("x-webhook-secret") || 
                      req.headers.get("Authorization")?.replace("Bearer ", "");

if (!webhookSecret || requestSecret !== webhookSecret) {
  // 打印出收到的长度或前后字符，方便对比
  console.error(`Secret Mismatch! Expected: ${webhookSecret?.length} chars, Received: ${requestSecret?.length} chars`);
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

  // 2. Strict Table & Event Filtering
  if (schema !== "public" || table !== "diaries") {
    return json({ ok: true, skipped: true, reason: "Target restricted to public.diaries" });
  }

  if (eventType !== "INSERT" && eventType !== "UPDATE") {
    return json({ ok: true, skipped: true, reason: "Event not handled" });
  }

  const diaryId = record?.id;
  const rawContent = record?.content;
  const currentStatus = record?.status;

  if (!diaryId) return json({ error: "Missing record.id" }, 400);

  // 3. Status Filtering: Prevent Infinite Loops
  // 仅在 raw_draft (初次录入) 或 regenerate (手动重试) 时处理 [cite: 157, 189]
  if (currentStatus !== 'raw_draft' && currentStatus !== 'request_regenerate') {
    return json({ ok: true, skipped: true, reason: "Processing not required for current status" });
  }

  // 4. Raw Content Validation
  if (!rawContent || typeof rawContent !== "string" || !rawContent.trim()) {
    return json({ ok: true, skipped: true, reason: "No content available for AI processing" });
  }

  const OPENAI_API_KEY = Deno.env.get("OPENAI_API_KEY");
  if (!OPENAI_API_KEY) return json({ error: "AI service configuration missing" }, 500);

  try {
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
            content: "You are a professional journaling assistant for MindLog. Transform the user's raw thoughts into a structured JSON diary entry with the following keys: 'title', 'summary', 'key_moments' (array), 'emotional_snapshot', and 'reflection'."
          },
          { role: "user", content: rawContent }
        ],
        response_format: { type: "json_object" }
      }),
    });

    if (!aiResponse.ok) {
      const errorData = await aiResponse.json();
      console.error("OpenAI API Error:", errorData);
      return json({ error: "AI processing failed at provider", detail: errorData }, 500);
    }

    const aiResult = await aiResponse.json();
    const rawAiContent = aiResult?.choices?.[0]?.message?.content;

    if (!rawAiContent) {
      return json({ error: "AI returned empty content" }, 500);
    }

    // 5. Parse AI Response to satisfy DB Check Constraint
    const structuredData = JSON.parse(rawAiContent);

    // 6. DB Update with Service Role
    const supabase = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);
    
    // 更新字段必须包含 title 和 generated_body 以通过数据库 CHECK 约束
    const { error } = await supabase
      .from("diaries")
      .update({
        title: structuredData.title || "Untitled Entry", // 满足 title IS NOT NULL
        generated_body: structuredData.summary || "",   // 满足 generated_body IS NOT NULL
        content: structuredData.summary || "",                         // 存储完整结构化 JSON 
        status: "need_review",                         // 状态流转 [cite: 113, 114]
        updated_at: new Date().toISOString(),
      })
      .eq("id", diaryId);

    if (error) {
      console.error("DB Update Error:", error.message);
      throw error;
    }

    return json({ ok: true, diaryId, status: "need_review" });

  } catch (err) {
    console.error("Pipeline Failure:", err.message);
    return json({ error: "Internal processing error", detail: err.message }, 500);
  }
});