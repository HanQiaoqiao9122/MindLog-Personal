// 1:1 还原 Flutter 中的权重定义
export const MOOD_CONFIG: Record<string, { weight: number, label: string }> = {
  "happy": { weight: 1.0, label: "Happy" },
  "good": { weight: 0.82, label: "Good" },
  "neutral": { weight: 0.58, label: "Neutral" },
  "distressed": { weight: 0.36, label: "Distressed" },
  "tired": { weight: 0.24, label: "Tired" },
  "sad": { weight: 0.18, label: "Sad" },
  "angry": { weight: 0.12, label: "Angry" }
};

// 表情到 Key 的反向映射，用于兼容数据库中存储的不同格式
export const EMOJI_TO_KEY: Record<string, string> = {
  "😊": "happy",
  "🙂": "good",
  "😐": "neutral",
  "😟": "distressed",
  "😴": "tired",
  "☹️": "sad",
  "😡": "angry"
};

export function analyzeEmotions(entries: any[]) {
  const counts: Record<string, number> = {};
  let totalScore = 0;
  let scoredEntries = 0;

  entries.forEach(e => {
    // 1. 优先获取 emoji 对应的 key，如果 entries 里直接存的是 key 更好
    const emoji = e.emoji || "😐";
    const moodKey = EMOJI_TO_KEY[emoji] || emoji.toLowerCase(); // 兼容直接存 key 的情况
    
    counts[emoji] = (counts[emoji] || 0) + 1;
    
    const config = MOOD_CONFIG[moodKey];
    if (config) {
      totalScore += config.weight;
      scoredEntries++;
    }
  });

  const frequentEmotions = Object.entries(counts).map(([emoji, count]) => ({
    emoji,
    count
  })).sort((a, b) => b.count - a.count);

  // 计算平均情绪百分比 (0-100)
  const avg_sentiment = scoredEntries > 0 
    ? Number((totalScore / scoredEntries * 100).toFixed(2)) 
    : 58.00; // 如果没数据，默认给个 Neutral 的分值

  return {
    avg_sentiment,
    frequent_emotions: frequentEmotions,
    unique_emotion_count: Object.keys(counts).length
  };
}