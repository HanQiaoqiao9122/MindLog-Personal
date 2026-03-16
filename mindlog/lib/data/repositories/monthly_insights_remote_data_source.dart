import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/supabase_service.dart'; // 确保路径正确
import '../model/monthly_insight.dart';

class MonthlyInsightsRemoteDataSource {
  final SupabaseClient _client = SupabaseService.client;

  Future<MonthlyInsight?> fetchLatestMonthly() async {
    try {
      final uid = _client.auth.currentUser?.id;
      if (uid == null) throw Exception('User not authenticated');

      final now = DateTime.now();
      // 目标月份：上个月的 1 号
      final targetMonthDate = DateTime(now.year, now.month - 1, 1);
      final monthString =
          "${targetMonthDate.year}-${targetMonthDate.month.toString().padLeft(2, '0')}-01";

      // 本月 1 号（用于查询日记范围）
      final firstOfCurrentMonth = DateTime(
        now.year,
        now.month,
        1,
      ).toIso8601String();

      // --- 步骤 1: 判断上个月是否有日记 ---
      // 假设日记表名为 'posts'
      final postsCheck = await _client
          .from('posts')
          .select('id')
          .eq('user_id', uid)
          .gte('created_at', monthString)
          .lt('created_at', firstOfCurrentMonth)
          .limit(1)
          .maybeSingle();

      if (postsCheck == null) {
        debugPrint('上个月没有日记，跳过生成。');
        return null;
      }

      // --- 步骤 2: 判断本月是否已经生成过该月的 Insight ---
      final existingRecord = await _client
          .from('monthly_insights')
          .select()
          .eq('user_id', uid)
          .eq('month_year', monthString)
          .order('created_at', ascending: false)
          .limit(1)
          .maybeSingle();

      if (existingRecord != null) {
        debugPrint('找到已有记录，直接返回。');
        return MonthlyInsight.fromJson(existingRecord);
      }

      // --- 步骤 3: 调用 Edge Function 生成 ---
      // 10天 Hash 逻辑由后端 Function 内部判断
      debugPrint('正在调用 Edge Function 生成 Monthly Insight...');
      final response = await _client.functions.invoke(
        'monthly_reflection',
        body: {'user_id': uid, 'month_year': monthString},
      );

      if (response.data != null) {
        // 注意：确保 Edge Function 最后执行了 .select().single() 并返回了该行数据
        return MonthlyInsight.fromJson(
          Map<String, dynamic>.from(response.data),
        );
      }
    } catch (e, stackTrace) {
      debugPrint('fetchLatestMonthly Error: $e');
      debugPrint(stackTrace.toString());
    }

    return null;
  }

  Future<List<MonthlyInsight>> fetchAllMonthlyInsights() async {
    try {
      final uid = _client.auth.currentUser?.id;
      if (uid == null) throw Exception('User not authenticated');

      // 查询该用户所有的月度洞察，按时间倒序排列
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
