import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/supabase_service.dart';
import '../model/monthly_insight.dart';

class MonthlyInsightsRemoteDataSource {
  // 使用 SupabaseService 提供的 client
  final SupabaseClient _client = SupabaseService.client;

  Future<MonthlyInsight?> fetchLatestMonthly() async {
    try {
      final uid = _client.auth.currentUser?.id;
      if (uid == null) throw Exception('User not authenticated');

      final now = DateTime.now();
      final targetMonthDate = DateTime(now.year, now.month - 1, 1);
      final monthString =
          "${targetMonthDate.year}-${targetMonthDate.month.toString().padLeft(2, '0')}-01";
      final firstOfCurrentMonth = DateTime(
        now.year,
        now.month,
        1,
      ).toIso8601String();

      // 1. 检查 diaries 表是否有记录
      final diaryCheck = await _client
          .from('diaries')
          .select('id')
          .eq('user_id', uid)
          .gte('entry_date', monthString)
          .lt('entry_date', firstOfCurrentMonth)
          .limit(1)
          .maybeSingle();

      if (diaryCheck == null) return null;

      // 2. 检查 monthly_insights 是否已生成过
      final existingRecord = await _client
          .from('monthly_insights')
          .select()
          .eq('user_id', uid)
          .eq('month_year', monthString)
          .maybeSingle();

      if (existingRecord != null) {
        return MonthlyInsight.fromJson(existingRecord);
      }

      // 3. 调用 Edge Function 生成
      final response = await _client.functions.invoke(
        'monthly_reflection',
        body: {'user_id': uid, 'month_year': monthString},
      );

      if (response.data != null && response.data['data'] != null) {
        return MonthlyInsight.fromJson(
          Map<String, dynamic>.from(response.data['data']),
        );
      }
    } catch (e) {
      debugPrint('fetchLatestMonthly Error: $e');
    }
    return null;
  }

  Future<List<MonthlyInsight>> fetchAllMonthlyInsights() async {
    try {
      final uid = _client.auth.currentUser?.id;
      if (uid == null) return [];

      final List<dynamic> response = await _client
          .from('monthly_insights')
          .select()
          .eq('user_id', uid)
          .order('month_year', ascending: false);

      return response
          .map(
            (json) => MonthlyInsight.fromJson(Map<String, dynamic>.from(json)),
          )
          .toList();
    } catch (e) {
      debugPrint('fetchAllMonthlyInsights Error: $e');
      return [];
    }
  }
}
