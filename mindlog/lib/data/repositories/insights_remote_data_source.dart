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

  String _dateOnly(DateTime date) => date.toIso8601String().split('T').first;

  /// 判断最近七天是否有日记（这里用你的日记表名替换 'diaries'）
  Future<bool> checkIfDiaryExistsInLast7Days(
    DateTime startDate,
    DateTime endDate,
  ) async {
    final uid = _requireUserId();

    final res = await _client
        .from('diaries') // 真实日记表名
        .select('id')
        .eq('user_id', uid)
        .gte('entry_date', _dateOnly(startDate)) // 日记日期字段
        .lte('entry_date', _dateOnly(endDate))
        .limit(1)
        .maybeSingle();

    return res != null;
  }

  /// 判断今天是否已经生成过 insight
  Future<InsightSnapshot?> fetchTodayInsight() async {
    final uid = _requireUserId();
    final today = DateTime.now();
    final todayStart = DateTime(today.year, today.month, today.day);
    final tomorrowStart = todayStart.add(const Duration(days: 1));

    final res = await _client
        .from('insights')
        .select(_selectColumns)
        .eq('user_id', uid)
        .gte('created_at', todayStart.toIso8601String())
        .lt('created_at', tomorrowStart.toIso8601String())
        .order('created_at', ascending: false)
        .limit(1)
        .maybeSingle();

    if (res == null) return null;
    return InsightSnapshot.fromJson(Map<String, dynamic>.from(res));
  }

  /// 获取最新的 insight
  Future<InsightSnapshot?> fetchLatestInsight() async {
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

  /// 调用 AI 生成 weekly insight（保持接口原样）
  Future<void> generateWeeklyInsight(
    DateTime startDate,
    DateTime endDate,
  ) async {
    final res = await _client.functions.invoke(
      'weekly_reflection',
      body: {'name': 'Functions'}, // 保持原接口
    );

    final data = res.data;
    if (data == null) {
      throw Exception('weekly_reflection returned null');
    }

    final uid = _requireUserId();
    await _client.from('insights').insert({
      'user_id': uid,
      'start_date': _dateOnly(startDate),
      'end_date': _dateOnly(endDate),
      'last_7_days_emotions': data['last_7_days_emotions'],
      'overall_mood_word': data['overall_mood_word'],
      'overall_mood_text': data['overall_mood_text'],
      'key_insights': data['key_insights'],
      'ai_suggestions': data['ai_suggestions'],
      'best_period_summary': data['best_period_summary'],
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  /// 总流程入口
  Future<InsightSnapshot?> getOrGenerateWeeklyInsight() async {
    final now = DateTime.now();
    final endDate = DateTime(now.year, now.month, now.day);
    final startDate = endDate.subtract(const Duration(days: 6));

    // 1. 判断最近七天是否有日记
    final hasDiary = await checkIfDiaryExistsInLast7Days(startDate, endDate);
    if (!hasDiary) {
      return null;
    }

    // 2. 今天是否已经生成过
    final todayInsight = await fetchTodayInsight();
    if (todayInsight != null) {
      return todayInsight;
    }

    // 3. 今天没有 -> 调用 AI
    await generateWeeklyInsight(startDate, endDate);

    // 4. 返回最新生成的数据
    return await fetchLatestInsight();
  }
}
