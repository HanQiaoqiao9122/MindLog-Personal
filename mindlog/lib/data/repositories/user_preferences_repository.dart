import 'package:flutter/foundation.dart';
import '../model/user_preferences.dart';
import 'user_preferences_remote_data_source.dart';

abstract class IUserPreferencesRepository {
  ValueNotifier<UserPreferences?> get preferencesNotifier;

  Future<UserPreferences?> load();
  Future<UserPreferences> update({
    String? aiTone,
    String? writingStyle,
    String? handleUnclear,
    List<String>? emphasis,
    String? insightDepth,
  });

  Future<void> ensure();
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

  @override
  Future<UserPreferences> update({
    String? aiTone,
    String? writingStyle,
    String? handleUnclear,
    List<String>? emphasis,
    String? insightDepth,
  }) async {
    final p = await _remote.upsertMyPreferences(
      aiTone: aiTone,
      writingStyle: writingStyle,
      handleUnclear: handleUnclear,
      emphasis: emphasis,
      insightDepth: insightDepth,
    );
    _notifier.value = p;
    return p;
  }
}
