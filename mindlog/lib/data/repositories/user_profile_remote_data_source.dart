import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/supabase_service.dart';
import '../model/user_profile.dart';

abstract class IUserProfileRemoteDataSource {
  Future<UserProfile?> fetchMyProfile();
  Future<UserProfile> upsertMyProfile({String? nickname, String? avatarPath});

  /// ensure a row exists (safe no-op if already exists)
  Future<void> ensureMyProfileRow();
}

class SupabaseUserProfileRemoteDataSource
    implements IUserProfileRemoteDataSource {
  final SupabaseClient _client = SupabaseService.client;

  @override
  Future<void> ensureMyProfileRow() async {
    final user = _client.auth.currentUser;
    if (user == null) throw Exception('Not authenticated');

    await _client.from('user_profile').upsert({'user_id': user.id});
  }

  @override
  Future<UserProfile?> fetchMyProfile() async {
    final user = _client.auth.currentUser;
    if (user == null) throw Exception('Not authenticated');

    try {
      final res = await _client
          .from('user_profile')
          .select('user_id,nickname,avatar_path,updated_at')
          .eq('user_id', user.id)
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
    final user = _client.auth.currentUser;
    if (user == null) throw Exception('Not authenticated');

    try {
      final payload = <String, dynamic>{
        'user_id': user.id,
        if (nickname != null) 'nickname': nickname,
        if (avatarPath != null) 'avatar_path': avatarPath,
      };

      final res = await _client
          .from('user_profile')
          .upsert(payload)
          .select('user_id,nickname,avatar_path,updated_at')
          .single();

      return UserProfile.fromJson(res as Map<String, dynamic>);
    } on PostgrestException catch (e) {
      throw Exception('upsertMyProfile failed: ${e.message}');
    }
  }
}
