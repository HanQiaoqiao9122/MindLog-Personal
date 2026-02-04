class DiarySchema {
  static const table = 'diaries';

  /// canonical field list (single source of truth)
  /// Keep aligned with Supabase SQL table columns.
  static const fields = <String>[
    'id',
    'user_id',
    'content',
    'title',
    'emoji',
    'tags',
    'structured_data',
    'created_at',
    'updated_at',
    'entry_date',
  ];

  /// Supabase select string
  static String get supabaseSelect => fields.join(',');

  /// SQLite columns (local cache + offline drafts)
  /// Local-only field: is_pending
  static const sqliteColumns = <String, String>{
    'id': 'TEXT PRIMARY KEY',
    'content': 'TEXT NOT NULL',
    'title': 'TEXT',
    'emoji': 'TEXT',
    'tags': 'TEXT', // JSON array string
    'created_at': 'TEXT NOT NULL', // ISO string
    'structured_data': 'TEXT', // JSON object string
    'is_pending': 'INTEGER NOT NULL DEFAULT 0',
  };

  static String get sqliteCreateTable {
    final cols = sqliteColumns.entries
        .map((e) => '${e.key} ${e.value}')
        .join(',\n');
    return 'CREATE TABLE $table (\n$cols\n)';
  }
}
