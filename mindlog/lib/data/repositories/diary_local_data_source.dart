// lib/data/repositories/diary_local_data_source.dart
import 'dart:convert';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'auth_repository.dart';

import '../model/diary_entry.dart';
import '../model/diary_schema.dart';

class PendingDiaryImageRow {
  final String id;
  final String entryDate; // YYYY-MM-DD
  final String? cameraPath; // NEW
  final String localPath;
  final String? remotePath; // NEW
  final DateTime createdAt;

  PendingDiaryImageRow({
    required this.id,
    required this.entryDate,
    required this.localPath,
    required this.createdAt,
    this.cameraPath,
    this.remotePath,
  });
}

abstract class IDiaryLocalDataSource {
  Future<List<DiaryEntry>> getEntries();
  Future<List<DiaryEntry>> getPendingEntries();

  /// Delete all pending images for a day (used for "images update = replace" behavior)
  Future<void> deletePendingImagesByDate(DateTime entryDate);

  /// Save/upsert one day only (single-row-per-day locally).
  Future<void> saveEntry(DiaryEntry entry, {bool? isPending});

  /// Bulk save (cache refresh)
  Future<void> saveEntries(List<DiaryEntry> entries, {bool? isPending});

  Future<void> deleteEntryById(String id);

  /// Single-row-per-day helper
  Future<void> deleteEntryByDate(DateTime entryDate);

  /// Danger: clears everything including pending
  Future<void> clearEntries();

  /// Safer: clear only non-pending cache rows, keep pending drafts
  Future<void> clearNonPendingEntries();

  // ----------------------------
  // Offline pending images queue
  // ----------------------------

  /// v8: support three paths (camera/local/remote)
  Future<void> enqueuePendingImage({
    required DateTime entryDate,
    String? cameraPath,
    required String localPath,
    String? remotePath,
  });

  Future<List<PendingDiaryImageRow>> getPendingImages();

  Future<List<PendingDiaryImageRow>> getPendingImagesByDate(DateTime entryDate);

  Future<void> deletePendingImageById(String id);

  /// Mark uploaded by filling remote_path
  Future<void> markPendingImageUploaded({
    required String id,
    required String remotePath,
  });
}

class SqliteDiaryDataSource implements IDiaryLocalDataSource {
  final AuthRepository authRepository;

