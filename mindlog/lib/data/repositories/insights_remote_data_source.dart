import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/supabase_service.dart';
import '../model/insight_snapshot.dart';
import '../model/diary_schema.dart';

class InsightsRemoteDataSource {
  final SupabaseClient _client = SupabaseService.client;

  static const String _selectColumns = '''
    id, start_date, end_date, total_entries, last_7_days_count,
    last_7_days_emotions, overall_mood_word, overall_mood_text,
    key_insights, ai_suggestions, best_period_summary, created_at,
    last_diary_updated_at
  ''';

  String _requireUserId() {
    final uid = _client.auth.currentUser?.id;
    if (uid == null) throw Exception('Not authenticated');
    return uid;
  }

  String _dateOnly(DateTime date) => date.toIso8601String().split('T').first;

  /// 计算最近七天范围（T-7 ~ T-1）
  Map<String, DateTime> _getLast7DaysRangeExcludingToday() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final startDate = today.subtract(const Duration(days: 7));
    final endDate = today.subtract(const Duration(days: 1));
    return {'startDate': startDate, 'endDate': endDate};
  }

  /// 获取指定范围内已完成(final)日记的最晚更新时间
  Future<DateTime?> _getLatestFinalDiaryUpdate(
    DateTime start,
    DateTime end,
  ) async {
    final uid = _requireUserId();
    final res = await _client
        .from(DiarySchema.table)
        .select('updated_at')
        .eq('user_id', uid)
        .eq('status', DiarySchema.statusFinal)
        .gte('entry_date', _dateOnly(start))
        .lte('entry_date', _dateOnly(end))
        .order('updated_at', ascending: false)
        .limit(1)
        .maybeSingle();

    if (res == null) return null;
    return DateTime.tryParse(res['updated_at'] ?? '');
  }

  /// 获取指定日期范围内的最新 Insight 记录
  Future<InsightSnapshot?> fetchInsightByRange(
    DateTime start,
    DateTime end,
  ) async {
    final uid = _requireUserId();
    final res = await _client
        .from('insights')
        .select(_selectColumns)
        .eq('user_id', uid)
        .eq('start_date', _dateOnly(start))
        .eq('end_date', _dateOnly(end))
        .order('created_at', ascending: false)
        .limit(1)
        .maybeSingle();

    if (res == null) return null;
    return InsightSnapshot.fromJson(Map<String, dynamic>.from(res));
  }

  /// 调用后端生成（需后端配合存储 lastUpdate）
  Future<void> generateWeeklyInsight(
    DateTime startDate,
    DateTime endDate,
    DateTime lastUpdate,
  ) async {
    final uid = _requireUserId();
    final res = await _client.functions.invoke(
      'weekly_reflection',
      body: {
        'user_id': uid,
        'start_date': _dateOnly(startDate),
        'end_date': _dateOnly(endDate),
        'last_diary_updated_at': lastUpdate.toIso8601String(),
      },
    );

    if (res.status != 200)
      throw Exception('Edge function failed: ${res.status}');
  }

  /// 【总流程逻辑】核心改动：加入日期校验与内容变更校验
  Future<InsightSnapshot?> getOrGenerateWeeklyInsight() async {
    final range = _getLast7DaysRangeExcludingToday();
    final startDate = range['startDate']!;
    final endDate = range['endDate']!;

    // 1. 判断是否有日记并获取指纹 (逻辑：没有日记则不生成)
    final latestUpdate = await _getLatestFinalDiaryUpdate(startDate, endDate);
    if (latestUpdate == null) {
      debugPrint('No final diaries found for range: $startDate ~ $endDate');
      return null;
    }

    // 2. 检查现有缓存
    final existing = await fetchInsightByRange(startDate, endDate);

    if (existing != null) {
      // 判定条件 A: 今天是否已生成
      final bool isToday =
          _dateOnly(existing.createdAt) == _dateOnly(DateTime.now());
      // 判定条件 B: 日记内容是否未变更 (对比时间戳)
      final bool isUpToDate =
          existing.lastDiaryUpdatedAt?.isAtSameMomentAs(latestUpdate) ?? false;

      // 只有同时满足“今天生成”且“日记没变”，才直接返回
      if (isToday && isUpToDate) {
        debugPrint('Cache Hit: Returning existing fresh insight.');
        return existing;
      }
      debugPrint(
        'Cache Miss: Reason -> isToday: $isToday, isUpToDate: $isUpToDate',
      );
    }

    // 3. 不满足缓存条件，执行 AI 生成
    try {
      await generateWeeklyInsight(startDate, endDate, latestUpdate);
      // 4. 生成完成后拉取最新结果
      return await fetchInsightByRange(startDate, endDate);
    } catch (e) {
      debugPrint('Weekly Insight Generation Error: $e');
      // 容错：生成失败则尽量返回旧数据
      return existing;
    }
  }
}
