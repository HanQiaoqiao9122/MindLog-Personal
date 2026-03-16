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

  /// 页面加载时的统一入口
  Future<void> loadAll() async {
    if (isLoading.value) return;

    isLoading.value = true;
    try {
      // 同时加载周报同步和历史月报同步
      await Future.wait([loadWeekly(), syncAndLoadMonthlyHistory()]);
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

  /// 核心逻辑：同步并更新 UI 列表
  Future<void> syncAndLoadMonthlyHistory() async {
    // 调用 DataSource 执行扫描补全逻辑
    final list = await _monthlyRemote.fetchAndSyncAllInsights();

    // 更新历史列表数据源
    monthlyListNotifier.value = list;

    // 更新“最新一月”的数据源（通常是列表中的第一项）
    if (list.isNotEmpty) {
      monthlyNotifier.value = list.first;
    }
  }

  // 释放资源
  void dispose() {
    weeklyNotifier.dispose();
    monthlyNotifier.dispose();
    monthlyListNotifier.dispose();
    isLoading.dispose();
  }
}
