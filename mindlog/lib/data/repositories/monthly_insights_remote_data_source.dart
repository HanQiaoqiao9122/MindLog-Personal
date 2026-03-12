import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/supabase_service.dart';
import '../model/monthly_insight.dart';

class MonthlyInsightsRemoteDataSource {
  final SupabaseClient _client = SupabaseService.client;

  Future<MonthlyInsight?> fetchLatestMonthly() async {
    final uid = _client.auth.currentUser?.id;
    if (uid == null) throw Exception('Not authenticated');

    // 计算当前月份的1号，任何早于此时间的月份都是“已完成”的月份
    final now = DateTime.now();
    final firstOfCurrentMonth = DateTime(
      now.year,
      now.month,
      1,
    ).toIso8601String();

    final res = await _client
        .from('monthly_insights')
        .select('*')
        .eq('user_id', uid)
        // 关键逻辑：只获取本月1号之前的记录
        .lt('month_year', firstOfCurrentMonth)
        .order('month_year', ascending: false)
        .limit(1)
        .maybeSingle();

    if (res == null) return null;

    try {
      return MonthlyInsight.fromJson(Map<String, dynamic>.from(res));
    } catch (e, stackTrace) {
      debugPrint('MonthlyInsight fail: $e');
      debugPrint(stackTrace.toString());
      return null;
    }
  }
}
