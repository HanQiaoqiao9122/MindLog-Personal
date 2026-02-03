import 'dart:convert';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../model/diary_entry.dart';

abstract class IDiaryLocalDataSource {
  /// Returns all entries stored locally (including offline pending drafts).
  Future<List<DiaryEntry>> getEntries();

  /// Returns entries that were saved offline and still need to be uploaded.
  Future<List<DiaryEntry>> getPendingEntries();

  /// Save entry to local DB. If [isPending] is true, mark it as pending upload.
  Future<void> saveEntry(DiaryEntry entry, {bool isPending});

  /// Save a list of entries (from remote sync). These are NOT pending.
  Future<void> saveEntries(List<DiaryEntry> entries);

  /// Delete a single local entry by id (used to remove pending local drafts after sync).
  Future<void> deleteEntryById(String id);

  Future<void> clearEntries();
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

    // IMPORTANT: bump version to 2 so we can add is_pending
    return await openDatabase(
      path,
      version: 2,
      onCreate: _createDB,
      onUpgrade: _upgradeDB,
    );
  }

  Future<void> _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE diaries (
        id TEXT PRIMARY KEY,
        content TEXT NOT NULL,
        created_at TEXT NOT NULL,
        structured_data TEXT,
        is_pending INTEGER NOT NULL DEFAULT 0
      )
    ''');
  }

  Future<void> _upgradeDB(Database db, int oldVersion, int newVersion) async {
    // v1 -> v2: add pending flag
    if (oldVersion < 2) {
      await db.execute(
        'ALTER TABLE diaries ADD COLUMN is_pending INTEGER NOT NULL DEFAULT 0',
      );
    }
  }

  DiaryEntry _fromDbRow(Map<String, Object?> row) {
    final Map<String, dynamic> mutableJson = Map<String, dynamic>.from(row);
    if (mutableJson['structured_data'] != null) {
      mutableJson['structured_data'] = jsonDecode(
        mutableJson['structured_data'] as String,
      );
    }
    return DiaryEntry.fromJson(mutableJson);
  }

  Map<String, Object?> _toDbRow(DiaryEntry entry, {required bool isPending}) {
    final json = entry.toJson();
    if (json['structured_data'] != null) {
      json['structured_data'] = jsonEncode(json['structured_data']);
    }
    return {...json, 'is_pending': isPending ? 1 : 0};
  }

  @override
  Future<List<DiaryEntry>> getEntries() async {
    final db = await database;

    // Show newest first; include pending drafts too (so UI can show what user wrote offline)
    final result = await db.query('diaries', orderBy: 'created_at DESC');
    return result.map(_fromDbRow).toList();
  }

  @override
  Future<List<DiaryEntry>> getPendingEntries() async {
    final db = await database;
    final result = await db.query(
      'diaries',
      where: 'is_pending = ?',
      whereArgs: [1],
      orderBy: 'created_at ASC', // oldest pending first
    );
    return result.map(_fromDbRow).toList();
  }

  @override
  Future<void> saveEntries(List<DiaryEntry> entries) async {
    final db = await database;
    final batch = db.batch();

    for (var entry in entries) {
      batch.insert(
        'diaries',
        _toDbRow(entry, isPending: false),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }

    await batch.commit(noResult: true);
  }

  @override
  Future<void> saveEntry(DiaryEntry entry, {bool isPending = false}) async {
    final db = await database;
    await db.insert(
      'diaries',
      _toDbRow(entry, isPending: isPending),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> deleteEntryById(String id) async {
    final db = await database;
    await db.delete('diaries', where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<void> clearEntries() async {
    final db = await database;
    await db.delete('diaries');
  }
}
