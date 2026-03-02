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
  ///   If you need "clear", create a dedicated RPC or dedicated methods.
  Future<UserPreferences> upsertMyPreferences({
    String? aiTone,
    String? writingStyle,
    String? handleUnclear,
    List<String>? emphasis, // focus areas in UI (DB column: emphasis)
    String? insightDepth,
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

  /// Optional light defense:
  /// - de-dup list
  /// - keep order not guaranteed
  ///
  /// Business validation belongs to:
  /// - model sanitize/validate
  /// - DB CHECK constraints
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

      // fromJson already sanitize() to avoid dirty DB values crashing UI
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
    final userId = _requireUserId();

    // Build patch payload: null => do not change
    final payload = <String, dynamic>{
      'user_id': userId,
      if (aiTone != null) 'ai_tone': aiTone,
      if (writingStyle != null) 'writing_style': writingStyle,
      if (handleUnclear != null) 'handle_unclear': handleUnclear,
      if (emphasis != null) 'emphasis': _dedupList(emphasis),
      if (insightDepth != null) 'insight_depth': insightDepth,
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
