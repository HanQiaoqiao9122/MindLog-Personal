import 'package:flutter/foundation.dart';
import '../model/weekly_insight.dart';
import 'insights_remote_data_source.dart';

class InsightsRepository {
  final InsightsRemoteDataSource _remote;

  final ValueNotifier<WeeklyInsight?> weeklyNotifier = ValueNotifier(null);

  InsightsRepository({InsightsRemoteDataSource? remote})
    : _remote = remote ?? InsightsRemoteDataSource();

  Future<WeeklyInsight?> loadLatestWeekly() async {
    final w = await _remote.fetchLatestWeekly();
    weeklyNotifier.value = w;
    return w;
  }
}
