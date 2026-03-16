import { serve } from "https://deno.land/std@0.224.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2.49.1";
import { analyzeEmotions } from "./emotion_stats.ts";

const json = (data: unknown, status = 200) => 
  new Response(JSON.stringify(data), { status, headers: { "content-type": "application/json" } });

serve(async (req) => {
  const supabase = createClient(
    Deno.env.get("SUPABASE_URL")!,
    Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!
  );
  const OPENAI_API_KEY = Deno.env.get("OPENAI_API_KEY");

  try {
    const { user_id, month_year } = await req.json(); // month_year 格式: "2026-02-01"

    if (!user_id || !month_year) return json({ error: "Missing parameters" }, 400);

    // 计算月度日期范围
    const start = new Date(month_year);
    const end = new Date(start.getFullYear(), start.getUTCMonth() + 1, 0); // 获取当月最后一天
    
    const startDateStr = start.toISOString().split('T')[0];
    const endDateStr = end.toISOString().split('T')[0];

    // 1. 获取日记 (优先取 final_body)
    const { data: entries, error: dbError } = await supabase
      .from('diaries')
      .select('entry_date, title, generated_body, final_body, emoji')
      .eq('user_id', user_id)
      .gte('entry_date', startDateStr)
      .lte('entry_date', endDateStr)
      .order('entry_date', { ascending: true });

    if (dbError) throw dbError;
    if (!entries || entries.length === 0) return json({ ok: true, skipped: true, reason: "No entries" });

    // 2. 执行情感统计 (非 AI 部分)
    const emotionStats = analyzeEmotions(entries);

    // 3. 准备 AI 上下文
    const diaryContent = entries.map(e => {
      const body = e.final_body || e.generated_body;
      return `[${e.entry_date}] Emoji:${e.emoji}, Title:${e.title}, Content:${body}`;
    }).join("\n---\n");

    // 4. 调用 GPT-4o-mini 生成总结
    const aiResponse = await fetch("https://api.openai.com/v1/chat/completions", {
      method: "POST",
      headers: { "Authorization": `Bearer ${OPENAI_API_KEY}`, "Content-Type": "application/json" },
      body: JSON.stringify({
        model: "gpt-4o-mini", // 使用更具性价比的模型
        messages: [
          {
            role: "system",
            content: `You are a life data analyst. Based on the provided monthly diary entries, output ONLY JSON with these keys:
            - highlights: Array of 0-3 objects, each with {emoji, date, title, summary} representing key moments.
            - reflections: Array of 0-3 objects, each with {title, content} for deep insights.
            - top_events: Array of 0-5 objects, each with {topic, count} representing common themes.
            - monthly_patterns: A one-paragraph summary of advice and patterns.`
          },
          { role: "user", content: `Analyze my month from ${startDateStr} to ${endDateStr}:\n${diaryContent}` }
        ],
        response_format: { type: "json_object" }
      }),
    });

    const aiResultRaw = await aiResponse.json();
    const reflection = JSON.parse(aiResultRaw.choices[0].message.content);

// 5. 存入 monthly_insights 表 (确保表名和字段名完全匹配)
    const { data: result, error: upsertError } = await supabase
      .from('monthly_insights') // 明确使用你的新表
      .upsert({
        user_id: user_id,
        month_year: startDateStr, // 存入该月 1 号的日期
        total_entries: entries.length,
        avg_sentiment: emotionStats.avg_sentiment,
        frequent_emotions: emotionStats.frequent_emotions, // 存入 JSONB
        unique_emotion_count: emotionStats.unique_emotion_count,
        highlights: reflection.highlights, // 存入 JSONB (包含日期、emoji、总结)
        deep_reflections: reflection.reflections, // 存入 JSONB
        top_events: reflection.top_events, // 存入 JSONB (主题 + 计数)
        monthly_patterns: reflection.monthly_patterns, // 存入 Text
        created_at: new Date().toISOString()
      }, { onConflict: 'user_id, month_year' }) // 根据这两个字段判断是否覆盖
      .select()
      .single();

    if (upsertError) throw upsertError;

    return json({ ok: true, data: result });

  } catch (err) {
    console.error("Monthly Reflection Failure:", err.message);
    return json({ error: err.message }, 500);
  }
});