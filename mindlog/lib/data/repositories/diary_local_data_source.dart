import 'dart:convert';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../model/diary_entry.dart';

abstract class IDiaryLocalDataSource {
  Future<List<DiaryEntry>> getEntries();
  Future<void> saveEntries(List<DiaryEntry> entries);
  Future<void> saveEntry(DiaryEntry entry);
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

    return await openDatabase(path, version: 1, onCreate: _createDB);
  }

  Future<void> _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE diaries (
        id TEXT PRIMARY KEY,
        content TEXT NOT NULL,
        created_at TEXT NOT NULL,
        structured_data TEXT
      )
    ''');
  }

  @override
  Future<List<DiaryEntry>> getEntries() async {
    final db = await database;
    final result = await db.query('diaries', orderBy: 'created_at DESC');

    return result.map((json) {
      final Map<String, dynamic> mutableJson = Map<String, dynamic>.from(json);
      if (mutableJson['structured_data'] != null) {
        mutableJson['structured_data'] = jsonDecode(
          mutableJson['structured_data'] as String,
        );
      }
      return DiaryEntry.fromJson(mutableJson);
    }).toList();
  }

  @override
  Future<void> saveEntries(List<DiaryEntry> entries) async {
    final db = await database;
    final batch = db.batch();
    for (var entry in entries) {
      final json = entry.toJson();
      if (json['structured_data'] != null) {
        json['structured_data'] = jsonEncode(json['structured_data']);
      }
      batch.insert(
        'diaries',
        json,
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  @override
  Future<void> saveEntry(DiaryEntry entry) async {
    final db = await database;
    final json = entry.toJson();
    if (json['structured_data'] != null) {
      json['structured_data'] = jsonEncode(json['structured_data']);
    }
    await db.insert(
      'diaries',
      json,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> clearEntries() async {
    final db = await database;
    await db.delete('diaries');
  }
}
