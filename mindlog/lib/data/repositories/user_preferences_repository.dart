import 'package:flutter/foundation.dart';

import '../model/user_preferences.dart';
import 'user_preferences_remote_data_source.dart';

abstract class IUserPreferencesRepository {
  ValueNotifier<UserPreferences?> get preferencesNotifier;

  /// Ensure a row exists for current user (idempotent)
  Future<void> ensure();

  /// Load current user's preferences and update notifier
  Future<UserPreferences?> load();

  /// Update preferences (null means "do not change")
  Future<UserPreferences> update({
    String? aiTone,
    String? writingStyle,
    String? handleUnclear,
    List<String>? focusAreas,
    String? insightDepth,
  });

  /// Reset preferences back to product defaults
  Future<UserPreferences> resetToDefault();
}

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
    _notifier.value = p;
    return p;
  }

  void _validate({
    String? aiTone,
    String? writingStyle,
    String? handleUnclear,
    List<String>? focusAreas,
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
    if (focusAreas != null) {
      final invalid = focusAreas
          .where((x) => !UserPreferencesOptions.emphasis.contains(x))
          .toList();
      if (invalid.isNotEmpty) {
        throw ArgumentError('Invalid focusAreas: $invalid');
      }
    }
  }

  List<String>? _sanitizeFocusAreas(List<String>? focusAreas) {
    if (focusAreas == null) return null;
    final set = <String>{};
    for (final x in focusAreas) {
      if (UserPreferencesOptions.emphasis.contains(x)) set.add(x);
    }
    return set.toList();
  }

  @override
  Future<UserPreferences> update({
    String? aiTone,
    String? writingStyle,
    String? handleUnclear,
    List<String>? focusAreas,
    String? insightDepth,
  }) async {
    _validate(
      aiTone: aiTone,
      writingStyle: writingStyle,
      handleUnclear: handleUnclear,
      focusAreas: focusAreas,
      insightDepth: insightDepth,
    );

    final cleanedFocusAreas = _sanitizeFocusAreas(focusAreas);

    // NOTE: DB column is still `emphasis` (backward-compatible)
    final p = await _remote.upsertMyPreferences(
      aiTone: aiTone,
      writingStyle: writingStyle,
      handleUnclear: handleUnclear,
      emphasis: cleanedFocusAreas,
      insightDepth: insightDepth,
    );

    // ensure notifier never holds dirty values
    final safe = p.sanitize();
    _notifier.value = safe;
    return safe;
  }

  @override
  Future<UserPreferences> resetToDefault() async {
    // Ensure row exists first, then reset to defaults.
    await ensure();

    // Use model defaults to avoid duplicated hard-coded strings
    final current = _notifier.value;
    final userId = current?.userId;

    // If notifier is empty (e.g., first time), load once to get userId
    final resolvedUserId =
        userId ?? (await _remote.fetchMyPreferences())?.userId;
    if (resolvedUserId == null || resolvedUserId.isEmpty) {
      // As a fallback, just call update with default literals.
      final p = await update(
        aiTone: 'neutral',
        writingStyle: 'first_person',
        handleUnclear: 'Use only what I say',
        focusAreas: const ['events', 'emotions', 'Task'],
        insightDepth: 'summary_only',
      );
      return p;
    }

    final defaults = UserPreferences.defaultsFor(resolvedUserId);

    final p = await _remote.upsertMyPreferences(
      aiTone: defaults.aiTone,
      writingStyle: defaults.writingStyle,
      handleUnclear: defaults.handleUnclear,
      emphasis: defaults.emphasis,
      insightDepth: defaults.insightDepth,
    );

    final safe = p.sanitize();
    _notifier.value = safe;
    return safe;
  }
}
