import { mustEnv } from "./env.ts";

export async function callOpenAIJson<T>(params: {
  system: string;
  user: string;
  model?: string;
  temperature?: number;
}): Promise<T> {
  const openaiKey = mustEnv("OPENAI_API_KEY");

  const body = {
    model: params.model ?? "gpt-4.1-mini",
    messages: [
      { role: "system", content: params.system },
      { role: "user", content: params.user },
    ],
    response_format: { type: "json_object" },
    temperature: params.temperature ?? 0.4,
  };

  const r = await fetch("https://api.openai.com/v1/chat/completions", {
    method: "POST",
    headers: {
      Authorization: `Bearer ${openaiKey}`,
      "Content-Type": "application/json",
    },
    body: JSON.stringify(body),
  });

  if (!r.ok) throw new Error(`OpenAI failed: ${await r.text()}`);

  const data = await r.json();
  const content = data?.choices?.[0]?.message?.content ?? "{}";

  try {
    return JSON.parse(content) as T;
  } catch {
    throw new Error("OpenAI returned non-JSON content");
  }
}