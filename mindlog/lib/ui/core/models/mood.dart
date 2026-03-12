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
  String get key => name;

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

  double get weight {
    switch (this) {
      case Mood.happy:
        return 1.0;
      case Mood.good:
        return 0.82;
      case Mood.neutral:
        return 0.58;
      case Mood.sad:
        return 0.18;
      case Mood.distressed:
        return 0.36;
      case Mood.angry:
        return 0.12;
      case Mood.tired:
        return 0.24;
    }
  }

  String get label {
    switch (this) {
      case Mood.happy:
        return 'Happy';
      case Mood.good:
        return 'Good';
      case Mood.neutral:
        return 'Neutral';
      case Mood.sad:
        return 'Sad';
      case Mood.distressed:
        return 'Distressed';
      case Mood.angry:
        return 'Angry';
      case Mood.tired:
        return 'Tired';
    }
  }

  static Mood fromKey(String key) {
    try {
      return Mood.values.byName(key.trim().toLowerCase());
    } catch (_) {
      return Mood.neutral;
    }
  }

  static Mood fromEmoji(String emoji) {
    return Mood.values.firstWhere(
      (m) => m.emoji == emoji.trim(),
      orElse: () => Mood.neutral,
    );
  }

  static Mood fromStoredValue(String value) {
    final v = value.trim();
    for (final mood in Mood.values) {
      if (mood.emoji == v) return mood;
      if (mood.key == v.toLowerCase()) return mood;
    }
    return Mood.neutral;
  }

  static List<Mood> get all => Mood.values;

  static List<String> get allEmojis =>
      Mood.values.map((m) => m.emoji).toList();

  static List<String> get allKeys =>
      Mood.values.map((m) => m.key).toList();
}