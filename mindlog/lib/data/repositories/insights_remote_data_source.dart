import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/supabase_service.dart';
import '../model/insight_snapshot.dart';
import '../model/diary_schema.dart';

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
    if (uid == null) {
      throw Exception('Not authenticated');
    }
    return uid;
  }

  String _dateOnly(DateTime date) {
    return date.toIso8601String().split('T').first;
  }

  /// 最近七天，不包括今天
  ///
  /// 例如今天是 2026-03-15：
  /// startDate = 2026-03-08
  /// endDate   = 2026-03-14
  Map<String, DateTime> _getLast7DaysRangeExcludingToday() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final endDate = today.subtract(const Duration(days: 1));
    final startDate = endDate.subtract(const Duration(days: 6));

    return {'startDate': startDate, 'endDate': endDate};
  }

  /// 1. 判断最近七天（不包括今天）是否有日记
  ///
  /// 只统计 status = final 的日记。
  /// 如果你们希望 raw_draft / need_review 也算，可以把 status 条件删掉。
  Future<bool> checkIfDiaryExistsInLast7DaysExcludingToday() async {
    final uid = _requireUserId();
    final range = _getLast7DaysRangeExcludingToday();
    final startDate = range['startDate']!;
    final endDate = range['endDate']!;

    final res = await _client
        .from(DiarySchema.table)
        .select('id')
        .eq('user_id', uid)
        .eq('status', DiarySchema.statusFinal)
        .gte('entry_date', _dateOnly(startDate))
        .lte('entry_date', _dateOnly(endDate))
        .limit(1)
        .maybeSingle();

    return res != null;
  }

  /// 2. 判断今天是否已经生成过 insight
  Future<InsightSnapshot?> fetchTodayInsight() async {
    final uid = _requireUserId();

    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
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

  /// 3. 获取最新一条 insight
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

  /// 4. 调用 weekly_reflection 生成 weekly insight
  ///
  /// 后端要求接收：
  /// - userId
  /// - startDate
  /// - endDate
  ///
  /// 且最近七天不包括今天。
  Future<void> generateWeeklyInsight() async {
    final uid = _requireUserId();
    final range = _getLast7DaysRangeExcludingToday();
    final startDate = range['startDate']!;
    final endDate = range['endDate']!;

    final requestBody = {
      'userId': uid,
      'startDate': _dateOnly(startDate),
      'endDate': _dateOnly(endDate),
    };

    final res = await _client.functions.invoke(
      'weekly_reflection',
      body: requestBody,
    );

    final data = res.data;
    if (data == null) {
      throw Exception('weekly_reflection returned null');
    }

    await _client.from('insights').insert({
      'user_id': uid,
      'start_date': _dateOnly(startDate),
      'end_date': _dateOnly(endDate),
      'total_entries': data['total_entries'],
      'last_7_days_count': data['last_7_days_count'],
      'last_7_days_emotions': data['last_7_days_emotions'],
      'overall_mood_word': data['overall_mood_word'],
      'overall_mood_text': data['overall_mood_text'],
      'key_insights': data['key_insights'],
      'ai_suggestions': data['ai_suggestions'],
      'best_period_summary': data['best_period_summary'],
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  /// 5. 总流程
  ///
  /// - 最近七天（不包括今天）没有日记 -> 返回 null
  /// - 有日记且今天已经生成过 -> 直接返回今天那条 insight
  /// - 有日记且今天没生成过 -> 调 AI 生成，再返回最新一条
  Future<InsightSnapshot?> getOrGenerateWeeklyInsight() async {
    final hasDiary = await checkIfDiaryExistsInLast7DaysExcludingToday();

    if (!hasDiary) {
      return null;
    }

    final todayInsight = await fetchTodayInsight();
    if (todayInsight != null) {
      return todayInsight;
    }

    await generateWeeklyInsight();
    return await fetchLatestInsight();
  }
}
