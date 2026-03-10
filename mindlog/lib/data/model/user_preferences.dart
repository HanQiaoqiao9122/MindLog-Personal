// lib/data/model/user_preferences.dart
import 'package:flutter/foundation.dart';

/// =========================================================
/// Enums (App strong types) <-> DB string mapping
/// DB still stores TEXT / TEXT[].
/// =========================================================

enum AiTone { neutral, empathetic, analytical, enthusiastic }

extension AiToneDb on AiTone {
  String get db => switch (this) {
    AiTone.neutral => 'neutral',
    AiTone.empathetic => 'empathetic',
    AiTone.analytical => 'analytical',
    AiTone.enthusiastic => 'enthusiastic',
  };

  static AiTone? fromDb(String? v) {
    if (v == null) return null;
    for (final e in AiTone.values) {
      if (e.db == v) return e;
    }
    return null;
  }
}

enum WritingStyle { likeMyself, likeBetterMe, likeSkilledWriter, likeRecorder }

extension WritingStyleDb on WritingStyle {
  /// NOTE: keep EXACT strings to match your current DB values
  String get db => switch (this) {
    WritingStyle.likeMyself => 'like myself',
    WritingStyle.likeBetterMe => 'like a better me',
    WritingStyle.likeSkilledWriter => 'like a skilled writer',
    WritingStyle.likeRecorder => 'like a recorder',
  };

  static WritingStyle? fromDb(String? v) {
    if (v == null) return null;
    for (final e in WritingStyle.values) {
      if (e.db == v) return e;
    }
    return null;
  }
}

enum FocusArea { events, emotions, gratitude, tasks }

extension FocusAreaDb on FocusArea {
  String get db => switch (this) {
    FocusArea.events => 'events',
    FocusArea.emotions => 'emotions',
    FocusArea.gratitude => 'gratitude',
    FocusArea.tasks => 'tasks',
  };

  static FocusArea? fromDb(String? v) {
    if (v == null) return null;
    for (final e in FocusArea.values) {
      if (e.db == v) return e;
    }
    return null;
  }
}

enum HandleUnclear { useOnlyWhatISay, lightlyFillGaps, polishLikeDiary }

extension HandleUnclearDb on HandleUnclear {
  /// NOTE: keep EXACT strings to match your current DB values
  String get db => switch (this) {
    HandleUnclear.useOnlyWhatISay => 'use only what i say',
    HandleUnclear.lightlyFillGaps => 'lightly fill gaps',
    HandleUnclear.polishLikeDiary => 'polish like a diary',
  };

  static HandleUnclear? fromDb(String? v) {
    if (v == null) return null;
    for (final e in HandleUnclear.values) {
      if (e.db == v) return e;
    }
    return null;
  }
}

enum InsightDepth { summaryOnly, plusPatterns, plusSuggestions }

extension InsightDepthDb on InsightDepth {
  /// NOTE: keep EXACT strings to match your current DB values
  String get db => switch (this) {
    InsightDepth.summaryOnly => 'summary_only',
    InsightDepth.plusPatterns => 'plus patterns',
    InsightDepth.plusSuggestions => 'plus suggestions',
  };

  static InsightDepth? fromDb(String? v) {
    if (v == null) return null;
    for (final e in InsightDepth.values) {
      if (e.db == v) return e;
    }
    return null;
  }
}

/// =========================================================
/// Options for UI (still useful)
/// =========================================================
class UserPreferencesOptions {
  static const tones = AiTone.values;
  static const writingStyles = WritingStyle.values;
  static const focusAreas = FocusArea.values;
  static const handleUnclearModes = HandleUnclear.values;
  static const insightDepths = InsightDepth.values;
}

/// =========================================================
/// Model
/// =========================================================
@immutable
class UserPreferences {
  final String userId;

  final AiTone? aiTone;
  final WritingStyle? writingStyle;
  final HandleUnclear? handleUnclear;

  /// Focus areas (DB column: emphasis text[])
  final List<FocusArea>? emphasis;

  final InsightDepth? insightDepth;
  final DateTime? updatedAt;

  const UserPreferences({
    required this.userId,
    this.aiTone,
    this.writingStyle,
    this.handleUnclear,
    this.emphasis,
    this.insightDepth,
    this.updatedAt,
  });

  /// Product defaults
  static UserPreferences defaultsFor(String userId) {
    return UserPreferences(
      userId: userId,
      aiTone: AiTone.neutral,
      writingStyle: WritingStyle.likeMyself,
      handleUnclear: HandleUnclear.useOnlyWhatISay,
      emphasis: const [FocusArea.events, FocusArea.emotions, FocusArea.tasks],
      insightDepth: InsightDepth.summaryOnly,
      updatedAt: null,
    ).sanitize();
  }

