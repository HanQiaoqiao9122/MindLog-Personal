export async function retrieveRagContext(_params: {
  userId: string;
  startDate: string; // YYYY-MM-DD
  endDate: string;   // YYYY-MM-DD
  queryText: string;
}): Promise<{ contextText: string; sourceIds: string[] }> {
  // TODO (when you add diary_chunks + pgvector):
  // 1) Embed queryText
  // 2) Vector search diary_chunks where:
  //    user_id = userId AND entry_date between startDate/endDate
  // 3) Return topK chunk_text + chunk ids
  return { contextText: "", sourceIds: [] };
}