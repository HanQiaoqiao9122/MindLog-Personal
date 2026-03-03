// lib/data/repositories/diary_image_remote_data_source.dart
import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/supabase_service.dart';
import 'diary_repository.dart';

abstract class IDiaryImageUploader {
     Future<String> uploadDiaryImage({
    required DateTime entryDate,
    required String localFilePath,
  });

}


class SupabaseDiaryImageRemoteDataSource implements IDiaryImageUploader {
  final SupabaseClient _client = SupabaseService.client;

  /// Your Supabase Storage bucket name
  final String bucket;

  SupabaseDiaryImageRemoteDataSource({this.bucket = 'diary-images'});

  String _dateOnly(DateTime d) {
    final yyyy = d.year.toString().padLeft(4, '0');
    final mm = d.month.toString().padLeft(2, '0');
    final dd = d.day.toString().padLeft(2, '0');
    return '$yyyy-$mm-$dd';
  }

  String _extFromPath(String path) {
    final dot = path.lastIndexOf('.');
    if (dot == -1 || dot == path.length - 1) return 'jpg';
    final ext = path.substring(dot + 1).toLowerCase();
    // simple whitelist
    if (ext == 'jpg' || ext == 'jpeg' || ext == 'png' || ext == 'webp') {
      return ext;
    }
    return 'jpg';
  }

  String _buildObjectPath({
    required String userId,
    required DateTime entryDate,
    required String localFilePath,
  }) {
    final day = _dateOnly(entryDate);
    final ts = DateTime.now().millisecondsSinceEpoch;
    final ext = _extFromPath(localFilePath);
    return '$userId/$day/$ts.$ext';
  }

  @override
  Future<String> uploadDiaryImage({
    required DateTime entryDate,
    required String localFilePath,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw StateError('Not signed in. Cannot upload diary image.');
    }

    final objectPath = _buildObjectPath(
      userId: user.id,
      entryDate: entryDate,
      localFilePath: localFilePath,
    );

    try {
      final file = File(localFilePath);

      // upsert=true to avoid failures in rare path collision
      await _client.storage
          .from(bucket)
          .upload(
            objectPath,
            file,
            fileOptions: const FileOptions(upsert: true),
          );

      // Return storage path used in DB column `storage_path`
      return objectPath;
    } on StorageException catch (e) {
      throw Exception('Upload diary image failed: ${e.message}');
    } catch (e) {
      throw Exception('Upload diary image failed: $e');
    }
  }
}
