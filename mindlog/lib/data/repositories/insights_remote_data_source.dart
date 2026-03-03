import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/supabase_service.dart';
import '../model/weekly_insight.dart';

class InsightsRemoteDataSource {
  final SupabaseClient _client = SupabaseService.client;

  Future<WeeklyInsight?> fetchLatestWeekly() async {
    final uid = _client.auth.currentUser?.id;
    if (uid == null) throw Exception('Not authenticated');

    final res = await _client
        .from('insights')
        .select(
          'id,period,start_date,end_date,habit_streak,total_days,weekly_ai_insights,encouragement,sentiment_overall,neural_patterns,created_at',
        )
        .eq('user_id', uid)
        .eq('period', 'weekly')
        .order('created_at', ascending: false)
        .limit(1)
        .maybeSingle();

    if (res == null) return null;
    return WeeklyInsight.fromJson(res);
  }
}
