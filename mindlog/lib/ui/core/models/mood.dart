/// Global mood definition (single source of truth)
/// Safe for DB + API + UI usage
enum Mood {
  happy,
  good,
  neutral,
  sad,
  distressed,
  angry,
  tired,
}

extension MoodX on Mood {
  /// Lowercase key (for DB storage)
  String get key {
    return name; // enum name is already lowercase
  }

  /// Emoji mapping
  String get emoji {
    switch (this) {
      case Mood.happy:
        return '😊';
      case Mood.good:
        return '🙂';
      case Mood.neutral:
        return '😐';
      case Mood.sad:
        return '☹️';
      case Mood.distressed:
        return '😟';
      case Mood.angry:
        return '😡';
      case Mood.tired:
        return '😴';
    }
  }

  /// Parse from DB key
  static Mood fromKey(String key) {
    try {
      return Mood.values.byName(key.trim().toLowerCase());
    } catch (_) {
      return Mood.neutral;
    }
  }

  /// Parse from emoji
  static Mood fromEmoji(String emoji) {
    return Mood.values.firstWhere(
      (m) => m.emoji == emoji.trim(),
      orElse: () => Mood.neutral,
    );
  }

  /// For UI picker usage
  static List<Mood> get all => Mood.values;

  static List<String> get allEmojis =>
      Mood.values.map((m) => m.emoji).toList();

  static List<String> get allKeys =>
      Mood.values.map((m) => m.key).toList();
}