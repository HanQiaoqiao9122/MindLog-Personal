import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/supabase_service.dart';
import '../model/insight_snapshot.dart';

class InsightsRemoteDataSource {
  final SupabaseClient _client = SupabaseService.client;

  static const String _selectColumns = '''
    id,
    period,
    start_date,
    end_date,
    total_entries,
    last_7_days_count,
    last_7_days_emotions,
    overall_mood,
    mindset_insight,
    time_pattern_insight,
    activity_mood_correlation,
    ai_suggestions,
    best_period_label,
    best_period_start_date,
    best_period_end_date,
    best_period_summary,
    monthly_summary,
    created_at
  ''';

  String _requireUserId() {
    final uid = _client.auth.currentUser?.id;
    if (uid == null) throw Exception('Not authenticated');
    return uid;
  }

  Future<InsightSnapshot?> fetchLatestLast7Days() async {
    final uid = _requireUserId();

    final res = await _client
        .from('insights')
        .select(_selectColumns)
        .eq('user_id', uid)
        .eq('period', 'last_7_days')
        .order('end_date', ascending: false)
        .order('created_at', ascending: false)
        .limit(1)
        .maybeSingle();

    if (res == null) return null;
    return InsightSnapshot.fromJson(Map<String, dynamic>.from(res));
  }

  Future<InsightSnapshot?> fetchLatestMonthly() async {
    final uid = _requireUserId();

    final res = await _client
        .from('insights')
        .select(_selectColumns)
        .eq('user_id', uid)
        .eq('period', 'monthly')
        .order('end_date', ascending: false)
        .order('created_at', ascending: false)
        .limit(1)
        .maybeSingle();

    if (res == null) return null;
    return InsightSnapshot.fromJson(Map<String, dynamic>.from(res));
  }
}
