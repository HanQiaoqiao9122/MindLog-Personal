import 'dart:convert';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

import '../model/diary_entry.dart';
import '../model/diary_schema.dart';

abstract class IDiaryLocalDataSource {
  Future<List<DiaryEntry>> getEntries();
  Future<List<DiaryEntry>> getPendingEntries();

  Future<void> saveEntry(DiaryEntry entry, {bool isPending});
  Future<void> saveEntries(List<DiaryEntry> entries);

  Future<void> deleteEntryById(String id);

  /// Danger: clears everything including pending
  Future<void> clearEntries();

  /// Safer: clear only non-pending cache rows, keep offline drafts
  Future<void> clearNonPendingEntries();
}

class SqliteDiaryDataSource implements IDiaryLocalDataSource {
  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('diary.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return openDatabase(
      path,
      version: 3,
      onCreate: _createDB,
      onUpgrade: _upgradeDB,
    );
  }

  Future<void> _createDB(Database db, int version) async {
    await db.execute(DiarySchema.sqliteCreateTable);
  }

  Future<void> _upgradeDB(Database db, int oldVersion, int newVersion) async {
    // SQLite doesn't support "ADD COLUMN IF NOT EXISTS", so try/catch.
    if (oldVersion < 2) {
      try {
        await db.execute(
          'ALTER TABLE ${DiarySchema.table} ADD COLUMN is_pending INTEGER NOT NULL DEFAULT 0',
        );
      } catch (_) {}
    }

    if (oldVersion < 3) {
      try {
        await db.execute(
          'ALTER TABLE ${DiarySchema.table} ADD COLUMN title TEXT',
        );
      } catch (_) {}

      try {
        await db.execute(
          'ALTER TABLE ${DiarySchema.table} ADD COLUMN emoji TEXT',
        );
      } catch (_) {}

      try {
        await db.execute(
          'ALTER TABLE ${DiarySchema.table} ADD COLUMN tags TEXT',
        );
      } catch (_) {}

      try {
        await db.execute(
          'ALTER TABLE ${DiarySchema.table} ADD COLUMN is_pending INTEGER NOT NULL DEFAULT 0',
        );
      } catch (_) {}
    }
  }

  DiaryEntry _fromDbRow(Map<String, Object?> row) {
    final json = <String, dynamic>{}..addAll(row);

    // structured_data stored as TEXT(JSON)
    final sd = json['structured_data'];
    if (sd is String && sd.isNotEmpty) {
      json['structured_data'] = jsonDecode(sd);
    }

    // tags stored as TEXT(JSON array)
    final t = json['tags'];
    if (t is String && t.isNotEmpty) {
      json['tags'] = (jsonDecode(t) as List).map((e) => e.toString()).toList();
    }

    return DiaryEntry.fromJson(json);
  }

  Map<String, Object?> _toDbRow(DiaryEntry entry, {required bool isPending}) {
    final json = entry.toJson();

    // Encode structured_data to TEXT
    final sd = json['structured_data'];
    final structuredDataStr = (sd == null) ? null : jsonEncode(sd);

    // Encode tags(List<String>) to TEXT
    final tags = json['tags'];
    final tagsStr = (tags == null) ? null : jsonEncode(tags);

    return {
      'id': json['id'],
      'content': json['content'],
      'title': json['title'],
      'emoji': json['emoji'],
      'tags': tagsStr,
      'created_at': json['created_at'], // ISO string
      'structured_data': structuredDataStr,
      'is_pending': isPending ? 1 : 0,
    };
  }

  @override
  Future<List<DiaryEntry>> getEntries() async {
    final db = await database;
    final result = await db.query(
      DiarySchema.table,
      orderBy: 'created_at DESC',
    );
    return result.map(_fromDbRow).toList();
  }

  @override
  Future<List<DiaryEntry>> getPendingEntries() async {
    final db = await database;
    final result = await db.query(
      DiarySchema.table,
      where: 'is_pending = ?',
      whereArgs: [1],
      orderBy: 'created_at ASC',
    );
    return result.map(_fromDbRow).toList();
  }

  @override
  Future<void> saveEntry(DiaryEntry entry, {bool isPending = false}) async {
    final db = await database;
    await db.insert(
      DiarySchema.table,
      _toDbRow(entry, isPending: isPending),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> saveEntries(List<DiaryEntry> entries) async {
    final db = await database;
    final batch = db.batch();
    for (final e in entries) {
      batch.insert(
        DiarySchema.table,
        _toDbRow(e, isPending: false),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  @override
  Future<void> deleteEntryById(String id) async {
    final db = await database;
    await db.delete(DiarySchema.table, where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<void> clearEntries() async {
    final db = await database;
    await db.delete(DiarySchema.table);
  }

  @override
  Future<void> clearNonPendingEntries() async {
    final db = await database;
    await db.delete(DiarySchema.table, where: 'is_pending = ?', whereArgs: [0]);
  }
}
