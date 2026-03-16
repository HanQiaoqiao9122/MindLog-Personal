import 'package:flutter/foundation.dart';
import '../model/insight_snapshot.dart';
import '../model/monthly_insight.dart';
import 'insights_remote_data_source.dart';
import 'monthly_insights_remote_data_source.dart';

class InsightsRepository {
  final InsightsRemoteDataSource _weeklyRemote;
  final MonthlyInsightsRemoteDataSource _monthlyRemote;

  final ValueNotifier<InsightSnapshot?> weeklyNotifier = ValueNotifier(null);
  final ValueNotifier<MonthlyInsight?> monthlyNotifier = ValueNotifier(null);
  final ValueNotifier<List<MonthlyInsight>> monthlyListNotifier = ValueNotifier(
    [],
  );
  final ValueNotifier<bool> isLoading = ValueNotifier(false);

  InsightsRepository({
    InsightsRemoteDataSource? weeklyRemote,
    MonthlyInsightsRemoteDataSource? monthlyRemote,
  }) : _weeklyRemote = weeklyRemote ?? InsightsRemoteDataSource(),
       _monthlyRemote = monthlyRemote ?? MonthlyInsightsRemoteDataSource();

  Future<void> loadAll() async {
    if (isLoading.value) return;

    isLoading.value = true;
    try {
      await Future.wait([loadWeekly(), loadMonthly(), loadMonthlyList()]);
    } catch (e) {
      debugPrint('InsightsRepository loadAll Error: $e');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> loadWeekly() async {
    final data = await _weeklyRemote.getOrGenerateWeeklyInsight();
    weeklyNotifier.value = data;
  }

  /// 获取/生成最新的月度报告
  Future<void> loadMonthly() async {
    final data = await _monthlyRemote.fetchLatestMonthly();
    monthlyNotifier.value = data;
  }

  /// 获取历史列表
  Future<void> loadMonthlyList() async {
    final list = await _monthlyRemote.fetchAllMonthlyInsights();
    monthlyListNotifier.value = list;
  }

  void dispose() {
    weeklyNotifier.dispose();
    monthlyNotifier.dispose();
    monthlyListNotifier.dispose();
    isLoading.dispose();
  }
}
