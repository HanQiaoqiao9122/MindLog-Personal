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
  // 1. 安全检查：验证 Webhook Secret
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

  // 2. 严格的表和事件过滤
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

  // --- 【新增：前置调试日志与严格拦截】 ---
  console.log(`[Webhook Triggered] diaryId: ${diaryId}, userId: ${userId}, status: ${currentStatus}`);

  if (!diaryId || !entryDate || !userId) {
    console.error(`[Fatal Error] Missing identifiers: diaryId=${diaryId}, entryDate=${entryDate}, userId=${userId}`);
    return json({ error: "Missing required record identifiers", detail: { diaryId, userId, entryDate } }, 400);
  }

  // 3. 状态过滤：仅处理初次草稿或请求重新生成的状态
  if (currentStatus !== 'raw_draft' && currentStatus !== 'need_regenerate') {
    return json({ ok: true, skipped: true, reason: "Processing not required" });
  }

  // 4. 原始输入内容校验
  if (!rawContent || typeof rawContent !== "string" || !rawContent.trim()) {
    return json({ ok: true, skipped: true, reason: "No content available" });
  }
  const safeContent = rawContent.trim().substring(0, 3000); 

  const OPENAI_API_KEY = Deno.env.get("OPENAI_API_KEY");
  if (!OPENAI_API_KEY) return json({ error: "AI service configuration missing" }, 500);

  const supabase = createClient(
    Deno.env.get("SUPABASE_URL")!, 
    Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!
  );

  try {
    // 5. 获取用户 AI 偏好设置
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

    // 6. 处理重新生成：抓取最近一次失败的快照以供参考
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

    // 7. 调用 OpenAI API
    const aiResponse = await fetch("https://api.openai.com/v1/chat/completions", {
      method: "POST",
      headers: {
        "Authorization": `Bearer ${OPENAI_API_KEY}`,
        "Content-Type": "application/json",
      },
      body: JSON.stringify({
        model: "gpt-4o-mini", 
        // 修改点 ：限制单次调用 Token 消耗
        max_tokens: 1500,
        temperature: 0.7,
        messages: [
          {
            role: "system",
            content: `You are a professional journaling assistant for MindLog. ${preferencePrompt} ${iterationPrompt} Output JSON with 'title', 'summary', 'key_moments', 'emotional_snapshot', and 'reflection'.`
          },
          { role: "user", content: safeContent }
        ],
        response_format: { type: "json_object" }
      }),
    });


//  --- 新增：关键 Log 打印 ---
    console.log(`[AI Response Status] HTTP ${aiResponse.status} ${aiResponse.statusText}`);

if (!aiResponse.ok) {
      const errorData = await aiResponse.json();
      console.error("[AI Error Detail]", JSON.stringify(errorData));
      
      let errorMsg = `AI provider error: ${aiResponse.status}`;
      if (aiResponse.status === 404) errorMsg = "Model check failed.";
      if (aiResponse.status === 429 || aiResponse.status === 402) errorMsg = "Quota Exceeded.";
      
      return json({ error: errorMsg, detail: errorData }, 500);
    }


    const aiResult = await aiResponse.json();
    const rawAiContent = aiResult?.choices?.[0]?.message?.content;
    const structuredData = JSON.parse(rawAiContent);

    // 8. 唯一的回填动作：调用数据库 RPC
    console.log(`[Database RPC] Calling complete_ai_generation for userId: ${userId}`);
    const { data: rpcData, error: rpcError } = await supabase.rpc(
      'complete_ai_generation',
      {
        p_entry_date: entryDate,
        p_title: structuredData.title || "Untitled Entry",
        p_generated_body: structuredData.summary || "",
        p_user_id: userId, // 显式匹配数据库参数名
        p_used_preference: prefs || null,
        p_structured_patch: structuredData 
      }
    );

    if (rpcError) {
      console.error("RPC Failure:", rpcError.message);
      throw rpcError;
    }

    // 9. 调用 OpenAI 将日记转为向量
    const embeddingResponse = await fetch("https://api.openai.com/v1/embeddings", {
      method: "POST",
      headers: {
        "Authorization": `Bearer ${OPENAI_API_KEY}`,
        "Content-Type": "application/json",
      },
      body: JSON.stringify({
        model: "text-embedding-3-small",
        input: structuredData.summary
      }),
    });

    const embeddingData = await embeddingResponse.json();
    const [{ embedding }] = embeddingData.data;

    // 10. 存入向量表
    await supabase
      .from('diary_embeddings')
      .upsert({
        diary_id: diaryId,
        user_id: userId,
        embedding: embedding,
        content_snapshot: structuredData.summary
      }, { onConflict: 'diary_id' });

    return json({ ok: true, diaryId, status: "need_review", rpcData });

  } catch (err) {
    console.error("Pipeline Failure:", err.message);
    return json({ error: "Internal processing error", detail: err.message }, 500);
  }
});