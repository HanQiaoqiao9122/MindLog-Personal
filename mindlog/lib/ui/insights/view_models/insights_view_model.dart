import 'package:flutter/material.dart';
import 'package:mindlog/data/repositories/insights_repository.dart';

import '../../../data/model/diary_entry.dart';
import '../../../data/model/insight_snapshot.dart';
import '../../../data/model/monthly_insight.dart';
import '../../../data/repositories/diary_repository.dart';
import '../../core/models/mood.dart';

enum InsightsTab { weekly, monthly }

class WeeklyEmotionPoint {
  final DateTime date;
  final String dayLabel;
  final String dateLabel;
  final String? emoji;
  final double? level;

  const WeeklyEmotionPoint({
    required this.date,
    required this.dayLabel,
    required this.dateLabel,
    this.emoji,
    this.level,
  });

  bool get hasData => emoji != null && level != null;
}

class WeeklyHighlightChip {
  final String emoji;
  final String label;

  const WeeklyHighlightChip({
    required this.emoji,
    required this.label,
  });
}

class InsightItem {
  final IconData icon;
  final String text;

  const InsightItem({
    required this.icon,
    required this.text,
  });
}

class SuggestionItem {
  final int index;
  final String text;

  const SuggestionItem({
    required this.index,
    required this.text,
  });
}

class MonthlyInsightItem {
  final String monthKey;
  final String monthTitle;
  final String emoji;
  final int entryCount;
  final int sentimentPercent;
  final bool isLatest;

  const MonthlyInsightItem({
    required this.monthKey,
    required this.monthTitle,
    required this.emoji,
    required this.entryCount,
    required this.sentimentPercent,
    this.isLatest = false,
  });
}

class MonthlyOverviewStat {
  final String value;
  final String label;

  const MonthlyOverviewStat({
    required this.value,
    required this.label,
  });
}

class MonthlyEmotionStat {
  final String emoji;
  final int count;

  const MonthlyEmotionStat({
    required this.emoji,
    required this.count,
  });
}

class MonthlyHighlightMoment {
  final String emoji;
  final String title;
  final String dateLabel;
  final String description;

  const MonthlyHighlightMoment({
    required this.emoji,
    required this.title,
    required this.dateLabel,
    required this.description,
  });
}

class MonthlyDeepReflection {
  final String dateLabel;
  final String quote;

  const MonthlyDeepReflection({
    required this.dateLabel,
    required this.quote,
  });
}

class MonthlyTopicItem {
  final String tag;
  final int count;

  const MonthlyTopicItem({
    required this.tag,
    required this.count,
  });
}

class MonthlyDetailData {
  final String monthTitle;
  final String reportSubtitle;
  final String overviewTitle;
  final String overviewSummary;
  final List<MonthlyOverviewStat> overviewStats;
  final List<MonthlyEmotionStat> emotions;
  final List<MonthlyHighlightMoment> highlights;
  final List<MonthlyDeepReflection> reflections;
  final List<MonthlyTopicItem> topics;
  final String aiInsightTitle;
  final String aiInsightBody;

  const MonthlyDetailData({
    required this.monthTitle,
    required this.reportSubtitle,
    required this.overviewTitle,
    required this.overviewSummary,
    required this.overviewStats,
    required this.emotions,
    required this.highlights,
    required this.reflections,
    required this.topics,
    required this.aiInsightTitle,
    required this.aiInsightBody,
  });
}

class InsightsViewModel extends ChangeNotifier {
  final IDiaryRepository _diaryRepository;
  final InsightsRepository _insightsRepository;

  InsightsViewModel({
    required IDiaryRepository diaryRepository,
    required InsightsRepository insightsRepository,
  })  : _diaryRepository = diaryRepository,
        _insightsRepository = insightsRepository;

  InsightsTab _selectedTab = InsightsTab.weekly;

  bool _isLoading = false;
  bool _isInitialized = false;
  String? _errorMessage;

