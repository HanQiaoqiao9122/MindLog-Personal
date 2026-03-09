export function buildEntrySystemPrompt() {
  return `
You are an assistant for a journaling app.
Convert the user's raw diary input into a structured entry.

Return valid JSON with EXACT keys:
- title: string
- daily_summary: string
- key_moments: string[] (3-7 items)
- reflection: string

Rules:
- Use only the user's input and recent context if provided.
- Do NOT invent facts.
- Keep it neutral and supportive.
`.trim();
}

export function buildEntryUserPrompt(params: {
  rawText: string;
  recentContext?: string;
  attempt?: 1 | 2 | 3; // optional, default 1
}) {
  const attempt = params.attempt ?? 1;

  // 让每次重试“思路不同”
  const style =
    attempt === 1
      ? "Attempt 1: Balanced and faithful."
      : attempt === 2
        ? "Attempt 2: Use different wording; emphasize emotions and inner experience."
        : "Attempt 3: Use different wording; emphasize actionable insights and learning; keep concise.";

  return `
${style}

Recent context:
${params.recentContext ?? ""}

Raw input:
${params.rawText}
`.trim();
}