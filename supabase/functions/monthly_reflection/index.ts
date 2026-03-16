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
    const { user_id, month_year } = await req.json(); // 格式: "2026-02-01"

    if (!user_id || !month_year) return json({ error: "Missing parameters" }, 400);

    // 1. 计算月度日期范围
    const start = new Date(month_year);
    const end = new Date(start.getFullYear(), start.getMonth() + 1, 0); 
    
    const startDateStr = start.toISOString().split('T')[0];
    const endDateStr = end.toISOString().split('T')[0];

    // 2. 获取该月所有日记
    const { data: entries, error: dbError } = await supabase
      .from('diaries')
      .select('entry_date, title, generated_body, final_body, emoji')
      .eq('user_id', user_id)
      .gte('entry_date', startDateStr)
      .lte('entry_date', endDateStr)
      .order('entry_date', { ascending: true });

    if (dbError) throw dbError;
    if (!entries || entries.length === 0) {
      return json({ ok: true, skipped: true, reason: "No entries for this month" });
    }

    // 3. 执行情感统计 (维持你原来的逻辑)
    const emotionStats = analyzeEmotions(entries);

    // 4. 准备 AI 上下文
    const diaryContent = entries.map(e => {
      const body = e.final_body || e.generated_body || "无内容";
      return `[${e.entry_date}] Emoji:${e.emoji}, Title:${e.title}, Content:${body}`;
    }).join("\n---\n");

    // 5. 调用 GPT-4o-mini 生成深度总结
    const aiResponse = await fetch("https://api.openai.com/v1/chat/completions", {
      method: "POST",
      headers: { "Authorization": `Bearer ${OPENAI_API_KEY}`, "Content-Type": "application/json" },
      body: JSON.stringify({
        model: "gpt-4o-mini",
        messages: [
          {
            role: "system",
            content: `You are a life data analyst. Based on the diary entries, output ONLY JSON with these keys:
            - highlights: Array of {emoji, date, title, summary} moments.
            - reflections: Array of {title, content} for insights.
            - top_events: Array of {topic, count} for common themes.
            - monthly_patterns: A one-paragraph summary.
            IMPORTANT: Ensure no fields are null. Use empty strings or arrays if no data.`
          },
          { role: "user", content: `Analyze my month from ${startDateStr} to ${endDateStr}:\n${diaryContent}` }
        ],
        response_format: { type: "json_object" }
      }),
    });

    const aiResultRaw = await aiResponse.json();
    const reflection = JSON.parse(aiResultRaw.choices[0].message.content);

    // --- 🛡️ 结果防御性处理 (解决 Flutter Null 报错的关键) ---
    const safeTopEvents = (reflection.top_events || []).map((e: any) => ({
      topic: String(e.topic ?? "其他"),
      count: Number(e.count ?? 0)
    }));

    // 6. 存入 monthly_insights 表
    const { data: result, error: upsertError } = await supabase
      .from('monthly_insights')
      .upsert({
        user_id: user_id,
        month_year: startDateStr,
        total_entries: entries.length,
        avg_sentiment: emotionStats.avg_sentiment, // 维持你原来的数值逻辑
        frequent_emotions: emotionStats.frequent_emotions || [],
        unique_emotion_count: emotionStats.unique_emotion_count || 0,
        highlights: reflection.highlights || [],
        deep_reflections: reflection.reflections || [],
        top_events: safeTopEvents, // 使用处理过的安全数组
        monthly_patterns: reflection.monthly_patterns || "",
        created_at: new Date().toISOString()
      }, { onConflict: 'user_id, month_year' }) 
      .select()
      .single();

    if (upsertError) throw upsertError;

    return json({ ok: true, data: result });

  } catch (err) {
    console.error("Monthly Reflection Failure:", err.message);
    return json({ error: err.message }, 500);
  }
});