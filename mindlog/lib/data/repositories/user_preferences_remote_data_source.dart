// lib/data/repositories/user_preferences_remote_data_source.dart
import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/supabase_service.dart';
import '../model/user_preferences.dart';

abstract class IUserPreferencesRemoteDataSource {
  Future<void> ensureMyPreferencesRow();

  Future<UserPreferences?> fetchMyPreferences();

  /// Upsert only provided fields (null means "do not change").
  Future<UserPreferences> upsertMyPreferences({
    String? aiTone,
    String? writingStyle,
    String? handleUnclear,
    List<String>? emphasis, // focus areas in UI
    String? insightDepth,
  });
}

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

  /// Keep DB clean: validate + sanitize inputs before writing.
  void _validateInput({
    String? aiTone,
    String? writingStyle,
    String? handleUnclear,
    List<String>? emphasis,
    String? insightDepth,
  }) {
    if (aiTone != null && !UserPreferencesOptions.tones.contains(aiTone)) {
      throw ArgumentError('Invalid aiTone: $aiTone');
    }
    if (writingStyle != null &&
        !UserPreferencesOptions.writingStyles.contains(writingStyle)) {
      throw ArgumentError('Invalid writingStyle: $writingStyle');
    }
    if (handleUnclear != null &&
        !UserPreferencesOptions.handleUnclearModes.contains(handleUnclear)) {
      throw ArgumentError('Invalid handleUnclear: $handleUnclear');
    }
    if (insightDepth != null &&
        !UserPreferencesOptions.insightDepths.contains(insightDepth)) {
      throw ArgumentError('Invalid insightDepth: $insightDepth');
    }
    if (emphasis != null) {
      final invalid = emphasis
          .where((x) => !UserPreferencesOptions.emphasis.contains(x))
          .toList();
      if (invalid.isNotEmpty) {
        throw ArgumentError('Invalid emphasis/focusAreas: $invalid');
      }
    }
  }

  List<String>? _sanitizeEmphasis(List<String>? list) {
    if (list == null) return null;
    // de-dup + keep allowed only
    final set = <String>{};
    for (final item in list) {
      if (UserPreferencesOptions.emphasis.contains(item)) {
        set.add(item);
      }
    }
    return set.toList();
  }

  @override
  Future<void> ensureMyPreferencesRow() async {
    final userId = _requireUserId();

    // Requires a unique constraint/PK on user_id for true upsert correctness.
    // We make it explicit with onConflict.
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
    String? aiTone,
    String? writingStyle,
    String? handleUnclear,
    List<String>? emphasis,
    String? insightDepth,
  }) async {
    final userId = _requireUserId();

    _validateInput(
      aiTone: aiTone,
      writingStyle: writingStyle,
      handleUnclear: handleUnclear,
      emphasis: emphasis,
      insightDepth: insightDepth,
    );

    final cleanedEmphasis = _sanitizeEmphasis(emphasis);

    // NOTE:
    // - null means "do not change" (so we don't send that key)
    // - if you want "clear field", you need a separate API or sentinel.
    final payload = <String, dynamic>{
      'user_id': userId,
      if (aiTone != null) 'ai_tone': aiTone,
      if (writingStyle != null) 'writing_style': writingStyle,
      if (handleUnclear != null) 'handle_unclear': handleUnclear,
      if (cleanedEmphasis != null) 'emphasis': cleanedEmphasis,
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
