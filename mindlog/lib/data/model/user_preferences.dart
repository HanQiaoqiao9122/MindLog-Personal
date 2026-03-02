import 'package:flutter/foundation.dart';

/// =========================================================
/// User Preferences
/// - Schema keys match Supabase columns:
///   user_id, ai_tone, writing_style, handle_unclear,
///   emphasis, insight_depth, updated_at
/// - UI should use UserPreferencesOptions for dropdowns/multiselects
/// =========================================================

/// Allowed option lists (UI can use directly)
class UserPreferencesOptions {
  /// writing tone
  static const tones = <String>[
    'neutral',
    'empathetic',
    'analytical',
    'enthusiastic',
  ];

  /// writing style
  static const writingStyles = <String>[
    'Like myself',
    'Like a better me',
    'Like a skilled writer',
    'Like a recorder',
  ];

  /// focus areas (stored as `emphasis` in DB for backward-compat)
  static const emphasis = <String>['events', 'emotions', 'gratitude', 'tasks'];

  /// handle unclear details
  static const handleUnclearModes = <String>[
    'Use only what I say',
    'Lightly fill gaps',
    'Polish like a diary',
  ];

  /// insights settings
  static const insightDepths = <String>[
    'summary_only',
    'Plus patterns',
    'Plus suggestions',
  ];
}

@immutable
class UserPreferences {
  final String userId;

  /// writing tone: neutral/empathetic/analytical/enthusiastic
  final String? aiTone;

  /// writing style: better_self/first_person/observer
  final String? writingStyle;

  /// handle unclear details:
  /// ask_me / make_inference / leave_blank
  final String? handleUnclear;

  /// focus areas (DB column is `emphasis`):
  /// events/emotions/growth/gratitude/tasks
  final List<String>? emphasis;

  /// insights settings:
  /// summary_only / identify_patterns / growth_guidance
  final String? insightDepth;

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

  /// Product default preferences (used by repository resetToDefault / ensure)
  static UserPreferences defaultsFor(String userId) {
    return const UserPreferences(
      userId: '',
      aiTone: 'neutral',
      writingStyle: 'Like myself',
      handleUnclear: 'ask_me',
      emphasis: ['events', 'emotions', 'growth'],
      insightDepth: 'summary_only',
      updatedAt: null,
    ).copyWith(userId: userId);
  }

  /// ------------------------------
  /// CopyWith (with optional clears)
  /// ------------------------------
  UserPreferences copyWith({
    String? userId,
    String? aiTone,
    String? writingStyle,
    String? handleUnclear,
    List<String>? emphasis,
    String? insightDepth,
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

  /// ------------------------------
  /// Validation / Sanitization
  /// ------------------------------
  /// validate(): throws in debug/dev if invalid values exist
  void validate() {
    if (aiTone != null && !UserPreferencesOptions.tones.contains(aiTone)) {
      throw ArgumentError('Invalid aiTone: $aiTone');
    }
    if (writingStyle != null &&
        !UserPreferencesOptions.writingStyles.contains(writingStyle)) {
      throw ArgumentError('Invalid writingStyle: $writingStyle');
    }
    if (handleUnclear != null &&
        !UserPreferencesOptions.handleUnclearModes.contains(handleUnclear)) {
      throw ArgumentError('Invalid handleUnclear: $handleUnclear');
    }
    if (insightDepth != null &&
        !UserPreferencesOptions.insightDepths.contains(insightDepth)) {
      throw ArgumentError('Invalid insightDepth: $insightDepth');
    }
    if (emphasis != null) {
      final invalid = emphasis!
          .where((x) => !UserPreferencesOptions.emphasis.contains(x))
          .toList();
      if (invalid.isNotEmpty) {
        throw ArgumentError('Invalid emphasis/focusAreas: $invalid');
      }
    }
  }

  /// sanitize(): returns a cleaned instance:
  /// - removes invalid scalar values -> null
  /// - removes invalid items from emphasis + de-duplicates
  UserPreferences sanitize() {
    String? keepOrNull(String? v, List<String> allowed) {
      if (v == null) return null;
      return allowed.contains(v) ? v : null;
    }

    List<String>? cleanList(List<String>? v, List<String> allowed) {
      if (v == null) return null;
      final cleaned = <String>{};
      for (final item in v) {
        if (allowed.contains(item)) cleaned.add(item);
      }
      return cleaned.toList();
    }

    return copyWith(
      aiTone: keepOrNull(aiTone, UserPreferencesOptions.tones),
      writingStyle: keepOrNull(
        writingStyle,
        UserPreferencesOptions.writingStyles,
      ),
      handleUnclear: keepOrNull(
        handleUnclear,
        UserPreferencesOptions.handleUnclearModes,
      ),
      insightDepth: keepOrNull(
        insightDepth,
        UserPreferencesOptions.insightDepths,
      ),
      emphasis: cleanList(emphasis, UserPreferencesOptions.emphasis),
    );
  }

  /// ------------------------------
  /// JSON helpers
  /// ------------------------------
  static DateTime? _parseDateTime(dynamic v) {
    if (v == null) return null;
    if (v is DateTime) return v;
    if (v is String) return DateTime.tryParse(v);
    return null;
  }

  static List<String>? _parseList(dynamic v) {
    if (v == null) return null;
    if (v is List) return v.map((e) => e.toString()).toList();
    return null;
  }

  factory UserPreferences.fromJson(Map<String, dynamic> json) {
    final p = UserPreferences(
      userId: (json['user_id'] as String?) ?? '',
      aiTone: json['ai_tone'] as String?,
      writingStyle: json['writing_style'] as String?,
      handleUnclear: json['handle_unclear'] as String?,
      emphasis: _parseList(json['emphasis']),
      insightDepth: json['insight_depth'] as String?,
      updatedAt: _parseDateTime(json['updated_at']),
    );

    // Avoid old/dirty DB values crashing UI
    return p.sanitize();
  }

  Map<String, dynamic> toJson() {
    final safe = sanitize();
    return {
      'user_id': safe.userId,
      'ai_tone': safe.aiTone,
      'writing_style': safe.writingStyle,
      'handle_unclear': safe.handleUnclear,
      'emphasis': safe.emphasis,
      'insight_depth': safe.insightDepth,
      // usually DB trigger manages updated_at; keep if you need client-side write
      'updated_at': safe.updatedAt?.toIso8601String(),
    };
  }

  /// Stored into diaries.used_preference when calling AI upsert.
  Map<String, dynamic> toUsedPreferenceJson() {
    final safe = sanitize();
    return {
      'ai_tone': safe.aiTone,
      'writing_style': safe.writingStyle,
      'handle_unclear': safe.handleUnclear,
      'emphasis': safe.emphasis,
      'insight_depth': safe.insightDepth,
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
