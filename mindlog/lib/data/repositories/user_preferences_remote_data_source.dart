import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/supabase_service.dart';
import '../model/user_preferences.dart';

abstract class IUserPreferencesRemoteDataSource {
  Future<UserPreferences?> fetchMyPreferences();
  Future<UserPreferences> upsertMyPreferences({
    String? aiTone,
    String? writingStyle,
    String? handleUnclear,
    List<String>? emphasis,
    String? insightDepth,
  });

  Future<void> ensureMyPreferencesRow();
}

class SupabaseUserPreferencesRemoteDataSource
    implements IUserPreferencesRemoteDataSource {
  final SupabaseClient _client = SupabaseService.client;

  @override
  Future<void> ensureMyPreferencesRow() async {
    final user = _client.auth.currentUser;
    if (user == null) throw Exception('Not authenticated');

    await _client.from('user_preferences').upsert({'user_id': user.id});
  }

  @override
  Future<UserPreferences?> fetchMyPreferences() async {
    final user = _client.auth.currentUser;
    if (user == null) throw Exception('Not authenticated');

    try {
      final res = await _client
          .from('user_preferences')
          .select(
            'user_id,ai_tone,writing_style,handle_unclear,emphasis,insight_depth,updated_at',
          )
          .eq('user_id', user.id)
          .maybeSingle();

      if (res == null) return null;
      return UserPreferences.fromJson(res as Map<String, dynamic>);
    } on PostgrestException catch (e) {
      throw Exception('fetchMyPreferences failed: ${e.message}');
    }
  }

  @override
  Future<UserPreferences> upsertMyPreferences({
    String? aiTone,
    String? writingStyle,
    String? handleUnclear,
    List<String>? emphasis,
    String? insightDepth,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) throw Exception('Not authenticated');

    try {
      final payload = <String, dynamic>{
        'user_id': user.id,
        if (aiTone != null) 'ai_tone': aiTone,
        if (writingStyle != null) 'writing_style': writingStyle,
        if (handleUnclear != null) 'handle_unclear': handleUnclear,
        if (emphasis != null) 'emphasis': emphasis,
        if (insightDepth != null) 'insight_depth': insightDepth,
      };

      final res = await _client
          .from('user_preferences')
          .upsert(payload)
          .select(
            'user_id,ai_tone,writing_style,handle_unclear,emphasis,insight_depth,updated_at',
          )
          .single();

      return UserPreferences.fromJson(res as Map<String, dynamic>);
    } on PostgrestException catch (e) {
      throw Exception('upsertMyPreferences failed: ${e.message}');
    }
  }
}