  UserPreferences copyWith({
    String? userId,
    AiTone? aiTone,
    WritingStyle? writingStyle,
    HandleUnclear? handleUnclear,
    List<FocusArea>? emphasis,
    InsightDepth? insightDepth,
    DateTime? updatedAt,
    bool clearAiTone = false,
    bool clearWritingStyle = false,
    bool clearHandleUnclear = false,
    bool clearEmphasis = false,
    bool clearInsightDepth = false,
  }) {
    return UserPreferences(
      userId: userId ?? this.userId,
      aiTone: clearAiTone ? null : (aiTone ?? this.aiTone),
      writingStyle: clearWritingStyle
          ? null
          : (writingStyle ?? this.writingStyle),
      handleUnclear: clearHandleUnclear
          ? null
          : (handleUnclear ?? this.handleUnclear),
      emphasis: clearEmphasis ? null : (emphasis ?? this.emphasis),
      insightDepth: clearInsightDepth
          ? null
          : (insightDepth ?? this.insightDepth),
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  /// With enums, invalid DB values already become null in fromJson.
  /// Here we just normalize list (dedup + stable order).
  UserPreferences sanitize() {
    List<FocusArea>? normalize(List<FocusArea>? v) {
      if (v == null) return null;
      final set = <FocusArea>{...v};
      final list = set.toList()..sort((a, b) => a.db.compareTo(b.db));
      return list;
    }

    return copyWith(emphasis: normalize(emphasis));
  }

  /// Keep validate for debugging / tests if needed
  void validate() {
    if (userId.trim().isEmpty) {
      throw ArgumentError('userId cannot be empty');
    }
    // Enums are inherently valid, only list nullability is relevant.
  }

  // -----------------------
  // JSON helpers
  // -----------------------
  static DateTime? _parseDateTime(dynamic v) {
    if (v == null) return null;
    if (v is DateTime) return v;
    if (v is String) return DateTime.tryParse(v);
    return null;
  }

  static List<String>? _parseStringList(dynamic v) {
    if (v == null) return null;
    if (v is List) return v.map((e) => e.toString()).toList();
    return null;
  }

  factory UserPreferences.fromJson(Map<String, dynamic> json) {
    final rawEmphasis = _parseStringList(json['emphasis']);

    final p = UserPreferences(
      userId: (json['user_id'] as String?) ?? '',
      aiTone: AiToneDb.fromDb(json['ai_tone'] as String?),
      writingStyle: WritingStyleDb.fromDb(json['writing_style'] as String?),
      handleUnclear: HandleUnclearDb.fromDb(json['handle_unclear'] as String?),
      emphasis: rawEmphasis
          ?.map(FocusAreaDb.fromDb)
          .whereType<FocusArea>()
          .toList(),
      insightDepth: InsightDepthDb.fromDb(json['insight_depth'] as String?),
      updatedAt: _parseDateTime(json['updated_at']),
    );

    return p.sanitize();
  }

  /// DB payload / cache payload
  Map<String, dynamic> toJson() {
    final safe = sanitize();
    return {
      'user_id': safe.userId,
      'ai_tone': safe.aiTone?.db,
      'writing_style': safe.writingStyle?.db,
      'handle_unclear': safe.handleUnclear?.db,
      'emphasis': safe.emphasis?.map((e) => e.db).toList(),
      'insight_depth': safe.insightDepth?.db,
      'updated_at': safe.updatedAt?.toIso8601String(),
    };
  }

  /// Stored into diaries.used_preference JSON
  Map<String, dynamic> toUsedPreferenceJson() {
    final safe = sanitize();
    return {
      'ai_tone': safe.aiTone?.db,
      'writing_style': safe.writingStyle?.db,
      'handle_unclear': safe.handleUnclear?.db,
      'emphasis': safe.emphasis?.map((e) => e.db).toList(),
      'insight_depth': safe.insightDepth?.db,
    };
  }

  @override
  String toString() {
    return 'UserPreferences('
        'userId=$userId, aiTone=$aiTone, writingStyle=$writingStyle, '
        'handleUnclear=$handleUnclear, emphasis=$emphasis, '
        'insightDepth=$insightDepth, updatedAt=$updatedAt)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! UserPreferences) return false;
    return userId == other.userId &&
        aiTone == other.aiTone &&
        writingStyle == other.writingStyle &&
        handleUnclear == other.handleUnclear &&
        listEquals(emphasis, other.emphasis) &&
        insightDepth == other.insightDepth &&
        updatedAt == other.updatedAt;
  }

  @override
  int get hashCode => Object.hash(
    userId,
    aiTone,
    writingStyle,
    handleUnclear,
    emphasis == null ? null : Object.hashAll(emphasis!),
    insightDepth,
    updatedAt,
  );
}
