import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/supabase_service.dart';
import '../model/insight_snapshot.dart';

class InsightsRemoteDataSource {
  final SupabaseClient _client = SupabaseService.client;

  static const String _selectColumns = '''
    id,
    start_date,
    end_date,
    total_entries,
    last_7_days_count,
    last_7_days_emotions,
    overall_mood_word,
    overall_mood_text,
    key_insights,
    ai_suggestions,
    best_period_summary,
    created_at
  ''';

  String _requireUserId() {
    final uid = _client.auth.currentUser?.id;
    if (uid == null) throw Exception('Not authenticated');
    return uid;
  }

  // 获取最近七天是否有日记
  Future<bool> checkIfDiaryExistsInLast7Days(
    DateTime startDate,
    DateTime endDate,
  ) async {
    final uid = _requireUserId();

    final res = await _client
        .from('insights')
        .select('id')
        .eq('user_id', uid)
        .gte('start_date', startDate.toIso8601String().split('T').first)
        .lte('end_date', endDate.toIso8601String().split('T').first)
        .maybeSingle();

    return res != null; // 如果返回的记录不为空，说明有日记
  }

  // 获取最新的周报
  Future<InsightSnapshot?> fetchLatestLast7Days() async {
    final uid = _requireUserId();

    final res = await _client
        .from('insights')
        .select(_selectColumns)
        .eq('user_id', uid)
        .order('end_date', ascending: false)
        .order('created_at', ascending: false)
        .limit(1)
        .maybeSingle();

    if (res == null) return null;
    return InsightSnapshot.fromJson(Map<String, dynamic>.from(res));
  }

  // 请求生成 weekly insight
  Future<void> generateWeeklyInsight(
    DateTime startDate,
    DateTime endDate,
  ) async {
    // 使用 _client 而不是 supabase
    final res = await _client.functions.invoke(
      'weekly_reflection',
      body: {'name': 'Functions'},
    );
    final data = res.data;

    if (data != null) {
      // 不需要再调用 execute()，直接 await upsert 即可
      await _client.from('insights').upsert({
        'user_id': _requireUserId(),
        'start_date': startDate.toIso8601String(),
        'end_date': endDate.toIso8601String(),
        'last_7_days_emotions': data['last_7_days_emotions'],
        'overall_mood_word': data['overall_mood_word'],
        'overall_mood_text': data['overall_mood_text'],
        'key_insights': data['key_insights'],
        'ai_suggestions': data['ai_suggestions'],
        'best_period_summary': data['best_period_summary'],
        'created_at': DateTime.now().toIso8601String(),
      }); // upsert 自身就会执行插入或更新
    }
  }
}
