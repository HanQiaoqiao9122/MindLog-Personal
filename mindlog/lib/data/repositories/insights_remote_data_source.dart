import 'package:flutter/foundation.dart';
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

  /// 计算日期范围（最近七天，不包括今天）
  Map<String, DateTime> _getLast7DaysRangeExcludingToday() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final startDate = DateTime(today.year, today.month, today.day - 7);
    final endDate = DateTime(today.year, today.month, today.day - 1);

    debugPrint(
      'RANGE_FROM_FUNCTION = ${_dateOnly(startDate)} ~ ${_dateOnly(endDate)}',
    );
    return {'startDate': startDate, 'endDate': endDate};
  }

  /// 1. 判断指定范围内是否有日记
  Future<bool> checkIfDiaryExistsInRange(
    DateTime startDate,
    DateTime endDate,
  ) async {
    final uid = _requireUserId();

    debugPrint(
      'check diary range: ${_dateOnly(startDate)} ~ ${_dateOnly(endDate)}',
    );

    final res = await _client
        .from(DiarySchema.table)
        .select('id')
        .eq('user_id', uid)
        .gte('entry_date', _dateOnly(startDate))
        .lte('entry_date', _dateOnly(endDate))
        .limit(1)
        .maybeSingle();

    debugPrint('check diary result: $res');
    return res != null;
  }

  /// 2. 核心修改：根据 startDate 和 endDate 匹配已生成的 Insight
  Future<InsightSnapshot?> fetchInsightByRange(
    DateTime startDate,
    DateTime endDate,
  ) async {
    final uid = _requireUserId();
    final res = await _client
        .from('insights')
        .select(_selectColumns)
        .eq('user_id', uid)
        .eq('start_date', _dateOnly(startDate))
        .eq('end_date', _dateOnly(endDate))
        .order('created_at', ascending: false)
        .limit(1)
        .maybeSingle();

    debugPrint('fetchInsightByRange result: $res');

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

  /// 4. 调用后端生成
  Future<void> generateWeeklyInsight(
    DateTime startDate,
    DateTime endDate,
  ) async {
    final uid = _requireUserId();

    final requestBody = {
      'user_id': uid,
      'start_date': _dateOnly(startDate),
      'end_date': _dateOnly(endDate),
    };

    final res = await _client.functions.invoke(
      'weekly_reflection',
      body: requestBody,
    );

    if (res.status != 200) {
      throw Exception('weekly_reflection failed: status=${res.status}');
    }
  }

  /// 5. 总流程
  Future<InsightSnapshot?> getOrGenerateWeeklyInsight() async {
    debugPrint('start getOrGenerateWeeklyInsight');

    // 第一步：先确定这周的“身份标签”（startDate 和 endDate）
    final range = _getLast7DaysRangeExcludingToday();
    final startDate = range['startDate']!;
    final endDate = range['endDate']!;

    // 第二步：判断这周有没有写日记
    final hasDiary = await checkIfDiaryExistsInRange(startDate, endDate);
    if (!hasDiary) {
      debugPrint('no diary in range: $startDate ~ $endDate');
      return null;
    }

    // 第三步：根据标签去找，看是不是已经生成过了
    final existingInsight = await fetchInsightByRange(startDate, endDate);

    if (existingInsight != null) {
      debugPrint(
        'Insight already exists for this period, returning existing one.',
      );
      return existingInsight;
    }

    // 第四步：真的没有，才调 AI 生成
    debugPrint('calling generateWeeklyInsight...');
    await generateWeeklyInsight(startDate, endDate);

    // 第五步：生成完后取回结果
    return await fetchInsightByRange(startDate, endDate);
  }
}
