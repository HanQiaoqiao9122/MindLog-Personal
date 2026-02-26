export type ReqBody = {
  days?: number;     // 默认7
};

export type WeeklyResult = {
  weekly_summary: string;
  themes: string[];
  wins: string[];
  challenges: string[];
  reflections: string;
  next_steps: string[];
};