// lib/data/repositories/user_preferences_remote_data_source.dart
import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/supabase_service.dart';
import '../model/user_preferences.dart';

// =========================================================
// 1) Interface FIRST
// =========================================================
abstract class IUserPreferencesRemoteDataSource {
  Future<void> ensureMyPreferencesRow();
  Future<UserPreferences?> fetchMyPreferences();

  /// Upsert only provided fields (null means "do not change").
  ///
  /// NOTE:
  /// - This API does NOT support clearing fields to NULL.
  ///   If you need "clear", create dedicated methods/RPC.
  Future<UserPreferences> upsertMyPreferences({
    AiTone? aiTone,
    WritingStyle? writingStyle,
    HandleUnclear? handleUnclear,
    List<FocusArea>? emphasis, // DB column: emphasis(text[])
    InsightDepth? insightDepth,
  });
}

// =========================================================
// 2) Implementation BELOW
// =========================================================
class SupabaseUserPreferencesRemoteDataSource
    implements IUserPreferencesRemoteDataSource {
  final SupabaseClient _client;

  SupabaseUserPreferencesRemoteDataSource({SupabaseClient? client})
    : _client = client ?? SupabaseService.client;

  static const _table = 'user_preferences';
  static const _selectCols =
      'user_id,ai_tone,writing_style,handle_unclear,emphasis,insight_depth,updated_at';

  String _requireUserId() {
    final user = _client.auth.currentUser;
    if (user == null) throw Exception('Not authenticated');
    return user.id;
  }

  List<String>? _dedupList(List<String>? v) {
    if (v == null) return null;
    return v.toSet().toList();
  }

  @override
  Future<void> ensureMyPreferencesRow() async {
    final userId = _requireUserId();
    try {
      await _client.from(_table).upsert({
        'user_id': userId,
      }, onConflict: 'user_id');
    } on PostgrestException catch (e) {
      throw Exception('ensureMyPreferencesRow failed: ${e.message}');
    }
  }

  @override
  Future<UserPreferences?> fetchMyPreferences() async {
    final userId = _requireUserId();

    try {
      final res = await _client
          .from(_table)
          .select(_selectCols)
          .eq('user_id', userId)
          .maybeSingle();

      if (res == null) return null;
      return UserPreferences.fromJson(res as Map<String, dynamic>);
    } on PostgrestException catch (e) {
      throw Exception('fetchMyPreferences failed: ${e.message}');
    }
  }

  @override
  Future<UserPreferences> upsertMyPreferences({
    AiTone? aiTone,
    WritingStyle? writingStyle,
    HandleUnclear? handleUnclear,
    List<FocusArea>? emphasis,
    InsightDepth? insightDepth,
  }) async {
    final userId = _requireUserId();

    final payload = <String, dynamic>{
      'user_id': userId,
      if (aiTone != null) 'ai_tone': aiTone.db,
      if (writingStyle != null) 'writing_style': writingStyle.db,
      if (handleUnclear != null) 'handle_unclear': handleUnclear.db,
      if (emphasis != null)
        'emphasis': _dedupList(emphasis.map((e) => e.db).toList()),
      if (insightDepth != null) 'insight_depth': insightDepth.db,
    };

    try {
      final res = await _client
          .from(_table)
          .upsert(payload, onConflict: 'user_id')
          .select(_selectCols)
          .single();

      return UserPreferences.fromJson(res as Map<String, dynamic>);
    } on PostgrestException catch (e) {
      throw Exception('upsertMyPreferences failed: ${e.message}');
    }
  }
}
