import 'package:flutter/material.dart';
import 'package:mindlog/data/repositories/insights_repository.dart';

import '../../../data/model/insight_snapshot.dart';
import '../../../data/model/monthly_insight.dart';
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
  final InsightsRepository _insightsRepository;

  InsightsViewModel({
    required InsightsRepository insightsRepository,
  }) : _insightsRepository = insightsRepository;

  InsightsTab _selectedTab = InsightsTab.weekly;

  bool _isLoading = false;
  bool _isInitialized = false;
  String? _errorMessage;

  int _totalEntries = 0;
  int _recentEntries = 0;
  List<WeeklyEmotionPoint> _weeklyEmotionPoints = const [];

  InsightSnapshot? _weeklySnapshot;
  MonthlyInsight? _monthlySnapshot;
  List<MonthlyInsight> _monthlySnapshots = const [];

  VoidCallback? _weeklyListener;
  VoidCallback? _monthlyListener;
  VoidCallback? _monthlyListListener;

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
  List<MonthlyInsight> get monthlySnapshots => _monthlySnapshots;

  String get title => 'Insights';
  String get subtitle => 'Your reflection journey analyzed';

  Future<void> init() async {
    if (_isInitialized) return;
    _isInitialized = true;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    _weeklyListener = () {
      _weeklySnapshot = _insightsRepository.weeklyNotifier.value;
      _applyWeeklySnapshot(_weeklySnapshot);
      notifyListeners();
    };

    _monthlyListener = () {
      _monthlySnapshot = _insightsRepository.monthlyNotifier.value;
      notifyListeners();
    };

    _monthlyListListener = () {
      _monthlySnapshots = List<MonthlyInsight>.from(
        _insightsRepository.monthlyListNotifier.value,
      )..sort((a, b) => b.monthYear.compareTo(a.monthYear));
      notifyListeners();
    };

    _insightsRepository.weeklyNotifier.addListener(_weeklyListener!);
    _insightsRepository.monthlyNotifier.addListener(_monthlyListener!);
    _insightsRepository.monthlyListNotifier.addListener(_monthlyListListener!);

    try {
      await _insightsRepository.loadAll();

      _weeklySnapshot = _insightsRepository.weeklyNotifier.value;
      _monthlySnapshot = _insightsRepository.monthlyNotifier.value;
      _monthlySnapshots = List<MonthlyInsight>.from(
        _insightsRepository.monthlyListNotifier.value,
      )..sort((a, b) => b.monthYear.compareTo(a.monthYear));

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

      await _insightsRepository.loadAll();

      _weeklySnapshot = _insightsRepository.weeklyNotifier.value;
      _monthlySnapshot = _insightsRepository.monthlyNotifier.value;
      _monthlySnapshots = List<MonthlyInsight>.from(
        _insightsRepository.monthlyListNotifier.value,
      )..sort((a, b) => b.monthYear.compareTo(a.monthYear));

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

  void _applyWeeklySnapshot(InsightSnapshot? snapshot) {
    if (snapshot == null) {
      _totalEntries = 0;
      _recentEntries = 0;
      _weeklyEmotionPoints = const [];
      return;
    }

    _totalEntries = snapshot.totalEntries ?? 0;
    _recentEntries = snapshot.last7DaysCount ?? 0;
    _weeklyEmotionPoints = _buildWeeklyEmotionPointsFromSnapshot(snapshot);
  }

  void switchTab(InsightsTab tab) {
    if (_selectedTab == tab) return;
    _selectedTab = tab;
    notifyListeners();
  }

  List<WeeklyEmotionPoint> _buildWeeklyEmotionPointsFromSnapshot(
    InsightSnapshot snapshot,
  ) {
    final points = snapshot.last7DaysEmotions;
    print("===============${points.length}============");
    final result = <WeeklyEmotionPoint>[];

    for (final item in points) {
      final date = item.date;
      if (date == null) continue;

      final day = _dateOnly(date);

      final rawValue = (item.moodCode?.trim().isNotEmpty == true)
          ? item.moodCode!.trim()
          : (item.emoji?.trim() ?? '');

      if (rawValue.isEmpty) {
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

      final mood = MoodX.fromStoredValue(rawValue);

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

    result.sort((a, b) => a.date.compareTo(b.date));
    return result;
  }

  DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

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

  String get overallMoodDescription {
    final word = _weeklySnapshot?.overallMoodWord?.trim() ?? '';
    final text = _weeklySnapshot?.overallMoodText?.trim() ?? '';

    if (word.isEmpty && text.isEmpty) return '';
    if (word.isEmpty) return text;
    if (text.isEmpty) return word;
    return '$word - $text';
  }

  String get weeklyHighlightTitle => '7-DAY HIGHLIGHT';
  String get weeklyHighlightLabel => 'BEST PERIOD';

  String get weeklyHighlightDateRange {
    final snapshot = _weeklySnapshot;

    if (snapshot?.startDate != null && snapshot?.endDate != null) {
      return '${_formatMonthDay(snapshot!.startDate!)} – ${_formatMonthDay(snapshot.endDate!)}';
    }

    final pointsWithEmoji = _weeklyEmotionPoints
        .where((p) => p.emoji != null && p.emoji!.isNotEmpty)
        .toList();

    if (pointsWithEmoji.isEmpty) return '';

    return '${_formatMonthDay(pointsWithEmoji.first.date)} – ${_formatMonthDay(pointsWithEmoji.last.date)}';
  }

  String get weeklyHighlightDescription {
    final text = _weeklySnapshot?.bestPeriodSummary?.trim();
    if (text != null && text.isNotEmpty) return text;
    return 'This section shows the strongest emotional period in your last 7 days.';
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
          text: 'No weekly insights available yet.',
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
          text: 'No suggestions available yet.',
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
    if (_monthlySnapshots.isEmpty) return const [];

    return List<MonthlyInsightItem>.generate(_monthlySnapshots.length, (index) {
      final monthly = _monthlySnapshots[index];
      return MonthlyInsightItem(
        monthKey: _monthKey(monthly.monthYear),
        monthTitle: _formatMonthYear(monthly.monthYear),
        emoji: _monthlyLeadingMood(monthly).emoji,
        entryCount: monthly.totalEntries,
        sentimentPercent: _sentimentPercent(monthly.avgSentiment),
        isLatest: index == 0,
      );
    });
  }

  MonthlyInsight? _findMonthlyInsightByItem(MonthlyInsightItem item) {
    try {
      return _monthlySnapshots.firstWhere(
        (m) => _monthKey(m.monthYear) == item.monthKey,
      );
    } catch (_) {
      return null;
    }
  }

  MonthlyDetailData monthlyDetailFor(MonthlyInsightItem item) {
    final monthly = _findMonthlyInsightByItem(item);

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

        final dateLabel = _normalizeDateLabel(
          map['date_label'] ?? map['date'] ?? map['day'],
        );

        final description = (map['summary'] ??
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
          title: e.topic.trim().isEmpty ? 'Key Topic' : e.topic,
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

      final dateLabel = _normalizeDateLabel(
        map['date_label'] ?? map['title'] ?? map['date'] ?? 'Reflection',
      );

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
        .where((e) => e.topic.trim().isNotEmpty)
        .map(
          (e) => MonthlyTopicItem(
            tag: _topicTag(e.topic),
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

  String _normalizeDateLabel(dynamic value) {
    if (value == null) return '';

    if (value is DateTime) {
      return _formatMonthDay(value);
    }

    final text = value.toString().trim();
    if (text.isEmpty) return '';

    final parsed = DateTime.tryParse(text);
    if (parsed != null) {
      return _formatMonthDay(parsed);
    }

    return text;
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
    if (_weeklyListener != null) {
      _insightsRepository.weeklyNotifier.removeListener(_weeklyListener!);
    }
    if (_monthlyListener != null) {
      _insightsRepository.monthlyNotifier.removeListener(_monthlyListener!);
    }
    if (_monthlyListListener != null) {
      _insightsRepository.monthlyListNotifier.removeListener(_monthlyListListener!);
    }
    super.dispose();
  }
}