import { supabaseRest } from "../_shared/supabase_rest.ts";

export async function fetchUserPreferences(userId: string) {
  const rows = await supabaseRest<any[]>(
    `user_preferences?user_id=eq.${userId}&select=*`,
    "GET",
    undefined,
    { useServiceRole: true },
  );
  return rows?.[0] ?? null;
}

export async function fetchRecentDiaries(params: { userId: string; days: number }) {
  // 取近N天：简单做法，用 entry_date 排序取最近若干条
  // 更严谨做法：用 entry_date >= today-days；等你们统一日期策略后再收紧
  const rows = await supabaseRest<any[]>(
    `diaries?user_id=eq.${params.userId}&select=id,entry_date,content,structured_data&order=entry_date.desc&limit=50`,
    "GET",
    undefined,
    { useServiceRole: true },
  );
  return rows ?? [];
}

export async function upsertWeeklyInsight(params: {
  userId: string;
  startDate: string;
  endDate: string;
  summary: string;
  data: any;
}) {
  // 你们 insights 没有唯一键约束信息，这里先做 “插入一条”
  // 后面如果你们要 period+start_date+end_date 唯一，再改成 upsert
  const payload = {
    user_id: params.userId,
    period: "7d",
    start_date: params.startDate,
    end_date: params.endDate,
    summary: params.summary,
    data: params.data,
  };

  const rows = await supabaseRest<any[]>(
    `insights`,
    "POST",
    payload,
    { useServiceRole: true, preferReturnRep: true },
  );
  return rows?.[0] ?? null;
}

export function prefsToText(prefs: any): string {
  if (!prefs) return "";
  return JSON.stringify(prefs);
}