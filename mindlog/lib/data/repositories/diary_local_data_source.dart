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

    return await openDatabase(
      path,
      version: 2,
      onCreate: _createDB,
      onUpgrade: _upgradeDB,
    );
  }

  Future<void> _createDB(Database db, int version) async {
    await db.execute(DiarySchema.sqliteCreateTable);
  }

  Future<void> _upgradeDB(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      // v2 added is_pending
      await db.execute(
        'ALTER TABLE ${DiarySchema.table} ADD COLUMN is_pending INTEGER NOT NULL DEFAULT 0',
      );
    }
  }

  DiaryEntry _fromDbRow(Map<String, Object?> row) {
    final Map<String, dynamic> json = Map<String, dynamic>.from(row);
    if (json['structured_data'] != null) {
      json['structured_data'] = jsonDecode(json['structured_data'] as String);
    }
    return DiaryEntry.fromJson(json);
  }

  Map<String, Object?> _toDbRow(DiaryEntry entry, {required bool isPending}) {
    final json = entry.toJson();
    if (json['structured_data'] != null) {
      json['structured_data'] = jsonEncode(json['structured_data']);
    }
    return {
      'id': json['id'],
      'content': json['content'],
      'created_at': json['created_at'],
      'structured_data': json['structured_data'],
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
}
