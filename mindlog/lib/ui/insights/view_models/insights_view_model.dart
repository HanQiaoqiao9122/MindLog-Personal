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
    _totalEntries = entries.length;
    _recentEntries = _countRecentEntries(entries);
    _weeklyEmotionPoints = _buildWeeklyEmotionPoints(entries);

    debugPrint('recentEntries = $_recentEntries');
    debugPrint('weekly points length = ${_weeklyEmotionPoints.length}');
    for (final p in _weeklyEmotionPoints) {
      debugPrint(
        'point -> ${p.dayLabel} ${p.dateLabel}, emoji=${p.emoji}, level=${p.level}',
      );
    }
  }

  void switchTab(InsightsTab tab) {
    if (_selectedTab == tab) return;
    _selectedTab = tab;
    notifyListeners();
  }

  int _countRecentEntries(List<DiaryEntry> entries) {
    final today = _dateOnly(DateTime.now());
    final startDay = _shiftDate(today, -6);

    return entries.where((entry) {
      final d = _dateOnly(entry.entryDate);
      return !d.isBefore(startDay) && !d.isAfter(today);
    }).length;
  }

  List<WeeklyEmotionPoint> _buildWeeklyEmotionPoints(List<DiaryEntry> entries) {
    final today = _dateOnly(DateTime.now());
    final startDay = _shiftDate(today, -6);

    final Map<DateTime, DiaryEntry> entryByDay = {
      for (final entry in entries) _dateOnly(entry.entryDate): entry,
    };

    final List<WeeklyEmotionPoint> result = [];

    for (int i = 0; i < 7; i++) {
      final day = _shiftDate(startDay, i);
      final entry = entryByDay[day];

      debugPrint('date: $day');
      debugPrint('emoji raw: ${entry?.emoji}');

      final emojiKey = entry?.emoji.trim();

      if (entry == null || emojiKey == null || emojiKey.isEmpty) {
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

      final mood = MoodX.fromKey(emojiKey);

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
    if (monthly == null) {
      return const [
        MonthlyInsightItem(
          monthKey: '2026-02',
          monthTitle: 'February 2026',
          emoji: '🤩',
          entryCount: 5,
          sentimentPercent: 10,
          isLatest: true,
        ),
        MonthlyInsightItem(
          monthKey: '2026-01',
          monthTitle: 'January 2026',
          emoji: '😳',
          entryCount: 2,
          sentimentPercent: 28,
        ),
        MonthlyInsightItem(
          monthKey: '2025-12',
          monthTitle: 'December 2025',
          emoji: '😊',
          entryCount: 1,
          sentimentPercent: 60,
        ),
      ];
    }

    // 后面接真实 monthlySnapshot 时，在这里映射成 MonthlyInsightItem
    debugPrint('monthly snapshot loaded: $monthly');
    return const [
      MonthlyInsightItem(
        monthKey: '2026-02',
        monthTitle: 'February 2026',
        emoji: '🤩',
        entryCount: 5,
        sentimentPercent: 10,
        isLatest: true,
      ),
      MonthlyInsightItem(
        monthKey: '2026-01',
        monthTitle: 'January 2026',
        emoji: '😳',
        entryCount: 2,
        sentimentPercent: 28,
      ),
      MonthlyInsightItem(
        monthKey: '2025-12',
        monthTitle: 'December 2025',
        emoji: '😊',
        entryCount: 1,
        sentimentPercent: 60,
      ),
    ];
  }

  MonthlyDetailData monthlyDetailFor(MonthlyInsightItem item) {
    switch (item.monthKey) {
      case '2026-02':
        return MonthlyDetailData(
          monthTitle: 'February 2026',
          reportSubtitle: 'Monthly Reflection Report',
          overviewTitle: 'MONTHLY OVERVIEW',
          overviewSummary: 'Emotionally Balanced',
          overviewStats: const [
            MonthlyOverviewStat(value: '5', label: 'Entries'),
            MonthlyOverviewStat(value: '10%', label: 'Avg.\nSentiment'),
            MonthlyOverviewStat(value: '5', label: 'Emotions'),
          ],
          emotions: const [
            MonthlyEmotionStat(emoji: '🤩', count: 1),
            MonthlyEmotionStat(emoji: '😊', count: 1),
            MonthlyEmotionStat(emoji: '😌', count: 1),
            MonthlyEmotionStat(emoji: '😳', count: 1),
            MonthlyEmotionStat(emoji: '😰', count: 1),
          ],
          highlights: const [
            MonthlyHighlightMoment(
              emoji: '🤩',
              title: 'Celebration & Career Milestone',
              dateLabel: 'Mar 5',
              description:
                  'Got promoted today! The whole team celebrated and I feel incredibly grateful and excited about this new chapter.',
            ),
            MonthlyHighlightMoment(
              emoji: '😊',
              title: 'Productive Energy Day',
              dateLabel: 'Mar 4',
              description:
                  'Started the day with an intense workout. The endorphins carried me through a super productive workday.',
            ),
            MonthlyHighlightMoment(
              emoji: '😌',
              title: 'Steady & Calm',
              dateLabel: 'Mar 3',
              description:
                  'A quiet, ordinary day. Sometimes these peaceful moments are exactly what I need.',
            ),
          ],
          reflections: const [
            MonthlyDeepReflection(
              dateLabel: 'Mar 4',
              quote: '"Physical activity really boosts your mental clarity."',
            ),
            MonthlyDeepReflection(
              dateLabel: 'Mar 2',
              quote:
                  '"Relationships require vulnerability and honesty, even when it is hard."',
            ),
            MonthlyDeepReflection(
              dateLabel: 'Mar 1',
              quote:
                  '"Remember to ask for help when you need it. You cannot do everything alone."',
            ),
          ],
          topics: const [
            MonthlyTopicItem(tag: '#Career', count: 1),
            MonthlyTopicItem(tag: '#Celebration', count: 1),
            MonthlyTopicItem(tag: '#Fitness', count: 1),
            MonthlyTopicItem(tag: '#Productivity', count: 1),
            MonthlyTopicItem(tag: '#DailyMoments', count: 1),
          ],
          aiInsightTitle: 'MONTHLY PATTERNS',
          aiInsightBody:
              'This month showed a strong emphasis on #Career, appearing in 1 entries. Your reflections indicate increasing self-awareness and emotional processing.',
        );

      case '2026-01':
        return MonthlyDetailData(
          monthTitle: item.monthTitle,
          reportSubtitle: 'Monthly Reflection Report',
          overviewTitle: 'MONTHLY OVERVIEW',
          overviewSummary: 'Reflective & Recovering',
          overviewStats: [
            MonthlyOverviewStat(value: '${item.entryCount}', label: 'Entries'),
            MonthlyOverviewStat(
              value: '${item.sentimentPercent}%',
              label: 'Avg.\nSentiment',
            ),
            const MonthlyOverviewStat(value: '2', label: 'Emotions'),
          ],
          emotions: const [
            MonthlyEmotionStat(emoji: '😳', count: 1),
            MonthlyEmotionStat(emoji: '😌', count: 1),
          ],
          highlights: const [
            MonthlyHighlightMoment(
              emoji: '😳',
              title: 'Unexpected Pressure',
              dateLabel: 'Jan 18',
              description:
                  'A lot happened at once and it felt overwhelming, but writing it down helped organize the stress.',
            ),
            MonthlyHighlightMoment(
              emoji: '😌',
              title: 'Quiet Recovery',
              dateLabel: 'Jan 21',
              description:
                  'A slower day helped reset your rhythm and gave you room to breathe.',
            ),
          ],
          reflections: const [
            MonthlyDeepReflection(
              dateLabel: 'Jan 21',
              quote: '"Rest is not wasted time."',
            ),
          ],
          topics: const [
            MonthlyTopicItem(tag: '#Stress', count: 1),
            MonthlyTopicItem(tag: '#Recovery', count: 1),
          ],
          aiInsightTitle: 'MONTHLY PATTERNS',
          aiInsightBody:
              'Your January reflections suggest a pattern of processing pressure first, then gradually moving toward emotional recovery.',
        );

      case '2025-12':
      default:
        return MonthlyDetailData(
          monthTitle: item.monthTitle,
          reportSubtitle: 'Monthly Reflection Report',
          overviewTitle: 'MONTHLY OVERVIEW',
          overviewSummary: 'Warm & Positive',
          overviewStats: [
            MonthlyOverviewStat(value: '${item.entryCount}', label: 'Entries'),
            MonthlyOverviewStat(
              value: '${item.sentimentPercent}%',
              label: 'Avg.\nSentiment',
            ),
            const MonthlyOverviewStat(value: '1', label: 'Emotions'),
          ],
          emotions: const [
            MonthlyEmotionStat(emoji: '😊', count: 1),
          ],
          highlights: const [
            MonthlyHighlightMoment(
              emoji: '😊',
              title: 'Small Joys',
              dateLabel: 'Dec 22',
              description:
                  'A simple but meaningful day that left you feeling grounded and content.',
            ),
          ],
          reflections: const [
            MonthlyDeepReflection(
              dateLabel: 'Dec 22',
              quote: '"Peace can come from very ordinary moments."',
            ),
          ],
          topics: const [
            MonthlyTopicItem(tag: '#Gratitude', count: 1),
          ],
          aiInsightTitle: 'MONTHLY PATTERNS',
          aiInsightBody:
              'Your December entry points to gratitude and emotional steadiness as the dominant theme.',
        );
    }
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