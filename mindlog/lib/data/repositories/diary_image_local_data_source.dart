// lib/data/repositories/diary_image_local_data_source.dart

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../model/diary_image.dart';

abstract class IDiaryImageLocalDataSource {
  Future<void> upsertImage(DiaryImage image);

  Future<List<DiaryImage>> getImagesByDiaryId(String diaryId);

  Future<DiaryImage?> getImageByRemotePath({
    required String diaryId,
    required String remotePath,
  });

  Future<void> deleteImageById(String id);

  Future<void> deleteImagesByDiaryId(String diaryId);

  Future<void> clearAll();
}

class SqfliteDiaryImageLocalDataSource implements IDiaryImageLocalDataSource {
  static const _dbName = 'diary_image_cache.db';
  static const _table = 'local_diary_images';

  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;

    final dbDir = await getDatabasesPath();
    final dbPath = p.join(dbDir, _dbName);

    _db = await openDatabase(
      dbPath,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE $_table (
            id TEXT PRIMARY KEY,
            user_id TEXT,
            diary_id TEXT NOT NULL,
            remote_path TEXT NOT NULL,
            local_path TEXT,
            camera_path TEXT,
            created_at TEXT NOT NULL,
            UNIQUE(diary_id, remote_path)
          )
        ''');

        await db.execute('''
          CREATE INDEX IF NOT EXISTS idx_${_table}_diary_id
          ON $_table(diary_id)
        ''');

        await db.execute('''
          CREATE INDEX IF NOT EXISTS idx_${_table}_remote_path
          ON $_table(remote_path)
        ''');
      },
    );

    return _db!;
  }

  Map<String, Object?> _toRow(DiaryImage image) {
    return {
      'id': image.id,
      'user_id': image.userId,
      'diary_id': image.diaryId,
      'remote_path': image.remotePath,
      'local_path': image.localPath,
      'camera_path': image.cameraPath,
      'created_at': image.createdAt.toIso8601String(),
    };
  }

  DiaryImage _fromRow(Map<String, Object?> row) {
    return DiaryImage.fromJson({
      'id': row['id'],
      'user_id': row['user_id'],
      'diary_id': row['diary_id'],
      'remote_path': row['remote_path'],
      'local_path': row['local_path'],
      'camera_path': row['camera_path'],
      'created_at': row['created_at'],
    });
  }

  @override
  Future<void> upsertImage(DiaryImage image) async {
    final db = await database;

    await db.insert(
      _table,
      _toRow(image),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<List<DiaryImage>> getImagesByDiaryId(String diaryId) async {
    final db = await database;

    final rows = await db.query(
      _table,
      where: 'diary_id = ?',
      whereArgs: [diaryId],
      orderBy: 'created_at ASC',
    );

    return rows.map(_fromRow).toList();
  }

  @override
  Future<DiaryImage?> getImageByRemotePath({
    required String diaryId,
    required String remotePath,
  }) async {
    final db = await database;

    final rows = await db.query(
      _table,
      where: 'diary_id = ? AND remote_path = ?',
      whereArgs: [diaryId, remotePath],
      limit: 1,
    );

    if (rows.isEmpty) return null;
    return _fromRow(rows.first);
  }

  @override
  Future<void> deleteImageById(String id) async {
    final db = await database;
    await db.delete(_table, where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<void> deleteImagesByDiaryId(String diaryId) async {
    final db = await database;
    await db.delete(_table, where: 'diary_id = ?', whereArgs: [diaryId]);
  }

  @override
  Future<void> clearAll() async {
    final db = await database;
    await db.delete(_table);
  }
}
