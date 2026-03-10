// lib/data/model/diary_schema.dart

class DiarySchema {
  static const table = 'diaries';

  // ----------------------------
  // Status constants (single source of truth in Dart)
  // ----------------------------
  static const statusRawDraft = 'raw_draft';
  static const statusNeedReview = 'need_review';
  static const statusNeedRegenerate = 'need_regenerate';
  static const statusFinal = 'final';

  static const allowedStatuses = <String>{
    statusRawDraft,
    statusNeedReview,
    statusNeedRegenerate,
    statusFinal,
  };

  // ----------------------------
  // Supabase columns (single source of truth)
  // ----------------------------
  static const fields = <String>[
    'id',
    'user_id',
    'entry_date',
    'origin',
    'status',
    'content',
    'emoji',
    'tags',
    'title',
    'generated_body',
    'final_body',
    'used_preference',
    'structured_data',
    'ai_count',
    'created_at',
    'updated_at',
  ];

  /// Supabase select string
  static String get supabaseSelect => fields.join(',');

  // ----------------------------
  // SQLite columns (local cache + offline drafts)
  // Local-only: is_pending (offline not yet pushed OR online waiting for AI)
  // ----------------------------
  static const sqliteColumns = <String, String>{
    'id': 'TEXT PRIMARY KEY',

    // add user_id for forward compatibility (can be null locally)
    'user_id': 'TEXT',

    // single-row-per-day logic & syncing
    'entry_date': 'TEXT NOT NULL', // store as 'YYYY-MM-DD'
    'origin': 'TEXT NOT NULL DEFAULT \'offline\'',

    // Updated: default still raw_draft
    'status': 'TEXT NOT NULL DEFAULT \'raw_draft\'',

    // user input
    'content': 'TEXT NOT NULL',
    'emoji': 'TEXT NOT NULL',
    'tags': 'TEXT', // JSON array string
    // AI fields
    'title': 'TEXT',
    'generated_body': 'TEXT',
    'final_body': 'TEXT',
    'used_preference': 'TEXT', // JSON string
    'structured_data': 'TEXT', // JSON string
    'ai_count': 'INTEGER NOT NULL DEFAULT 0',

    // timestamps
    'created_at': 'TEXT NOT NULL', // ISO string
    'updated_at': 'TEXT', // ISO string
    // local-only
    'is_pending': 'INTEGER NOT NULL DEFAULT 0',
  };

  static String get sqliteCreateTable {
    final cols = sqliteColumns.entries
        .map((e) => '${e.key} ${e.value}')
        .join(',\n');
    return 'CREATE TABLE $table (\n$cols\n)';
  }

  // ----------------------------
  // Offline image queue (SQLite)
  // ----------------------------

  /// Local-only table: pending images waiting to upload when network returns.
  /// Queue by entry_date (offline drafts do not have remote diary_id yet).
  static const pendingImagesTable = 'pending_diary_images';

  static const pendingImagesColumns = <String, String>{
    'id': 'TEXT PRIMARY KEY',
    'entry_date': 'TEXT NOT NULL',
    'camera_path': 'TEXT',
    'local_path': 'TEXT NOT NULL',
    'remote_path': 'TEXT',
    'created_at': 'TEXT NOT NULL',
  };

  static String get sqliteCreatePendingImagesTable {
    final cols = pendingImagesColumns.entries
        .map((e) => '${e.key} ${e.value}')
        .join(',\n');
    return 'CREATE TABLE $pendingImagesTable (\n$cols\n)';
  }
}
