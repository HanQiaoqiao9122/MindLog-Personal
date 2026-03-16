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

  final ValueNotifier<bool> isLoading = ValueNotifier(false);

  InsightsRepository({
    InsightsRemoteDataSource? weeklyRemote,
    MonthlyInsightsRemoteDataSource? monthlyRemote,
  }) : _weeklyRemote = weeklyRemote ?? InsightsRemoteDataSource(),
       _monthlyRemote = monthlyRemote ?? MonthlyInsightsRemoteDataSource();

  Future<void> loadAll() async {
    isLoading.value = true;
    try {
      await Future.wait([loadWeekly(), loadMonthly()]);
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> loadWeekly() async {
    final data = await _weeklyRemote.getOrGenerateWeeklyInsight();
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
