export type WeeklyResult = {
  weekly_summary: string;
  themes: string[];
  wins: string[];
  challenges: string[];
  reflections: string;
  next_steps: string[];
};

export function buildWeeklySystemPrompt() {
  return `
You are an assistant for a journaling app.
Given the user's diary content for a fixed calendar week (Monday to Sunday),
produce a weekly reflection.

Return valid JSON with EXACT keys:
- weekly_summary: string
- themes: string[] (3-7 items)
- wins: string[] (1-5 items)
- challenges: string[] (1-5 items)
- reflections: string
- next_steps: string[] (1-5 items)

Rules:
- Use only provided context; do NOT invent facts.
- Be supportive, concrete, and avoid judgment.
- Do not mention you are an AI unless asked.
`.trim();
}

export function buildWeeklyUserPrompt(params: {
  weekRangeText: string;       // "2026-02-16 to 2026-02-22"
  entriesText: string;         // 本周日记拼接
  preferencesText?: string;    // 用户偏好（可选）
  ragContextText?: string;     // RAG检索片段（后续接）
}) {
  return `
Week range (calendar week Monday–Sunday):
${params.weekRangeText}

Preferences (if any):
${params.preferencesText ?? ""}

Retrieved context (if any):
${params.ragContextText ?? ""}

Diary entries for the week:
${params.entriesText}
`.trim();
}