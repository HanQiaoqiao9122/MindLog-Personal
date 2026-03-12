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

  // 新增：加载中状态，用于 UI 显示 loading 动画
  final ValueNotifier<bool> isLoading = ValueNotifier(false);

  InsightsRepository({
    InsightsRemoteDataSource? weeklyRemote,
    MonthlyInsightsRemoteDataSource? monthlyRemote,
  }) : _weeklyRemote = weeklyRemote ?? InsightsRemoteDataSource(),
       _monthlyRemote = monthlyRemote ?? MonthlyInsightsRemoteDataSource();

  // 同时并行加载周报和月报，优化页面打开速度
  Future<void> loadAll() async {
    isLoading.value = true;
    try {
      await Future.wait([loadWeekly(), loadMonthly()]);
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> loadWeekly() async {
    final data = await _weeklyRemote.fetchLatestLast7Days();
    weeklyNotifier.value = data;
  }

  Future<void> loadMonthly() async {
    final data = await _monthlyRemote.fetchLatestMonthly();
    monthlyNotifier.value = data;
  }

  void dispose() {
    weeklyNotifier.dispose();
    monthlyNotifier.dispose();
    isLoading.dispose();
  }
}
