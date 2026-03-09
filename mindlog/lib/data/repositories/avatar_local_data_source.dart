// lib/data/repositories/avatar_local_data_source.dart
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

abstract class IAvatarLocalDataSource {
  /// Save picked avatar file into app local storage, return local file path.
  Future<String> saveAvatarFile(File sourceFile);

  /// Cache avatar bytes downloaded from a remote signed URL, return local path.
  Future<String> cacheAvatarFromBytes(List<int> bytes, {String? fileExtension});

  /// Read stored local avatar path. Returns null if not found / missing.
  Future<String?> getLocalAvatarPath();

  /// Remove local cached avatar file and clear saved path.
  Future<void> clearLocalAvatar();

  /// Check whether a local file exists.
  Future<bool> exists(String path);
}

class AvatarLocalDataSource implements IAvatarLocalDataSource {
  static const String _prefsKey = 'local_avatar_path';

  Future<Directory> _avatarDir() async {
    final base = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(base.path, 'avatar_cache'));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<String> _targetPath({String? ext}) async {
    final dir = await _avatarDir();
    final safeExt = (ext != null && ext.trim().isNotEmpty) ? ext : '.png';
    return p.join(dir.path, 'avatar$safeExt');
  }

  @override
  Future<String> saveAvatarFile(File sourceFile) async {
    final ext = p.extension(sourceFile.path).toLowerCase();
    final target = await _targetPath(ext: ext.isEmpty ? '.png' : ext);

    // delete old cached file if needed
    await clearLocalAvatar();

    final copied = await sourceFile.copy(target);

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefsKey, copied.path);

    return copied.path;
  }

  @override
  Future<String> cacheAvatarFromBytes(
    List<int> bytes, {
    String? fileExtension,
  }) async {
    final target = await _targetPath(
      ext: (fileExtension != null && fileExtension.isNotEmpty)
          ? fileExtension
          : '.png',
    );

    // delete old cached file if needed
    await clearLocalAvatar();

    final file = File(target);
    await file.writeAsBytes(bytes, flush: true);

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefsKey, file.path);

    return file.path;
  }

  @override
  Future<String?> getLocalAvatarPath() async {
    final prefs = await SharedPreferences.getInstance();
    final path = prefs.getString(_prefsKey);
    if (path == null || path.isEmpty) return null;

    final file = File(path);
    if (!await file.exists()) {
      await prefs.remove(_prefsKey);
      return null;
    }
    return path;
  }

  @override
  Future<void> clearLocalAvatar() async {
    final prefs = await SharedPreferences.getInstance();
    final oldPath = prefs.getString(_prefsKey);

    if (oldPath != null && oldPath.isNotEmpty) {
      final file = File(oldPath);
      if (await file.exists()) {
        try {
          await file.delete();
        } catch (_) {}
      }
    }

    await prefs.remove(_prefsKey);
  }

  @override
  Future<bool> exists(String path) async {
    if (path.trim().isEmpty) return false;
    return File(path).exists();
  }
}
