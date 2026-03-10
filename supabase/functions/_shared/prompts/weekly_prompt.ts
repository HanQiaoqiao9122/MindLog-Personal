export type WeeklyOutput = {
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
Given the user's last 7 days of diary content (and retrieved context if provided),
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
- Be supportive and concrete.
`.trim();
}

export function buildWeeklyUserPrompt(params: {
  entriesText: string;          // 7天日记拼起来 or RAG拼出来
  preferencesText?: string;
  ragContextText?: string;      // 预留：topK chunks
}) {
  return `
Preferences (if any):
${params.preferencesText ?? ""}

Retrieved context (if any):
${params.ragContextText ?? ""}

Last 7 days entries:
${params.entriesText}
`.trim();
}