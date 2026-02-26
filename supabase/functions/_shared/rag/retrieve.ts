export async function retrieveRagContext(_params: {
  userId: string;
  days: number;
  queryText: string;
}): Promise<{ contextText: string; sourceIds: string[] }> {
  // TODO: 接你们之后的 diary_chunks + pgvector 检索
  return { contextText: "", sourceIds: [] };
}