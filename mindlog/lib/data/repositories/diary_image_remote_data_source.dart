// lib/data/repositories/diary_image_remote_data_source.dart

import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'diary_repository.dart';
import '../services/supabase_service.dart';



/// Optional extra abstraction:
/// - copy picked image into app sandbox
/// - upload local cached image to Supabase Storage
/// - download remote image into app sandbox
abstract class IDiaryImageFileManager {
  Future<String> copyImageToAppLocalDir({
    required DateTime entryDate,
    required String sourceFilePath,
  });
}

class SupabaseDiaryImageRemoteDataSource
    implements
        IDiaryImageUploader,
        IDiaryImageDownloader,
        IDiaryImageFileManager {
  final SupabaseClient _client = SupabaseService.client;

  /// Supabase Storage bucket name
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
    if (ext == 'jpg' || ext == 'jpeg' || ext == 'png' || ext == 'webp') {
      return ext;
    }
    return 'jpg';
  }

  Future<Directory> _ensureDir(List<String> parts) async {
    final appDir = await getApplicationDocumentsDirectory();
    final dir = Directory(p.joinAll([appDir.path, ...parts]));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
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
  Future<String> copyImageToAppLocalDir({
    required DateTime entryDate,
    required String sourceFilePath,
  }) async {
    final sourceFile = File(sourceFilePath);

    if (!await sourceFile.exists()) {
      throw Exception('Source image does not exist: $sourceFilePath');
    }

    final day = _dateOnly(entryDate);
    final ext = _extFromPath(sourceFilePath);
    final ts = DateTime.now().millisecondsSinceEpoch;

    final dir = await _ensureDir(['diary_images', day]);
    final targetPath = p.join(dir.path, '$ts.$ext');

    final copied = await sourceFile.copy(targetPath);
    return copied.path;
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

    final file = File(localFilePath);
    if (!await file.exists()) {
      throw Exception('Local image file does not exist: $localFilePath');
    }

    final objectPath = _buildObjectPath(
      userId: user.id,
      entryDate: entryDate,
      localFilePath: localFilePath,
    );

    try {
      await _client.storage
          .from(bucket)
          .upload(
            objectPath,
            file,
            fileOptions: const FileOptions(upsert: true),
          );

      return objectPath;
    } on StorageException catch (e) {
      throw Exception('Upload diary image failed: ${e.message}');
    } catch (e) {
      throw Exception('Upload diary image failed: $e');
    }
  }

  @override
  Future<String> downloadDiaryImageToLocal({
    required String remotePath,
    required String diaryId,
  }) async {
    if (remotePath.trim().isEmpty) {
      throw Exception('remotePath is empty');
    }

    try {
      final Uint8List bytes = await _client.storage
          .from(bucket)
          .download(remotePath);

      final fileName = p.basename(remotePath);
      final dir = await _ensureDir(['diary_images', diaryId]);

      final localPath = p.join(dir.path, fileName);
      final file = File(localPath);
      await file.writeAsBytes(bytes, flush: true);

      return file.path;
    } on StorageException catch (e) {
      throw Exception('Download diary image failed: ${e.message}');
    } catch (e) {
      throw Exception('Download diary image failed: $e');
    }
  }
}
