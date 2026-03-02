// lib/data/repositories/user_profile_remote_data_source.dart
import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/supabase_service.dart';
import '../model/user_profile.dart';

// =========================================================
// 1) Interface FIRST
// =========================================================
abstract class IUserProfileRemoteDataSource {
  Future<UserProfile?> fetchMyProfile();
  Future<UserProfile> upsertMyProfile({String? nickname, String? avatarPath});

  /// ensure a row exists (safe no-op if already exists)
  Future<void> ensureMyProfileRow();

  /// Explicitly clear avatar_path to NULL
  Future<UserProfile> clearMyAvatarPath();

  /// Optional: clear nickname to NULL
  Future<UserProfile> clearMyNickname();
}

// =========================================================
// 2) Implementation BELOW
// =========================================================
class SupabaseUserProfileRemoteDataSource
    implements IUserProfileRemoteDataSource {
  final SupabaseClient _client;

  SupabaseUserProfileRemoteDataSource({SupabaseClient? client})
    : _client = client ?? SupabaseService.client;

  static const String _table = 'user_profile';
  static const String _selectCols = 'user_id,nickname,avatar_path,updated_at';

  String _requireUserId() {
    final user = _client.auth.currentUser;
    if (user == null) throw Exception('Not authenticated');
    return user.id;
  }

  // Optional light defense: trim and treat empty as null.
  String? _clean(String? v) {
    final x = v?.trim();
    return (x == null || x.isEmpty) ? null : x;
  }

  @override
  Future<void> ensureMyProfileRow() async {
    final userId = _requireUserId();
    try {
      await _client.from(_table).upsert({
        'user_id': userId,
      }, onConflict: 'user_id');
    } on PostgrestException catch (e) {
      throw Exception('ensureMyProfileRow failed: ${e.message}');
    }
  }

  @override
  Future<UserProfile?> fetchMyProfile() async {
    final userId = _requireUserId();

    try {
      final res = await _client
          .from(_table)
          .select(_selectCols)
          .eq('user_id', userId)
          .maybeSingle();

      if (res == null) return null;
      return UserProfile.fromJson(res as Map<String, dynamic>);
    } on PostgrestException catch (e) {
      throw Exception('fetchMyProfile failed: ${e.message}');
    }
  }

  @override
  Future<UserProfile> upsertMyProfile({
    String? nickname,
    String? avatarPath,
  }) async {
    final userId = _requireUserId();

    final nick = _clean(nickname);
    final avatar = _clean(avatarPath);

    try {
      final payload = <String, dynamic>{
        'user_id': userId,
        if (nick != null) 'nickname': nick,
        if (avatar != null) 'avatar_path': avatar,
      };

      final res = await _client
          .from(_table)
          .upsert(payload, onConflict: 'user_id')
          .select(_selectCols)
          .single();

      return UserProfile.fromJson(res as Map<String, dynamic>);
    } on PostgrestException catch (e) {
      throw Exception('upsertMyProfile failed: ${e.message}');
    }
  }

  @override
  Future<UserProfile> clearMyAvatarPath() async {
    final userId = _requireUserId();

    try {
      final res = await _client
          .from(_table)
          .upsert({
            'user_id': userId,
            'avatar_path': null, // explicit NULL
          }, onConflict: 'user_id')
          .select(_selectCols)
          .single();

      return UserProfile.fromJson(res as Map<String, dynamic>);
    } on PostgrestException catch (e) {
      throw Exception('clearMyAvatarPath failed: ${e.message}');
    }
  }

  @override
  Future<UserProfile> clearMyNickname() async {
    final userId = _requireUserId();

    try {
      final res = await _client
          .from(_table)
          .upsert({
            'user_id': userId,
            'nickname': null, // explicit NULL
          }, onConflict: 'user_id')
          .select(_selectCols)
          .single();

      return UserProfile.fromJson(res as Map<String, dynamic>);
    } on PostgrestException catch (e) {
      throw Exception('clearMyNickname failed: ${e.message}');
    }
  }
}
