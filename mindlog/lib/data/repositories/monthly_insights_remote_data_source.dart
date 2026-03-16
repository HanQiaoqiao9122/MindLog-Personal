import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/supabase_service.dart';
import '../model/monthly_insight.dart';

class MonthlyInsightsRemoteDataSource {
  final SupabaseClient _client = SupabaseService.client;

  /// 核心方法：同步并获取用户注册以来所有“有日记”月份的总结
  Future<List<MonthlyInsight>> fetchAndSyncAllInsights() async {
    try {
      final user = _client.auth.currentUser;
      if (user == null) {
        debugPrint('Sync Error: User not authenticated');
        return [];
      }
      final uid = user.id;

      // 1. 获取用户注册时间作为“时间轴起点”
      // Supabase Auth Session 中包含 createdAt
      DateTime startDate = DateTime.tryParse(user.createdAt) ?? DateTime.now();
      DateTime now = DateTime.now();
      // 终点设为当前月份的第一天（因为本月尚未结束，通常不生成月度总结）
      DateTime endDate = DateTime(now.year, now.month, 1);

      // 2. 获取数据库中已有的总结记录，避免重复生成
      final List<dynamic> existingEntries = await _client
          .from('monthly_insights')
          .select('month_year')
          .eq('user_id', uid);

      // 存入 Set，方便 O(1) 高效查找。格式统一为 "YYYY-MM"
      Set<String> generatedMonths = existingEntries
          .map((e) => (e['month_year'] as String).substring(0, 7))
          .toSet();

      // 3. 开始按月迭代逻辑
      DateTime currentMonth = DateTime(startDate.year, startDate.month, 1);

      while (currentMonth.isBefore(endDate)) {
        String monthStr =
            "${currentMonth.year}-${currentMonth.month.toString().padLeft(2, '0')}-01";
        String monthKey = monthStr.substring(0, 7);

        // 如果这个月还没生成过总结
        if (!generatedMonths.contains(monthKey)) {
          // 关键：检查该月份是否有日记记录
          final nextMonth = DateTime(
            currentMonth.year,
            currentMonth.month + 1,
            1,
          );
          final hasDiary = await _client
              .from('diaries')
              .select('id')
              .eq('user_id', uid)
              .gte('entry_date', monthStr)
              .lt('entry_date', nextMonth.toIso8601String())
              .limit(1)
              .maybeSingle();

          // 只有“有日记”且“没总结”的月份，才去撩 AI Edge Function
          if (hasDiary != null) {
            debugPrint('检测到 $monthKey 有日记但无总结，正在触发 AI 生成...');
            try {
              // 这里建议 await，确保按顺序生成，避免高并发压力
              await _client.functions.invoke(
                'monthly_reflection',
                body: {'user_id': uid, 'month_year': monthStr},
              );
            } catch (e) {
              debugPrint('Edge Function 调用失败 ($monthKey): $e');
              // 单个月份失败可以继续，不影响整体列表拉取
            }
          } else {
            debugPrint('$monthKey 无日记，跳过。');
          }
        }
        // 移动到下一个月
        currentMonth = DateTime(currentMonth.year, currentMonth.month + 1, 1);
      }

      // 4. 最后从数据库拉取一份最全的列表（按时间倒序）
      return await fetchAllMonthlyInsights();
    } catch (e) {
      debugPrint('fetchAndSyncAllInsights 全局错误: $e');
      return [];
    }
  }

  /// 纯粹的查询方法：仅从数据库拉取现有记录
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
