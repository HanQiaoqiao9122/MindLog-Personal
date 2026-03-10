import { serve } from "https://deno.land/std@0.224.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2.49.1";

const json = (data: unknown, status = 200) => 
  new Response(JSON.stringify(data), { status, headers: { "content-type": "application/json" } });

serve(async (req) => {
  // 1. 基础配置
  const supabase = createClient(
    Deno.env.get("SUPABASE_URL")!,
    Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!
  );
  const OPENAI_API_KEY = Deno.env.get("OPENAI_API_KEY");

  try {
    const { user_id, start_date, end_date } = await req.json();

    if (!user_id || !start_date || !end_date) {
      return json({ error: "Missing required parameters: user_id, start_date, end_date" }, 400);
    }

    // 2. 检索过去 7 天的所有日记数据
    // 我们直接从 diaries 表拉取已经 AI 结构化处理过的内容
    const { data: entries, error: dbError } = await supabase
      .from('diaries')
      .select('entry_date, title, generated_body, emoji, structured_data')
      .eq('user_id', user_id)
      .gte('entry_date', start_date)
      .lte('entry_date', end_date)
      .order('entry_date', { ascending: true });

    if (dbError) throw dbError;

    // 3. 边界处理：如果没有日记，返回默认文案
    if (!entries || entries.length === 0) {
      return json({
        period: "last_7_days",
        overall_mood: "Quiet Week",
        summary: "No diary entries found for this period. Start recording your thoughts to see insights!",
        mindset_insight: "Record more diaries to discover your growth pattern.",
        ai_suggestions: ["Try to write down one thing you are grateful for tomorrow."],
        total_entries: 0
      });
    }

    // 4. 构建 AI 分析上下文
    const diaryContext = entries.map(e => 
      `Date: ${e.entry_date}, Emoji: ${e.emoji}, Title: ${e.title}, Content: ${e.generated_body}`
    ).join("\n---\n");

    // 5. 调用 OpenAI 生成周总结 (Weekly Reflection)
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
            content: `You are a professional psychologist and life coach. Analyze the user's weekly diary entries to provide:
            1. overall_mood: A short phrase (e.g., 'Generally Positive') and a 1-sentence description.
            2. summary: A cohesive narrative of the week's highlights.
            3. insights: Up to 3 key psychological patterns (e.g., mindset, habits).
            4. suggestions: Up to 3 actionable AI recommendations.
            
            Return ONLY a JSON object with keys: 'overall_mood_label', 'overall_mood_desc', 'weekly_summary', 'insights' (array), 'suggestions' (array).`
          },
          { role: "user", content: `Here are my entries from ${start_date} to ${end_date}:\n${diaryContext}` }
        ],
        response_format: { type: "json_object" }
      }),
    });

    const aiResult = await aiResponse.json();
    const reflection = JSON.parse(aiResult.choices[0].message.content);

    // 6. 将结果存入 insights 表
    const { data: insightRow, error: insertError } = await supabase
      .from('insights')
      .upsert({
        user_id,
        period: 'last_7_days',
        start_date,
        end_date,
        total_entries: entries.length,
        overall_mood: `${reflection.overall_mood_label}: ${reflection.overall_mood_desc}`,
        summary: reflection.weekly_summary,
        mindset_insight: reflection.insights[0] || "Maintain your current recording habit.",
        time_pattern_insight: reflection.insights[1] || null,
        activity_mood_correlation: reflection.insights[2] || null,
        ai_suggestions: reflection.suggestions,
        created_at: new Date().toISOString()
      }, { onConflict: 'user_id, period, start_date, end_date' })
      .select()
      .single();

    if (insertError) throw insertError;

    return json({ ok: true, data: insightRow });

  } catch (err) {
    console.error("Weekly Reflection Pipeline Failure:", err.message);
    return json({ error: "Internal error", detail: err.message }, 500);
  }
});