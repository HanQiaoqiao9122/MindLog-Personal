class DiarySchema {
  static const table = 'diaries';

  /// canonical field list (single source of truth)
  static const fields = <String>[
    'id',
    'user_id',
    'content',
    'structured_data',
    'created_at',
    'updated_at',
    'entry_date',
  ];

  /// Supabase select string
  static String get supabaseSelect => fields.join(',');

  /// SQLite columns (keep local-only fields here)
  static const sqliteColumns = <String, String>{
    'id': 'TEXT PRIMARY KEY',
    'content': 'TEXT NOT NULL',
    'created_at': 'TEXT NOT NULL',
    'structured_data': 'TEXT',
    'is_pending': 'INTEGER NOT NULL DEFAULT 0',
  };

  static String get sqliteCreateTable {
    final cols = sqliteColumns.entries
        .map((e) => '${e.key} ${e.value}')
        .join(',\n');
    return 'CREATE TABLE $table (\n$cols\n)';
  }
}