  SqliteDiaryDataSource(this.authRepository);

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('diary.db');
    return _database!;
  }

  // IMPORTANT: bump version when schema changes
  // v8: pending_diary_images adds camera_path + remote_path
  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return openDatabase(
      path,
      version: 8,
      onCreate: _createDB,
      onUpgrade: _upgradeDB,
    );
  }

  Future<void> _createDB(Database db, int version) async {
    await db.execute(DiarySchema.sqliteCreateTable);
    await _ensureUniquePerDay(db);

    await db.execute(DiarySchema.sqliteCreatePendingImagesTable);
    await _ensurePendingImagesIndex(db);
  }

  Future<void> _upgradeDB(Database db, int oldVersion, int newVersion) async {
    Future<void> addCol(String sql) async {
      try {
        await db.execute(sql);
      } catch (_) {}
    }

    // v4+ diary columns safety
    if (oldVersion < 4) {
      await addCol(
        'ALTER TABLE ${DiarySchema.table} ADD COLUMN entry_date TEXT',
      );
      await addCol(
        "ALTER TABLE ${DiarySchema.table} ADD COLUMN origin TEXT NOT NULL DEFAULT 'offline'",
      );
      await addCol(
        "ALTER TABLE ${DiarySchema.table} ADD COLUMN status TEXT NOT NULL DEFAULT 'raw_draft'",
      );
      await addCol(
        "ALTER TABLE ${DiarySchema.table} ADD COLUMN emoji TEXT NOT NULL DEFAULT '🙂'",
      );
      await addCol(
        'ALTER TABLE ${DiarySchema.table} ADD COLUMN generated_body TEXT',
      );
      await addCol(
        'ALTER TABLE ${DiarySchema.table} ADD COLUMN final_body TEXT',
      );
      await addCol(
        'ALTER TABLE ${DiarySchema.table} ADD COLUMN used_preference TEXT',
      );
      await addCol(
        'ALTER TABLE ${DiarySchema.table} ADD COLUMN structured_data TEXT',
      );
      await addCol(
        'ALTER TABLE ${DiarySchema.table} ADD COLUMN ai_count INTEGER NOT NULL DEFAULT 0',
      );
      await addCol(
        'ALTER TABLE ${DiarySchema.table} ADD COLUMN updated_at TEXT',
      );
      await addCol(
        'ALTER TABLE ${DiarySchema.table} ADD COLUMN is_pending INTEGER NOT NULL DEFAULT 0',
      );
    }

    if (oldVersion < 5) {
      await _dedupeKeepLatestPerDay(db);
      await _ensureUniquePerDay(db);
    }

    if (oldVersion < 6) {
      await addCol('ALTER TABLE ${DiarySchema.table} ADD COLUMN user_id TEXT');
    }

    // Ensure pending table exists (whatever schema it is)
    if (oldVersion < 7) {
      try {
        await db.execute(DiarySchema.sqliteCreatePendingImagesTable);
      } catch (_) {}
      await _ensurePendingImagesIndex(db);
    }

    // Ensure v8 schema for pending images
    if (oldVersion < 8) {
      await _migratePendingImagesToV8(db);
      await _ensurePendingImagesIndex(db);
    }
  }

  // ---------- Unique per day helpers ----------

  Future<void> _ensureUniquePerDay(Database db) async {
    try {
      await db.execute(
        'CREATE UNIQUE INDEX IF NOT EXISTS idx_${DiarySchema.table}_entry_date_unique '
        'ON ${DiarySchema.table}(entry_date)',
      );
    } catch (_) {}
  }

  Future<void> _ensurePendingImagesIndex(Database db) async {
    try {
      await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_${DiarySchema.pendingImagesTable}_entry_date '
        'ON ${DiarySchema.pendingImagesTable}(entry_date)',
      );
    } catch (_) {}
  }

  Future<void> _dedupeKeepLatestPerDay(Database db) async {
    try {
      final rows = await db.rawQuery('''
        SELECT entry_date, COUNT(*) as cnt
        FROM ${DiarySchema.table}
        WHERE entry_date IS NOT NULL AND entry_date != ''
        GROUP BY entry_date
        HAVING cnt > 1
      ''');

      for (final r in rows) {
        final date = (r['entry_date'] as String?) ?? '';
        if (date.isEmpty) continue;

        final keep = await db.rawQuery(
          '''
          SELECT id
          FROM ${DiarySchema.table}
          WHERE entry_date = ?
          ORDER BY COALESCE(updated_at, created_at) DESC
          LIMIT 1
        ''',
          [date],
        );

        if (keep.isEmpty) continue;
        final keepId = keep.first['id'] as String;

        await db.delete(
          DiarySchema.table,
          where: 'entry_date = ? AND id != ?',
          whereArgs: [date, keepId],
        );
      }
    } catch (_) {}
  }

  Future<List<String>> _tableColumns(Database db, String table) async {
    try {
      final info = await db.rawQuery('PRAGMA table_info($table)');
      return info.map((r) => (r['name'] as String)).toList();
    } catch (_) {
      return const <String>[];
    }
  }

  Future<void> _migratePendingImagesToV8(Database db) async {
    final tables = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type='table' AND name=?",
      [DiarySchema.pendingImagesTable],
    );
    if (tables.isEmpty) {
      await db.execute(DiarySchema.sqliteCreatePendingImagesTable);
      return;
    }

    final cols = await _tableColumns(db, DiarySchema.pendingImagesTable);
    final hasCamera = cols.contains('camera_path');
    final hasRemote = cols.contains('remote_path');
    if (hasCamera && hasRemote) return;

    const tmp = 'pending_diary_images_v8_tmp';
    try {
      await db.execute('DROP TABLE IF EXISTS $tmp');
    } catch (_) {}

    final tmpCols = DiarySchema.pendingImagesColumns.entries
        .map((e) => '${e.key} ${e.value}')
        .join(',\n');
    await db.execute('CREATE TABLE $tmp (\n$tmpCols\n)');

    final oldCols = cols.toSet();
    final selectCamera = oldCols.contains('camera_path')
        ? 'camera_path'
        : 'NULL';
    final selectRemote = oldCols.contains('remote_path')
        ? 'remote_path'
        : 'NULL';

    await db.execute('''
      INSERT INTO $tmp (id, entry_date, camera_path, local_path, remote_path, created_at)
      SELECT id, entry_date, $selectCamera as camera_path, local_path, $selectRemote as remote_path, created_at
      FROM ${DiarySchema.pendingImagesTable}
    ''');

    await db.execute('DROP TABLE ${DiarySchema.pendingImagesTable}');
    await db.execute(
      'ALTER TABLE $tmp RENAME TO ${DiarySchema.pendingImagesTable}',
    );
  }

  String _dateOnlyString(DateTime d) {
    final yyyy = d.year.toString().padLeft(4, '0');
    final mm = d.month.toString().padLeft(2, '0');
    final dd = d.day.toString().padLeft(2, '0');
    return '$yyyy-$mm-$dd';
  }

  // ---------- Serialization ----------

  DiaryEntry _fromDbRow(Map<String, Object?> row) {
    final json = <String, dynamic>{}..addAll(row);

    final sd = json['structured_data'];
    if (sd is String && sd.isNotEmpty) {
      json['structured_data'] = jsonDecode(sd);
    }

    final up = json['used_preference'];
    if (up is String && up.isNotEmpty) {
      json['used_preference'] = jsonDecode(up);
    }

    final t = json['tags'];
    if (t is String && t.isNotEmpty) {
      json['tags'] = (jsonDecode(t) as List).map((e) => e.toString()).toList();
    }

    return DiaryEntry.fromJson(json);
  }

  Map<String, Object?> _toDbRow(DiaryEntry entry, {required bool isPending}) {
    final json = entry.toJson();

    final sd = json['structured_data'];
    final structuredDataStr = (sd == null) ? null : jsonEncode(sd);

    final up = json['used_preference'];
    final usedPrefStr = (up == null) ? null : jsonEncode(up);

    final tags = json['tags'];
    final tagsStr = (tags == null) ? null : jsonEncode(tags);

    return {
      'id': json['id'],
      'user_id': json['user_id'],
      'entry_date': json['entry_date'],
      'origin': json['origin'],
      'status': json['status'],
      'content': json['content'],
      'emoji': json['emoji'],
      'tags': tagsStr,
      'title': json['title'],
      'generated_body': json['generated_body'],
      'final_body': json['final_body'],
      'used_preference': usedPrefStr,
      'structured_data': structuredDataStr,
      'ai_count': json['ai_count'],
      'created_at': json['created_at'],
      'updated_at': json['updated_at'],
      'is_pending': isPending ? 1 : 0,
    };
  }

  PendingDiaryImageRow _pendingImageFromRow(Map<String, Object?> row) {
    return PendingDiaryImageRow(
      id: (row['id'] as String?) ?? '',
      entryDate: (row['entry_date'] as String?) ?? '',
      cameraPath: row['camera_path'] as String?,
      localPath: (row['local_path'] as String?) ?? '',
      remotePath: row['remote_path'] as String?,
      createdAt:
          DateTime.tryParse((row['created_at'] as String?) ?? '') ??
          DateTime.now(),
    );
  }

  // ---------- Queries ----------

  @override
  Future<List<DiaryEntry>> getEntries() async {
    final db = await database;
    final userId = authRepository.currentUser?.id;
    if (userId == null) {
      throw Exception('User is not authenticated');
    }
    final result = await db.query(
      DiarySchema.table,
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'entry_date DESC, COALESCE(updated_at, created_at) DESC',
    );
    return result.map(_fromDbRow).toList();
  }

  @override
  Future<List<DiaryEntry>> getPendingEntries() async {
    final db = await database;
    final userId = authRepository.currentUser?.id;

    if (userId == null) {
      throw Exception('User is not authenticated');
    }
    final result = await db.query(
      DiarySchema.table,
      where: 'is_pending = ? AND user_id = ?',
      whereArgs: [1, userId],
      orderBy: 'entry_date ASC, created_at ASC',
    );
    return result.map(_fromDbRow).toList();
  }

  // ---------- Pending flag helpers ----------

  Future<int?> _getExistingPendingFlagByDate(
    Database db,
    DateTime entryDate,
  ) async {
    final day = _dateOnlyString(entryDate);
    final rows = await db.query(
      DiarySchema.table,
      columns: const ['is_pending'],
      where: 'entry_date = ?',
      whereArgs: [day],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final v = rows.first['is_pending'];
    if (v is int) return v;
    if (v is num) return v.toInt();
    return null;
  }

  // ---------- Mutations ----------

  @override
  Future<void> deleteEntryById(String id) async {
    final db = await database;
    await db.delete(DiarySchema.table, where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<void> deleteEntryByDate(DateTime entryDate) async {
    final db = await database;
    final day = _dateOnlyString(entryDate);
    await db.delete(
      DiarySchema.table,
      where: 'entry_date = ?',
      whereArgs: [day],
    );
  }

  @override
  Future<void> saveEntry(DiaryEntry entry, {bool? isPending}) async {
    final db = await database;

    // read old pending flag BEFORE deleting
    final oldFlag = await _getExistingPendingFlagByDate(db, entry.entryDate);
    final resolvedPending = isPending ?? ((oldFlag ?? 0) == 1);

    // single-row-per-day: delete day then insert
    await deleteEntryByDate(entry.entryDate);

    await db.insert(
      DiarySchema.table,
      _toDbRow(entry, isPending: resolvedPending),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> saveEntries(List<DiaryEntry> entries, {bool? isPending}) async {
    final db = await database;

    await db.transaction((txn) async {
      for (final e in entries) {
        final day = _dateOnlyString(e.entryDate);

        // fetch old pending flag for that day (within txn)
        int old = 0;
        try {
          final rows = await txn.query(
            DiarySchema.table,
            columns: const ['is_pending'],
            where: 'entry_date = ?',
            whereArgs: [day],
            limit: 1,
          );
          if (rows.isNotEmpty) {
            final v = rows.first['is_pending'];
            if (v is int) old = v;
            if (v is num) old = v.toInt();
          }
        } catch (_) {}

        final resolvedPending = isPending ?? (old == 1);

        await txn.delete(
          DiarySchema.table,
          where: 'entry_date = ?',
          whereArgs: [day],
        );
        await txn.insert(
          DiarySchema.table,
          _toDbRow(e, isPending: resolvedPending),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }

  @override
  Future<void> clearEntries() async {
    final db = await database;
    await db.delete(DiarySchema.table);
    await db.delete(DiarySchema.pendingImagesTable);
  }

  @override
  Future<void> clearNonPendingEntries() async {
    final db = await database;
    await db.delete(DiarySchema.table, where: 'is_pending = ?', whereArgs: [0]);
  }

  // ----------------------------
  // Pending images
  // ----------------------------

  String _pendingImageId() => 'pimg_${DateTime.now().microsecondsSinceEpoch}';

  @override
  Future<void> enqueuePendingImage({
    required DateTime entryDate,
    String? cameraPath,
    required String localPath,
    String? remotePath,
  }) async {
    final db = await database;
    final day = _dateOnlyString(entryDate);

    await db.insert(DiarySchema.pendingImagesTable, {
      'id': _pendingImageId(),
      'entry_date': day,
      'camera_path': cameraPath,
      'local_path': localPath,
      'remote_path': remotePath,
      'created_at': DateTime.now().toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  @override
  Future<List<PendingDiaryImageRow>> getPendingImages() async {
    final db = await database;
    final rows = await db.query(
      DiarySchema.pendingImagesTable,
      orderBy: 'created_at ASC',
    );
    return rows.map(_pendingImageFromRow).toList();
  }

  @override
  Future<void> deletePendingImagesByDate(DateTime entryDate) async {
    final db = await database;
    final day = _dateOnlyString(entryDate);
    await db.delete(
      DiarySchema.pendingImagesTable,
      where: 'entry_date = ?',
      whereArgs: [day],
    );
  }

  @override
  Future<List<PendingDiaryImageRow>> getPendingImagesByDate(
    DateTime entryDate,
  ) async {
    final db = await database;
    final day = _dateOnlyString(entryDate);
    final rows = await db.query(
      DiarySchema.pendingImagesTable,
      where: 'entry_date = ?',
      whereArgs: [day],
      orderBy: 'created_at ASC',
    );
    return rows.map(_pendingImageFromRow).toList();
  }

  @override
  Future<void> deletePendingImageById(String id) async {
    final db = await database;
    await db.delete(
      DiarySchema.pendingImagesTable,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  @override
  Future<void> markPendingImageUploaded({
    required String id,
    required String remotePath,
  }) async {
    final db = await database;
    await db.update(
      DiarySchema.pendingImagesTable,
      {'remote_path': remotePath},
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
