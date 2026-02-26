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

// attempt 1/2/3：让“重试思路不同”
export function buildEntryUserPrompt(params: {
  rawText: string;
  recentContext?: string;
  preferencesText?: string;
  attempt: 1 | 2 | 3;
}) {
  const style =
    params.attempt === 1
      ? "First attempt: balanced, faithful summary."
      : params.attempt === 2
        ? "Second attempt: emphasize emotions and inner experience; use different phrasing."
        : "Third attempt: emphasize actionable reflection and learning; keep concise and fresh wording.";

  return `
Preferences (if any):
${params.preferencesText ?? ""}

${style}

Recent context:
${params.recentContext ?? ""}

Raw input:
${params.rawText}
`.trim();
}