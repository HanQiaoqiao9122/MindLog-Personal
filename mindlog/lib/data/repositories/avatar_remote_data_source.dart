// lib/data/repositories/avatar_remote_data_source.dart
import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/supabase_service.dart';

abstract class IAvatarRemoteDataSource {
  /// Upload avatar file to bucket `avatars`, return storagePath
  Future<String> uploadAvatar(File file);

  /// Create a signed URL (for private buckets) to display avatar
  Future<String> createAvatarSignedUrl(
    String storagePath, {
    int expiresInSeconds,
  });

  /// Remove an old avatar object (optional)
  Future<void> deleteAvatar(String storagePath);

  /// Download avatar bytes via signed url for local caching
  Future<List<int>> downloadAvatarBytesFromSignedUrl(String signedUrl);
}

class SupabaseAvatarRemoteDataSource implements IAvatarRemoteDataSource {
  final SupabaseClient _client = SupabaseService.client;
  static const String bucket = 'avatars';

  @override
  Future<String> uploadAvatar(File file) async {
    final user = _client.auth.currentUser;
    if (user == null) throw Exception('Not authenticated');

    final ext = p.extension(file.path).toLowerCase();
    final filename = 'avatar_${DateTime.now().microsecondsSinceEpoch}$ext';

    final storagePath = '${user.id}/$filename';

    try {
      await _client.storage
          .from(bucket)
          .upload(
            storagePath,
            file,
            fileOptions: const FileOptions(upsert: true),
          );
      return storagePath;
    } on StorageException catch (e) {
      throw Exception('uploadAvatar failed: ${e.message}');
    }
  }

  @override
  Future<String> createAvatarSignedUrl(
    String storagePath, {
    int expiresInSeconds = 3600,
  }) async {
    try {
      final url = await _client.storage
          .from(bucket)
          .createSignedUrl(storagePath, expiresInSeconds);
      return url;
    } on StorageException catch (e) {
      throw Exception('createAvatarSignedUrl failed: ${e.message}');
    }
  }

  @override
  Future<void> deleteAvatar(String storagePath) async {
    try {
      await _client.storage.from(bucket).remove([storagePath]);
    } on StorageException catch (e) {
      throw Exception('deleteAvatar failed: ${e.message}');
    }
  }

  @override
  Future<List<int>> downloadAvatarBytesFromSignedUrl(String signedUrl) async {
    final client = HttpClient();
    try {
      final req = await client.getUrl(Uri.parse(signedUrl));
      final res = await req.close();

      if (res.statusCode < 200 || res.statusCode >= 300) {
        throw Exception(
          'downloadAvatarBytesFromSignedUrl failed: HTTP ${res.statusCode}',
        );
      }

      final bytes = <int>[];
      await for (final chunk in res) {
        bytes.addAll(chunk);
      }
      return bytes;
    } finally {
      client.close(force: true);
    }
  }
}
