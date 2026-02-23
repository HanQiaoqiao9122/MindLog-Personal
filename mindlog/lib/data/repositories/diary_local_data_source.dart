import 'dart:convert';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

import '../model/diary_entry.dart';
import '../model/diary_schema.dart';

abstract class IDiaryLocalDataSource {
  Future<List<DiaryEntry>> getEntries();
  Future<List<DiaryEntry>> getPendingEntries();

  /// Save/upsert one day only (single-row-per-day locally).
  Future<void> saveEntry(DiaryEntry entry, {bool isPending});

  Future<void> saveEntries(List<DiaryEntry> entries);

  Future<void> deleteEntryById(String id);

  /// Single-row-per-day helper
  Future<void> deleteEntryByDate(DateTime entryDate);

  /// Danger: clears everything including pending
  Future<void> clearEntries();

  /// Safer: clear only non-pending cache rows, keep pending drafts
  Future<void> clearNonPendingEntries();
}

class SqliteDiaryDataSource implements IDiaryLocalDataSource {
  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('diary.db');
    return _database!;
  }

  // IMPORTANT: bump version when schema changes
  // v6: add user_id column (if missing) + keep unique per day behavior
  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return openDatabase(
      path,
      version: 6,
      onCreate: _createDB,
      onUpgrade: _upgradeDB,
    );
  }

  Future<void> _createDB(Database db, int version) async {
    await db.execute(DiarySchema.sqliteCreateTable);
    await _ensureUniquePerDay(db);
  }

  Future<void> _upgradeDB(Database db, int oldVersion, int newVersion) async {
    Future<void> addCol(String sql) async {
      try {
        await db.execute(sql);
      } catch (_) {}
    }

    // Older versions: add missing columns safely.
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
      // user_id may not exist in old versions; we also add it in v6 below.
    }

    // From v4 -> v5: enforce unique per day + clean duplicates
    if (oldVersion < 5) {
      await _dedupeKeepLatestPerDay(db);
      await _ensureUniquePerDay(db);
    }

    // From v5 -> v6: add user_id column (forward compatibility)
    if (oldVersion < 6) {
      await addCol('ALTER TABLE ${DiarySchema.table} ADD COLUMN user_id TEXT');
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
    } catch (_) {
      // If dedupe fails, unique index may fail; saveEntry() still enforces by delete-by-date.
    }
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
      'user_id': json['user_id'], // can be null locally

      'entry_date': json['entry_date'], // 'YYYY-MM-DD'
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

  // ---------- Queries ----------

  @override
  Future<List<DiaryEntry>> getEntries() async {
    final db = await database;
    final result = await db.query(
      DiarySchema.table,
      orderBy: 'entry_date DESC, COALESCE(updated_at, created_at) DESC',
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
      orderBy: 'entry_date ASC, created_at ASC',
    );
    return result.map(_fromDbRow).toList();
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
  Future<void> saveEntry(DiaryEntry entry, {bool isPending = false}) async {
    final db = await database;

    // Enforce single-row-per-day: delete day then insert
    await deleteEntryByDate(entry.entryDate);

    await db.insert(
      DiarySchema.table,
      _toDbRow(entry, isPending: isPending),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> saveEntries(List<DiaryEntry> entries) async {
    final db = await database;

    await db.transaction((txn) async {
      for (final e in entries) {
        final day = _dateOnlyString(e.entryDate);
        await txn.delete(
          DiarySchema.table,
          where: 'entry_date = ?',
          whereArgs: [day],
        );
        await txn.insert(
          DiarySchema.table,
          _toDbRow(e, isPending: false),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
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
