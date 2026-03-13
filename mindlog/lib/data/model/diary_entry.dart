// lib/data/model/diary_entry.dart

class DiaryEntry {
  final String id;

  /// Supabase: owner (null locally for offline-only before sync, but keep field)
  final String? userId;

  /// The day this entry belongs to (yyyy-mm-dd in Supabase DATE)
  final DateTime entryDate;

  /// origin: offline / online
  final String origin;

  /// status: raw_draft / need_review / need_regenerate / final
  final String status;

  /// Raw content always saved
  final String content;

  /// Emoji required
  final String emoji;

  /// Tags optional
  final List<String>? tags;

  /// AI / review fields
  final String? title;
  final String? generatedBody;
  final String? finalBody;

  /// AI used preference snapshot
  final Map<String, dynamic>? usedPreference;

  /// structured payload
  final Map<String, dynamic>? structuredData;

  /// AI call counter (0..3)
  final int aiCount;

  final DateTime createdAt;
  final DateTime? updatedAt;

  DiaryEntry({
    required this.id,
    required this.entryDate,
    required this.origin,
    required this.status,
    required this.content,
    required this.emoji,
    required this.createdAt,
    this.userId,
    this.tags,
    this.title,
    this.generatedBody,
    this.finalBody,
    this.usedPreference,
    this.structuredData,
    this.updatedAt,
    this.aiCount = 0,
  });

  // -------------------------
  // Convenience helpers
  // -------------------------

  bool get isFinal => status == 'final';
  bool get isNeedReview => status == 'need_review';
  bool get isNeedRegenerate => status == 'need_regenerate';
  bool get isRawDraft => status == 'raw_draft';

  bool get hasTitle => (title ?? '').trim().isNotEmpty;
  bool get hasGeneratedBody => (generatedBody ?? '').trim().isNotEmpty;
  bool get hasFinalBody => (finalBody ?? '').trim().isNotEmpty;

  /// "Ready to review" means AI draft is available.
  /// (Edge function should set status=need_review and write title/generatedBody.)
  bool get isAIDraftReady =>
      isNeedReview && hasGeneratedBody; // title may be empty in edge failures

  /// "Generating" means we are waiting for edge function.
  bool get isGenerating => isNeedRegenerate; // explicit action from UI

  /// Timeline should show different "last saved context" depending on connectivity.
  /// - Offline (no network): show raw content (what user typed).
  /// - Online (has network): prefer finalized text; fallback to AI draft; fallback to raw.
  String timelineContext({required bool isConnected}) {
    if (!isConnected) return content;

    final fb = finalBody?.trim();
    if (fb != null && fb.isNotEmpty) return fb;

    final gb = generatedBody?.trim();
    if (gb != null && gb.isNotEmpty) return gb;

    return content;
  }

  // -------------------------
  // JSON helpers
  // -------------------------

  static DateTime? _parseDateTime(dynamic v) {
    if (v == null) return null;
    if (v is DateTime) return v;
    if (v is String) return DateTime.tryParse(v);
    return null;
  }

  /// Supabase DATE: "YYYY-MM-DD" -> parse to DateTime(dateOnly)
  static DateTime _parseEntryDate(dynamic v) {
    final dt = _parseDateTime(v);
    if (dt != null) return DateTime(dt.year, dt.month, dt.day);

    // fallback (shouldn't happen)
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  static List<String>? _parseTags(dynamic v) {
    if (v == null) return null;
    if (v is List) return v.map((e) => e.toString()).toList();
    return null;
  }

  factory DiaryEntry.fromJson(Map<String, dynamic> json) {
    return DiaryEntry(
      id: json['id'] as String,
      userId: json['user_id'] as String?,
      entryDate: _parseEntryDate(json['entry_date']),
      origin: (json['origin'] as String?) ?? 'offline',
      status: (json['status'] as String?) ?? 'raw_draft',
      content: (json['content'] as String?) ?? '',
      emoji: (json['emoji'] as String?) ?? 'happy',
      tags: _parseTags(json['tags']),
      title: json['title'] as String?,
      generatedBody: json['generated_body'] as String?,
      finalBody: json['final_body'] as String?,
      usedPreference: (json['used_preference'] as Map?)
          ?.cast<String, dynamic>(),
      structuredData: (json['structured_data'] as Map?)
          ?.cast<String, dynamic>(),
      aiCount: (json['ai_count'] is int)
          ? (json['ai_count'] as int)
          : int.tryParse('${json['ai_count']}') ?? 0,
      createdAt: _parseDateTime(json['created_at']) ?? DateTime.now(),
      updatedAt: _parseDateTime(json['updated_at']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,

      // store entry_date as ISO date string
      'entry_date': _toDateOnlyString(entryDate),

      'origin': origin,
      'status': status,

      'content': content,
      'emoji': emoji,
      'tags': tags,

      'title': title,
      'generated_body': generatedBody,
      'final_body': finalBody,

      'used_preference': usedPreference,
      'structured_data': structuredData,
      'ai_count': aiCount,

      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
    };
  }

  static String _toDateOnlyString(DateTime d) {
    final yyyy = d.year.toString().padLeft(4, '0');
    final mm = d.month.toString().padLeft(2, '0');
    final dd = d.day.toString().padLeft(2, '0');
    return '$yyyy-$mm-$dd';
  }

  DiaryEntry copyWith({
    String? id,
    String? userId,
    DateTime? entryDate,
    String? origin,
    String? status,
    String? content,
    String? emoji,
    List<String>? tags,
    String? title,
    String? generatedBody,
    String? finalBody,
    Map<String, dynamic>? usedPreference,
    Map<String, dynamic>? structuredData,
    int? aiCount,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return DiaryEntry(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      entryDate: entryDate ?? this.entryDate,
      origin: origin ?? this.origin,
      status: status ?? this.status,
      content: content ?? this.content,
      emoji: emoji ?? this.emoji,
      tags: tags ?? this.tags,
      title: title ?? this.title,
      generatedBody: generatedBody ?? this.generatedBody,
      finalBody: finalBody ?? this.finalBody,
      usedPreference: usedPreference ?? this.usedPreference,
      structuredData: structuredData ?? this.structuredData,
      aiCount: aiCount ?? this.aiCount,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
