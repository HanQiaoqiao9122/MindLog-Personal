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

export async function fetchDiariesInRange(params: {
  userId: string;
  startDate: string; // YYYY-MM-DD
  endDate: string;   // YYYY-MM-DD
}) {
  const rows = await supabaseRest<any[]>(
    `diaries?user_id=eq.${params.userId}` +
      `&entry_date=gte.${params.startDate}` +
      `&entry_date=lte.${params.endDate}` +
      `&select=id,entry_date,content,structured_data,status` +
      `&order=entry_date.asc`,
    "GET",
    undefined,
    { useServiceRole: true },
  );
  return rows ?? [];
}

export async function insertWeeklyInsight(params: {
  userId: string;
  startDate: string;
  endDate: string;
  summary: string;
  data: any;
}) {
  const payload = {
    user_id: params.userId,
    period: "7d", // 你也可以改成 "week"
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