  int _totalEntries = 0;
  int _recentEntries = 0;
  List<WeeklyEmotionPoint> _weeklyEmotionPoints = const [];

  InsightSnapshot? _weeklySnapshot;
  MonthlyInsight? _monthlySnapshot;

  VoidCallback? _entriesListener;
  VoidCallback? _weeklyListener;
  VoidCallback? _monthlyListener;

  InsightsTab get selectedTab => _selectedTab;
  bool get isWeekly => _selectedTab == InsightsTab.weekly;
  bool get isMonthly => _selectedTab == InsightsTab.monthly;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  int get totalEntries => _totalEntries;
  int get recentEntries => _recentEntries;
  List<WeeklyEmotionPoint> get weeklyEmotionPoints => _weeklyEmotionPoints;

  InsightSnapshot? get weeklySnapshot => _weeklySnapshot;
  MonthlyInsight? get monthlySnapshot => _monthlySnapshot;

  String get title => 'Insights';
  String get subtitle => 'Your reflection journey analyzed';

  Future<void> init() async {
    if (_isInitialized) return;
    _isInitialized = true;

    _isLoading = true;
    notifyListeners();

    _entriesListener = () {
      final diaryEntries = _diaryRepository.entriesNotifier.value;
      _applyEntries(diaryEntries);
      notifyListeners();
    };

    _weeklyListener = () {
      _weeklySnapshot = _insightsRepository.weeklyNotifier.value;
      _applyWeeklySnapshot(_weeklySnapshot);
      notifyListeners();
    };

    _monthlyListener = () {
      _monthlySnapshot = _insightsRepository.monthlyNotifier.value;
      notifyListeners();
    };

    _diaryRepository.entriesNotifier.addListener(_entriesListener!);
    _insightsRepository.weeklyNotifier.addListener(_weeklyListener!);
    _insightsRepository.monthlyNotifier.addListener(_monthlyListener!);

    try {
      final entries = await _diaryRepository.fetchEntries();
      _applyEntries(entries);

      await _insightsRepository.loadAll();

      _weeklySnapshot = _insightsRepository.weeklyNotifier.value;
      _monthlySnapshot = _insightsRepository.monthlyNotifier.value;

      _applyWeeklySnapshot(_weeklySnapshot);
    } catch (e, st) {
      debugPrint('Insights init error: $e');
      debugPrintStack(stackTrace: st);
      _errorMessage = 'Failed to load insights.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> refreshAll() async {
    try {
      _errorMessage = null;
      _isLoading = true;
      notifyListeners();

      final entries = await _diaryRepository.fetchEntries();
      _applyEntries(entries);

      await _insightsRepository.loadAll();

      _weeklySnapshot = _insightsRepository.weeklyNotifier.value;
      _monthlySnapshot = _insightsRepository.monthlyNotifier.value;

      _applyWeeklySnapshot(_weeklySnapshot);
    } catch (e, st) {
      debugPrint('Insights refresh error: $e');
      debugPrintStack(stackTrace: st);
      _errorMessage = 'Failed to refresh insights.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void _applyEntries(List<DiaryEntry> entries) {
    if (_weeklySnapshot == null) {
      _recentEntries = _countRecentEntriesFromEntries(entries);
      _weeklyEmotionPoints = _buildWeeklyEmotionPointsFromEntries(entries);
    }

    debugPrint('recentEntries = $_recentEntries');
    debugPrint('weekly points length = ${_weeklyEmotionPoints.length}');
    for (final p in _weeklyEmotionPoints) {
      debugPrint(
        'point -> ${p.dayLabel} ${p.dateLabel}, emoji=${p.emoji}, level=${p.level}',
      );
    }
  }

  void _applyWeeklySnapshot(InsightSnapshot? snapshot) {
    if (snapshot == null) return;

    _totalEntries = snapshot.totalEntries ?? 0;
    _recentEntries = snapshot.last7DaysCount ?? 0;
    _weeklyEmotionPoints = _buildWeeklyEmotionPointsFromSnapshot(snapshot);
  }

  void switchTab(InsightsTab tab) {
    if (_selectedTab == tab) return;
    _selectedTab = tab;
    notifyListeners();
  }

  int _countRecentEntriesFromEntries(List<DiaryEntry> entries) {
    final endDay = _dateOnly(DateTime.now().subtract(const Duration(days: 1)));
    final startDay = _shiftDate(endDay, -6);

    return entries.where((entry) {
      final d = _dateOnly(entry.entryDate);
      return !d.isBefore(startDay) && !d.isAfter(endDay);
    }).length;
  }

  List<WeeklyEmotionPoint> _buildWeeklyEmotionPointsFromEntries(
    List<DiaryEntry> entries,
  ) {
    final endDay = _dateOnly(DateTime.now().subtract(const Duration(days: 1)));
    final startDay = _shiftDate(endDay, -6);

    final Map<DateTime, DiaryEntry> entryByDay = {
      for (final entry in entries) _dateOnly(entry.entryDate): entry,
    };

    final List<WeeklyEmotionPoint> result = [];

    for (int i = 0; i < 7; i++) {
      final day = _shiftDate(startDay, i);
      final entry = entryByDay[day];
      final storedValue = entry?.emoji.trim();

      if (entry == null || storedValue == null || storedValue.isEmpty) {
        result.add(
          WeeklyEmotionPoint(
            date: day,
            dayLabel: _dayLabel(day),
            dateLabel: '${day.day}',
            emoji: null,
            level: null,
          ),
        );
        continue;
      }

      final mood = MoodX.fromStoredValue(storedValue);

      result.add(
        WeeklyEmotionPoint(
          date: day,
          dayLabel: _dayLabel(day),
          dateLabel: '${day.day}',
          emoji: mood.emoji,
          level: mood.weight,
        ),
      );
    }

    return result;
  }

  List<WeeklyEmotionPoint> _buildWeeklyEmotionPointsFromSnapshot(
    InsightSnapshot snapshot,
  ) {
    final endDay = _dateOnly(DateTime.now().subtract(const Duration(days: 1)));
    final startDay = _shiftDate(endDay, -6);

    final emotionByDay = <DateTime, EmotionPoint>{};

    for (final item in snapshot.last7DaysEmotions) {
      final d = item.date;
      if (d == null) continue;
      emotionByDay[_dateOnly(d)] = item;
    }

    final List<WeeklyEmotionPoint> result = [];

    for (int i = 0; i < 7; i++) {
      final day = _shiftDate(startDay, i);
      final emotion = emotionByDay[day];

      final storedValue =
          emotion?.moodCode?.trim().isNotEmpty == true
              ? emotion!.moodCode!.trim()
              : emotion?.emoji?.trim();

      if (storedValue == null || storedValue.isEmpty) {
        result.add(
          WeeklyEmotionPoint(
            date: day,
            dayLabel: _dayLabel(day),
            dateLabel: '${day.day}',
            emoji: null,
            level: null,
          ),
        );
        continue;
      }

      final mood = MoodX.fromStoredValue(storedValue);

      result.add(
        WeeklyEmotionPoint(
          date: day,
          dayLabel: _dayLabel(day),
          dateLabel: '${day.day}',
          emoji: mood.emoji,
          level: mood.weight,
        ),
      );
    }

    return result;
  }

  DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  DateTime _shiftDate(DateTime base, int days) {
    return DateTime(base.year, base.month, base.day + days);
  }

  String _dayLabel(DateTime d) {
    switch (d.weekday) {
      case DateTime.monday:
        return 'M';
      case DateTime.tuesday:
        return 'T';
      case DateTime.wednesday:
        return 'W';
      case DateTime.thursday:
        return 'T';
      case DateTime.friday:
        return 'F';
      case DateTime.saturday:
        return 'S';
      case DateTime.sunday:
        return 'S';
      default:
        return '';
    }
  }

  String get weeklyTrendTitle => '1-WEEK EMOTION TREND';

  String get weeklyTrendSummary => _weeklySnapshot?.overallMoodWord ?? '';

  String get overallMoodTitle => 'Overall Mood';

  String get overallMoodDescription =>
      (_weeklySnapshot?.overallMoodWord ?? '') +
      ' - ' +
      (_weeklySnapshot?.overallMoodText ?? '');

  String get weeklyHighlightTitle => '7-DAY HIGHLIGHT';
  String get weeklyHighlightLabel => 'BEST PERIOD';

  String get weeklyHighlightDateRange {
    final pointsWithEmoji = _weeklyEmotionPoints
        .where((p) => p.emoji != null && p.emoji!.isNotEmpty)
        .toList();

    if (pointsWithEmoji.isEmpty) return '';

    return '${_formatMonthDay(pointsWithEmoji.first.date)} – ${_formatMonthDay(pointsWithEmoji.last.date)}';
  }

  String get weeklyHighlightDescription {
    final text = _weeklySnapshot?.bestPeriodSummary?.trim();
    if (text != null && text.isNotEmpty) return text;
    return 'This section shows the emoji and date from your weekly emotion trend.';
  }

  List<WeeklyHighlightChip> get weeklyHighlightChips {
    return _weeklyEmotionPoints
        .where((point) => point.emoji != null && point.emoji!.isNotEmpty)
        .map(
          (point) => WeeklyHighlightChip(
            emoji: point.emoji!,
            label: _formatMonthDay(point.date),
          ),
        )
        .toList();
  }

  String get keyInsightsTitle => 'KEY INSIGHTS';

  List<InsightItem> get insightItems {
    final raw = _weeklySnapshot?.keyInsights ?? const <String>[];

    if (raw.isEmpty) {
      return const [
        InsightItem(
          icon: Icons.favorite_border_rounded,
          text:
              'Your entries show a strong pattern of growth mindset, especially when facing challenges.',
        ),
        InsightItem(
          icon: Icons.trending_up_rounded,
          text:
              'You tend to reflect more during weekday evenings, which aligns with better emotional processing.',
        ),
        InsightItem(
          icon: Icons.auto_awesome_outlined,
          text:
              'Walking and nature activities consistently correlate with improved mood in your reflections.',
        ),
      ];
    }

    return List<InsightItem>.generate(
      raw.length,
      (index) => InsightItem(
        icon: _insightIconByIndex(index),
        text: raw[index],
      ),
    );
  }

  String get suggestionsTitle => 'AI SUGGESTIONS';

  List<SuggestionItem> get suggestionItems {
    final raw = _weeklySnapshot?.aiSuggestions ?? const <String>[];

    if (raw.isEmpty) {
      return const [
        SuggestionItem(
          index: 1,
          text:
              'Consider scheduling regular nature walks to maintain emotional balance.',
        ),
        SuggestionItem(
          index: 2,
          text:
              'Continue your evening reflection practice — it\'s working well for you.',
        ),
        SuggestionItem(
          index: 3,
          text:
              'When feeling stuck, try taking a short break or changing your environment.',
        ),
      ];
    }

    return List<SuggestionItem>.generate(
      raw.length,
      (index) => SuggestionItem(
        index: index + 1,
        text: raw[index],
      ),
    );
  }

  String get monthlyTitle => 'MONTHLY TIMELINE';

  String get monthlyDescription =>
      'Explore your monthly reflection reports. Each month shows your emotional journey and key insights.';

  List<MonthlyInsightItem> get monthlyItems {
    final monthly = _monthlySnapshot;
    if (monthly == null) return const [];

    return [
      MonthlyInsightItem(
        monthKey: _monthKey(monthly.monthYear),
        monthTitle: _formatMonthYear(monthly.monthYear),
        emoji: _monthlyLeadingMood(monthly).emoji,
        entryCount: monthly.totalEntries,
        sentimentPercent: _sentimentPercent(monthly.avgSentiment),
        isLatest: true,
      ),
    ];
  }

  MonthlyDetailData monthlyDetailFor(MonthlyInsightItem item) {
    final monthly = _monthlySnapshot;

    if (monthly == null) {
      return MonthlyDetailData(
        monthTitle: item.monthTitle,
        reportSubtitle: 'Monthly Reflection Report',
        overviewTitle: 'MONTHLY OVERVIEW',
        overviewSummary: 'No monthly insight available yet',
        overviewStats: const [
          MonthlyOverviewStat(value: '0', label: 'Entries'),
          MonthlyOverviewStat(value: '0%', label: 'Avg.\nSentiment'),
          MonthlyOverviewStat(value: '0', label: 'Emotions'),
        ],
        emotions: const [],
        highlights: const [],
        reflections: const [],
        topics: const [],
        aiInsightTitle: 'MONTHLY PATTERNS',
        aiInsightBody: 'No monthly patterns available yet.',
      );
    }

    final overviewSummary = _monthlyOverviewSummary(monthly);
    final emotions = _buildMonthlyEmotionStats(monthly);
    final highlights = _buildMonthlyHighlights(monthly);
    final reflections = _buildMonthlyReflections(monthly);
    final topics = _buildMonthlyTopics(monthly);

    return MonthlyDetailData(
      monthTitle: _formatMonthYear(monthly.monthYear),
      reportSubtitle: 'Monthly Reflection Report',
      overviewTitle: 'MONTHLY OVERVIEW',
      overviewSummary: overviewSummary,
      overviewStats: [
        MonthlyOverviewStat(
          value: '${monthly.totalEntries}',
          label: 'Entries',
        ),
        MonthlyOverviewStat(
          value: '${_sentimentPercent(monthly.avgSentiment)}%',
          label: 'Avg.\nSentiment',
        ),
        MonthlyOverviewStat(
          value: '${monthly.uniqueEmotionCount}',
          label: 'Emotions',
        ),
      ],
      emotions: emotions,
      highlights: highlights,
      reflections: reflections,
      topics: topics,
      aiInsightTitle: 'MONTHLY PATTERNS',
      aiInsightBody:
          (monthly.monthlyPatterns?.trim().isNotEmpty ?? false)
              ? monthly.monthlyPatterns!.trim()
              : 'No monthly patterns available yet.',
    );
  }

  List<MonthlyEmotionStat> _buildMonthlyEmotionStats(MonthlyInsight monthly) {
    return monthly.frequentEmotions
        .where((e) => e.count > 0)
        .map((e) {
          final mood = MoodX.fromStoredValue(e.emoji);
          return MonthlyEmotionStat(
            emoji: mood.emoji,
            count: e.count,
          );
        })
        .toList();
  }

  List<MonthlyHighlightMoment> _buildMonthlyHighlights(MonthlyInsight monthly) {
    if (monthly.highlights.isNotEmpty) {
      return monthly.highlights.map((e) {
        final map = Map<String, dynamic>.from(e);

        final rawMood =
            (map['emoji'] ?? map['mood'] ?? map['emotion'] ?? '').toString();

        final title = (map['title'] ??
                map['heading'] ??
                map['label'] ??
                map['summary'] ??
                'Highlight')
            .toString();

        final dateLabel = _stringOrEmpty(
          map['date_label'] ?? map['date'] ?? map['day'],
        );

        final description = (map['description'] ??
                map['content'] ??
                map['text'] ??
                map['detail'] ??
                '')
            .toString();

        final mood = rawMood.trim().isEmpty
            ? null
            : MoodX.fromStoredValue(rawMood);

        return MonthlyHighlightMoment(
          emoji: mood?.emoji ?? '✨',
          title: title,
          dateLabel: dateLabel,
          description: description,
        );
      }).toList();
    }

    if (monthly.topEvents.isNotEmpty) {
      return monthly.topEvents.map((e) {
        return MonthlyHighlightMoment(
          emoji: _monthlyLeadingMood(monthly).emoji,
          title: e.eventDescription.isEmpty ? 'Key Topic' : e.eventDescription,
          dateLabel: '',
          description:
              'Mentioned ${e.count} time${e.count == 1 ? '' : 's'} this month.',
        );
      }).toList();
    }

    return const [];
  }

  List<MonthlyDeepReflection> _buildMonthlyReflections(MonthlyInsight monthly) {
    return monthly.deepReflections.map((e) {
      final map = Map<String, dynamic>.from(e);

      final dateLabel =
          (map['date_label'] ?? map['title'] ?? map['date'] ?? 'Reflection')
              .toString();

      final quote = (map['quote'] ?? map['content'] ?? map['text'] ?? '')
          .toString();

      return MonthlyDeepReflection(
        dateLabel: dateLabel,
        quote: quote,
      );
    }).toList();
  }

  List<MonthlyTopicItem> _buildMonthlyTopics(MonthlyInsight monthly) {
    return monthly.topEvents
        .where((e) => e.eventDescription.trim().isNotEmpty)
        .map(
          (e) => MonthlyTopicItem(
            tag: _topicTag(e.eventDescription),
            count: e.count,
          ),
        )
        .toList();
  }

  String _monthlyOverviewSummary(MonthlyInsight monthly) {
    if (monthly.frequentEmotions.isNotEmpty) {
      final topMood = MoodX.fromStoredValue(monthly.frequentEmotions.first.emoji);
      return _overviewLabelFromMood(topMood);
    }

    if (monthly.monthlyPatterns?.trim().isNotEmpty ?? false) {
      return monthly.monthlyPatterns!.trim();
    }

    return 'Your monthly reflection summary';
  }

  Mood _monthlyLeadingMood(MonthlyInsight monthly) {
    if (monthly.frequentEmotions.isEmpty) return Mood.good;
    return MoodX.fromStoredValue(monthly.frequentEmotions.first.emoji);
  }

  String _overviewLabelFromMood(Mood mood) {
    switch (mood) {
      case Mood.happy:
        return 'Mostly Happy';
      case Mood.good:
        return 'Generally Positive';
      case Mood.neutral:
        return 'Emotionally Steady';
      case Mood.sad:
        return 'A Bit Low';
      case Mood.distressed:
        return 'Somewhat Overwhelmed';
      case Mood.angry:
        return 'Tense & Frustrated';
      case Mood.tired:
        return 'Low Energy';
    }
  }

  int _sentimentPercent(double value) {
    if (value <= 1.0) {
      return (value * 100).round();
    }
    return value.round();
  }

  String _topicTag(String text) {
    final cleaned = text.trim();
    if (cleaned.isEmpty) return '#Topic';

    if (cleaned.startsWith('#')) return cleaned;
    return '#${cleaned.replaceAll(' ', '')}';
  }

  String _stringOrEmpty(dynamic value) {
    if (value == null) return '';
    return value.toString();
  }

  IconData _insightIconByIndex(int index) {
    const icons = [
      Icons.favorite_border_rounded,
      Icons.trending_up_rounded,
      Icons.auto_awesome_outlined,
      Icons.lightbulb_outline_rounded,
      Icons.self_improvement_rounded,
      Icons.psychology_alt_outlined,
    ];
    return icons[index % icons.length];
  }

  String _formatMonthDay(DateTime d) {
    const months = [
      '',
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${months[d.month]} ${d.day}';
  }

  String _formatMonthYear(DateTime d) {
    const months = [
      '',
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    return '${months[d.month]} ${d.year}';
  }

  String _monthKey(DateTime d) {
    final month = d.month.toString().padLeft(2, '0');
    return '${d.year}-$month';
  }

  @override
  void dispose() {
    if (_entriesListener != null) {
      _diaryRepository.entriesNotifier.removeListener(_entriesListener!);
    }
    if (_weeklyListener != null) {
      _insightsRepository.weeklyNotifier.removeListener(_weeklyListener!);
    }
    if (_monthlyListener != null) {
      _insightsRepository.monthlyNotifier.removeListener(_monthlyListener!);
    }
    super.dispose();
  }
}