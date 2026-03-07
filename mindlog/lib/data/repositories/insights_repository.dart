import 'package:flutter/foundation.dart';
import '../model/insight_snapshot.dart';
import 'insights_remote_data_source.dart';

class InsightsRepository {
  final InsightsRemoteDataSource _remote;

  final ValueNotifier<InsightSnapshot?> last7DaysNotifier =
      ValueNotifier<InsightSnapshot?>(null);

  final ValueNotifier<InsightSnapshot?> monthlyNotifier =
      ValueNotifier<InsightSnapshot?>(null);

  InsightsRepository({InsightsRemoteDataSource? remote})
    : _remote = remote ?? InsightsRemoteDataSource();

  /// Load latest rolling last 7 days insight
  Future<InsightSnapshot?> loadLatestLast7Days() async {
    final insight = await _remote.fetchLatestLast7Days();
    last7DaysNotifier.value = insight;
    return insight;
  }

  /// Load latest monthly summary insight
  Future<InsightSnapshot?> loadLatestMonthly() async {
    final insight = await _remote.fetchLatestMonthly();
    monthlyNotifier.value = insight;
    return insight;
  }

  /// Single Insight page entry point
  Future<void> loadAllInsights() async {
    final last7 = await _remote.fetchLatestLast7Days();
    final monthly = await _remote.fetchLatestMonthly();

    last7DaysNotifier.value = last7;
    monthlyNotifier.value = monthly;
  }

  void clear() {
    last7DaysNotifier.value = null;
    monthlyNotifier.value = null;
  }

  void dispose() {
    last7DaysNotifier.dispose();
    monthlyNotifier.dispose();
  }
}
