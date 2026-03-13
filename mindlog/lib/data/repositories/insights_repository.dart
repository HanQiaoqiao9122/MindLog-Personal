import 'package:flutter/foundation.dart';
import '../model/insight_snapshot.dart';
import '../model/monthly_insight.dart';
import 'insights_remote_data_source.dart';
import 'monthly_insights_remote_data_source.dart';

class InsightsRepository {
  final InsightsRemoteDataSource _weeklyRemote;

  final ValueNotifier<InsightSnapshot?> weeklyNotifier = ValueNotifier(null);
  final ValueNotifier<bool> isLoading = ValueNotifier(false);

  InsightsRepository({InsightsRemoteDataSource? weeklyRemote})
    : _weeklyRemote = weeklyRemote ?? InsightsRemoteDataSource();

  // 加载周报
  Future<void> loadWeekly() async {
    final today = DateTime.now();
    final last7DaysStart = today.subtract(Duration(days: 7));
    final last7DaysEnd = today;

    final diaryExists = await _weeklyRemote.checkIfDiaryExistsInLast7Days(
      last7DaysStart,
      last7DaysEnd,
    );

    if (diaryExists) {
      final data = await _weeklyRemote.fetchLatestLast7Days();

      if (data == null) {
        // 情况 1: 前七天有日记，但今天还没生成周报，调用后端生成周报
        await _weeklyRemote.generateWeeklyInsight(last7DaysStart, last7DaysEnd);
      } else {
        // 情况 2: 前七天有日记，今天已生成周报，如果内容不变，直接返回现有数据
        weeklyNotifier.value = data;
      }
    } else {
      // 情况 3: 如果前七天没有日记，或者需要重新生成，调用后端生成周报
      await _weeklyRemote.generateWeeklyInsight(last7DaysStart, last7DaysEnd);
    }
  }

  void dispose() {
    weeklyNotifier.dispose();
    isLoading.dispose();
  }
}
