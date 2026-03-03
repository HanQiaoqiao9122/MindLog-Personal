// lib/data/repositories/user_preferences_repository.dart
import 'package:flutter/foundation.dart';

import '../model/user_preferences.dart';
import 'user_preferences_remote_data_source.dart';

// =========================================================
// 1) Interface FIRST
// =========================================================
abstract class IUserPreferencesRepository {
  ValueNotifier<UserPreferences?> get preferencesNotifier;

  /// Ensure a row exists for current user (idempotent)
  Future<void> ensure();

  /// Load current user's preferences and update notifier
  Future<UserPreferences?> load();

  /// Update preferences (null means "do not change")
  Future<UserPreferences> update({
    AiTone? aiTone,
    WritingStyle? writingStyle,
    HandleUnclear? handleUnclear,
    List<FocusArea>? focusAreas, // UI term -> model emphasis -> DB emphasis
    InsightDepth? insightDepth,
  });

  /// Reset preferences back to product defaults
  Future<UserPreferences> resetToDefault();
}

// =========================================================
// 2) Implementation BELOW
// =========================================================
class UserPreferencesRepository implements IUserPreferencesRepository {
  final IUserPreferencesRemoteDataSource _remote;
  final ValueNotifier<UserPreferences?> _notifier = ValueNotifier(null);

  UserPreferencesRepository({IUserPreferencesRemoteDataSource? remote})
    : _remote = remote ?? SupabaseUserPreferencesRemoteDataSource();

  @override
  ValueNotifier<UserPreferences?> get preferencesNotifier => _notifier;

  @override
  Future<void> ensure() async {
    await _remote.ensureMyPreferencesRow();
  }

  @override
  Future<UserPreferences?> load() async {
    await ensure();
    final p = await _remote.fetchMyPreferences();
    final safe = p?.sanitize();
    _notifier.value = safe;
    return safe;
  }

  Future<UserPreferences> _requireCurrent() async {
    await ensure();

    final cached = _notifier.value;
    if (cached != null && cached.userId.isNotEmpty) return cached.sanitize();

    final fetched = await _remote.fetchMyPreferences();
    final safe = fetched?.sanitize();
    if (safe == null || safe.userId.isEmpty) {
      throw Exception('Failed to load user preferences');
    }

    _notifier.value = safe;
    return safe;
  }

  @override
  Future<UserPreferences> update({
    AiTone? aiTone,
    WritingStyle? writingStyle,
    HandleUnclear? handleUnclear,
    List<FocusArea>? focusAreas,
    InsightDepth? insightDepth,
  }) async {
    final current = await _requireCurrent();

    // Patch current with provided args; null => keep existing
    final patched = current
        .copyWith(
          aiTone: aiTone,
          writingStyle: writingStyle,
          handleUnclear: handleUnclear,
          emphasis: focusAreas, // UI term -> model field
          insightDepth: insightDepth,
        )
        .sanitize();

    // Persist values (Remote will convert enums -> DB strings)
    final saved = await _remote.upsertMyPreferences(
      aiTone: patched.aiTone,
      writingStyle: patched.writingStyle,
      handleUnclear: patched.handleUnclear,
      emphasis: patched.emphasis,
      insightDepth: patched.insightDepth,
    );

    final safe = saved.sanitize();
    _notifier.value = safe;
    return safe;
  }

  @override
  Future<UserPreferences> resetToDefault() async {
    final current = await _requireCurrent();
    final defaults = UserPreferences.defaultsFor(current.userId).sanitize();

    final saved = await _remote.upsertMyPreferences(
      aiTone: defaults.aiTone,
      writingStyle: defaults.writingStyle,
      handleUnclear: defaults.handleUnclear,
      emphasis: defaults.emphasis,
      insightDepth: defaults.insightDepth,
    );

    final safe = saved.sanitize();
    _notifier.value = safe;
    return safe;
  }
}
