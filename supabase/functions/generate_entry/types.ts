export type ReqBodyDirect = {
  entry_id: string;
  raw_text?: string;        // 可选：你可以让后端从DB读content，更安全
  recent_context?: string;
  attempt?: 1 | 2 | 3;
};

export type StructuredEntry = {
  title: string;
  daily_summary: string;
  key_moments: string[];
  reflection: string;
};

// Supabase Webhook 常见 payload（我们只用到这些字段）
export type WebhookPayload = {
  type?: "INSERT" | "UPDATE" | string;
  table?: string;
  record?: {
    id?: string;
    user_id?: string;
    content?: string;
    status?: string;
  };
};