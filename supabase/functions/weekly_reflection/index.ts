import { serve } from "https://deno.land/std@0.224.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2.49.1";

const json = (data: unknown, status = 200) => 
  new Response(JSON.stringify(data), { status, headers: { "content-type": "application/json" } });

serve(async (req) => {
  const supabase = createClient(
    Deno.env.get("SUPABASE_URL")!,
    Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!
  );
  const OPENAI_API_KEY = Deno.env.get("OPENAI_API_KEY");

  try {
    // 1. 更加健壮的 JSON 解析
    const body = await req.json();
    console.log("Received Body:", JSON.stringify(body)); // 打印收到的原始参数

    const userId = body.user_id;
    const startDate = body.start_date;
    const endDate = body.end_date;
    const lastDiaryUpdatedAt = body.last_diary_updated_at; 

    if (!userId || !startDate || !endDate) {
      console.error("Validation failed: Missing fields", { userId, startDate, endDate });
      return json({ error: "Missing parameters", received: body }, 400);
    }

    // 2. 检索日记 (优先取 final_body)
    const { data: entries, error: dbError } = await supabase
      .from('diaries')
      .select('entry_date, title, generated_body, final_body, emoji')
      .eq('user_id', userId)
      .gte('entry_date', startDate)
      .lte('entry_date', endDate)
      .order('entry_date', { ascending: true });

    if (dbError) throw dbError;
    // --- 新增：在此处查询该用户的总日记数 ---
    const { count: totalCount, error: countError } = await supabase
      .from('diaries')
      .select('*', { count: 'exact', head: true }) 
      .eq('user_id', userId);

    if (countError) {
      console.error("Count Total Entries Error:", countError.message);
      // 这里可以选择 throw 或者给个默认值 0，建议 throw 以保数据准确
      throw countError;
    }
    if (!entries || entries.length === 0) {
      return json({ ok: true, skipped: true, reason: "No entries found for this range" });
    }


   // --- 2. 文本截断优化 (核心优化点) ---
    // 修改点：为了防止 7 天日记累加导致 Token 爆炸，我们限制每篇日记参与分析的长度
    // 英文日记每篇限制 2500 字符（约 417 词），7天总计约 1500~2000 Tokens，非常安全
    const diaryText = entries.map(e => {
      const content = (e.final_body || e.generated_body || "").substring(0, 2500);
      return `Date: ${e.entry_date}, Mood: ${e.emoji}, Content: ${content}`;
    }).join("\n---\n");
    // 3. AI 分析
    // --- 1. 生成对齐的日期序列 (确保包含 7 天) ---
  // --- 修改后的回填逻辑 ---
const start = new Date(startDate);
const alignedEmotions = [];

for (let i = 0; i < 7; i++) {
  const d = new Date(start);
  d.setDate(d.getDate() + i);
  const dateStr = d.toISOString().split('T')[0];
  
  // 查找当天是否有日记
  const entry = entries.find(e => e.entry_date === dateStr);
  
  // 构建符合 EmotionPoint.fromJson 预期的对象
  alignedEmotions.push({
    date: dateStr,
    emoji: entry ? entry.emoji : null,
  });
}


    const aiResponse = await fetch("https://api.openai.com/v1/chat/completions", {
      method: "POST",
      headers: { "Authorization": `Bearer ${OPENAI_API_KEY}`, "Content-Type": "application/json" },
      body: JSON.stringify({
        model: "gpt-4o-mini",
        max_tokens: 1500,
        temperature: 0.7,
        messages: [
          { role: "system", content: `You are a distinguished Senior Psychotherapist and Life Data Analyst. 
  Analyze the user's diary entries to provide deep, empathetic psychological insights.
  
  Return ONLY a JSON object: 
  {
    "mood_word": "A sophisticated term",
    "mood_desc": "A poetic description",
    "weekly_summary": "A synthesis of the week",
    "key_insights": ["Insight 1", "Insight 2", "Insight 3"],
    "ai_suggestions": ["Advice 1", "Advice 2", "Advice 3"]
  }

  RULES:
  1. Language: English.
  2. Quantity: Provide 1 to 3 items for 'key_insights' and 'ai_suggestions'.
  3. Depth: Focus on underlying patterns and psychological growth.`  },
          { role: "user", content: diaryText }
        ],
        response_format: { type: "json_object" }
      }),
    });

    // --- 新增：打印 API 状态信息 ---
    console.log(`OpenAI API Status: ${aiResponse.status} ${aiResponse.statusText}`);

    if (!aiResponse.ok) {
      const errorJson = await aiResponse.json();
      console.error("OpenAI Error Detail:", JSON.stringify(errorJson));
      
      // 如果状态码是 402 或 429，极大概率是没钱或超限额了
      if (aiResponse.status === 402 || aiResponse.status === 429) {
        throw new Error(`AI Quota Error: ${errorJson.error?.message || 'Check your OpenAI balance'}`);
      }
      throw new Error(`AI Service Error: ${aiResponse.status}`);
    }

    const aiResult = await aiResponse.json();
    const reflection = JSON.parse(aiResult.choices[0].message.content);
    const finalInsights = (reflection.key_insights || []).slice(0, 3);
    const finalSuggestions = (reflection.ai_suggestions || []).slice(0, 3); 

    // 4. 回填数据库
    console.log(`Attempting upsert for user: ${userId}`);
    const { data: insightRow, error: insertError } = await supabase
      .from('insights')
      .upsert({
        user_id: userId, // 确保这里不是 null
        start_date: startDate,
        end_date: endDate,
        last_diary_updated_at: lastDiaryUpdatedAt, 
        total_entries: totalCount ?? 0, 
        last_7_days_count: entries.length,
        last_7_days_emotions: alignedEmotions, 
        overall_mood_word: reflection.mood_word,
        overall_mood_text: reflection.mood_desc,
        best_period_summary: reflection.weekly_summary,
        key_insights: finalInsights,      
        ai_suggestions: finalSuggestions 
      }, { onConflict: 'user_id, start_date, end_date' })
      .select()
      .single();

    if (insertError) {
      console.error("Upsert DB Error:", insertError.message);
      throw insertError;
    }

    return json({ ok: true, data: insightRow });

  } catch (err) {
    console.error("Weekly Reflection Failure:", err.message);
    return json({ error: err.message }, 500);
  }
});