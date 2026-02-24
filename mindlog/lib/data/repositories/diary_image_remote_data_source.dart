import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../model/diary_image.dart';
import '../services/supabase_service.dart';

abstract class IDiaryImageRemoteDataSource {
  Future<List<DiaryImage>> fetchImages(String diaryId);

  /// Upload image files to Storage bucket `diary-images`,
  /// then insert rows into `diary_images`
  Future<List<DiaryImage>> uploadImages({
    required String diaryId,
    required List<File> files,
  });

  Future<void> deleteImage(DiaryImage image);
}

class SupabaseDiaryImageRemoteDataSource
    implements IDiaryImageRemoteDataSource {
  final SupabaseClient _client = SupabaseService.client;
  static const String bucket = 'diary-images';

  @override
  Future<List<DiaryImage>> fetchImages(String diaryId) async {
    try {
      final res = await _client
          .from('diary_images')
          .select('id,user_id,diary_id,storage_path,created_at')
          .eq('diary_id', diaryId)
          .order('created_at', ascending: true);

      return (res as List)
          .map((e) => DiaryImage.fromJson(e as Map<String, dynamic>))
          .toList();
    } on PostgrestException catch (e) {
      throw Exception('fetchImages failed: ${e.message}');
    }
  }

  @override
  Future<List<DiaryImage>> uploadImages({
    required String diaryId,
    required List<File> files,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) throw Exception('Not authenticated');

    if (files.isEmpty) return [];

    final storage = _client.storage.from(bucket);
    final List<DiaryImage> inserted = [];

    for (final file in files) {
      final ext = p.extension(file.path);
      final filename = '${DateTime.now().microsecondsSinceEpoch}$ext';
      final storagePath = '${user.id}/$diaryId/$filename';

      try {
        // upload
        await storage.upload(
          storagePath,
          file,
          fileOptions: const FileOptions(upsert: true),
        );

        // insert row
        final row = await _client
            .from('diary_images')
            .insert({
              'diary_id': diaryId,
              'storage_path': storagePath,
              // user_id is forced by trigger in your SQL
            })
            .select('id,user_id,diary_id,storage_path,created_at')
            .single();

        inserted.add(DiaryImage.fromJson(row as Map<String, dynamic>));
      } on StorageException catch (e) {
        throw Exception('uploadImages storage failed: ${e.message}');
      } on PostgrestException catch (e) {
        throw Exception('uploadImages insert row failed: ${e.message}');
      }
    }

    return inserted;
  }

  @override
  Future<void> deleteImage(DiaryImage image) async {
    final storage = _client.storage.from(bucket);

    try {
      // delete DB row first
      await _client.from('diary_images').delete().eq('id', image.id);

      // then delete storage object
      await storage.remove([image.storagePath]);
    } on PostgrestException catch (e) {
      throw Exception('deleteImage db failed: ${e.message}');
    } on StorageException catch (e) {
      throw Exception('deleteImage storage failed: ${e.message}');
    }
  }
}
