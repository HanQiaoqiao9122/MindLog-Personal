console.log("GEN_ENTRY_VERSION = v2026-02-04-01");
import { serve } from "https://deno.land/std@0.168.0/http/server.ts";

const corsHeaders = {//allowed for cross-origin requests
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

type ReqBody = {//input type
  entry_id: string;     // diaries.id
  raw_text: string;     // diaries.content
  recent_context?: string;
};

type StructuredEntry = {//output type
  title: string;
  daily_summary: string;
  key_moments: string[];
  reflection: string;
};

function json(data: unknown, status = 200) {
  return new Response(JSON.stringify(data), {
    status,
    headers: { "Content-Type": "application/json", ...corsHeaders },
  });
}

function mustEnv(name: string) {//securely get env variable
  const v = Deno.env.get(name);
  if (!v) throw new Error(`Missing env: ${name}`);
  return v;
}

async function getUserIdFromJwt(jwt: string): Promise<string> {//authenticate user
  const supabaseUrl = mustEnv("SUPABASE_URL");
  const anonKey = mustEnv("SUPABASE_ANON_KEY");

  const r = await fetch(`${supabaseUrl}/auth/v1/user`, {
    headers: { Authorization: `Bearer ${jwt}`, apikey: anonKey },
  });

  if (!r.ok) throw new Error(`Auth failed: ${await r.text()}`);
  const user = await r.json();
  if (!user?.id) throw new Error("Auth failed: missing user id");
  return user.id as string;
}

async function generateWithOpenAI(input: {
  raw_text: string;
  recent_context?: string;
}): Promise<StructuredEntry> {
  const openaiKey = mustEnv("OPENAI_API_KEY");

  const systemPrompt = `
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

  const body = {
    model: "gpt-4.1-mini",
    messages: [
      { role: "system", content: systemPrompt },
      {
        role: "user",
        content:
          `Recent context:\n${input.recent_context ?? ""}\n\n` +
          `Raw input:\n${input.raw_text}`,
      },
    ],
    response_format: { type: "json_object" },
    temperature: 0.4,//creativity level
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

  let parsed: any;
  try {
    parsed = JSON.parse(content);
  } catch {
    throw new Error("OpenAI returned non-JSON content");
  }

  if (
    typeof parsed.title !== "string" ||
    typeof parsed.daily_summary !== "string" ||
    !Array.isArray(parsed.key_moments) ||
    typeof parsed.reflection !== "string"
  ) {
    throw new Error("OpenAI JSON missing required fields");
  }

  parsed.key_moments = parsed.key_moments.filter((x: any) => typeof x === "string");
  return parsed as StructuredEntry;
}

async function updateDiaryRow(params: {
  entryId: string;
  userId: string;
  structured: StructuredEntry;
}) {
  const supabaseUrl = mustEnv("SUPABASE_URL");
  const serviceRole = mustEnv("SERVICE_ROLE_KEY");

  // match：diaries
  // - structured_data: jsonb
  // - title: text
  // - updated_at: timestamptz
  const payload = {
    title: params.structured.title,
    structured_data: params.structured, // save jsonb
    updated_at: new Date().toISOString(),
  };

  // only update this person（user_id=eq.<userId>）
  const r = await fetch(
    `${supabaseUrl}/rest/v1/diaries?id=eq.${params.entryId}&user_id=eq.${params.userId}`,
    {
      method: "PATCH",
      headers: {
        Authorization: `Bearer ${serviceRole}`,
        apikey: serviceRole,
        "Content-Type": "application/json",
        Prefer: "return=representation",
      },
      body: JSON.stringify(payload),
    },
  );

  if (!r.ok) throw new Error(`DB update failed: ${await r.text()}`);
  const rows = await r.json();
  return rows?.[0] ?? null;
}

//Serve Handler
serve(async (req) => {
  // 1:Handle CORS request
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  if (req.method !== "POST") return json({ error: "Method not allowed" }, 405);

  try {
    // 2:Authenticate
    const authHeader = req.headers.get("Authorization") || "";
    //3:Parse and validate input
    const match = authHeader.match(/^Bearer\s+(.+)$/i);
    if (!match) return json({ error: "Missing Bearer token" }, 401);
    const jwt = match[1];

    const body = (await req.json()) as ReqBody;
    if (!body.entry_id || !body.raw_text) {
      return json({ error: "entry_id and raw_text are required" }, 400);
    }

    const userId = await getUserIdFromJwt(jwt);//get user id from jwt

    const structured = await generateWithOpenAI({//generate structured data from raw text
      raw_text: body.raw_text,
      recent_context: body.recent_context,
    });

    const updatedRow = await updateDiaryRow({//save the structured data back to the database
      entryId: body.entry_id,
      userId,
      structured,
    });

    // 4:Return success
    return json({ ok: true, entry_id: body.entry_id, structured, updated: updatedRow });
  } catch (e) {
    return json({ ok: false, error: (e as Error).message ?? "Unknown error" }, 500);
  }
});