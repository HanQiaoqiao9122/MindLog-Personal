import 'package:flutter/foundation.dart';
import '../model/diary_entry.dart';
import 'diary_repository.dart';


class FakeDiaryRepository implements IDiaryRepository {
  final ValueNotifier<List<DiaryEntry>> _entriesNotifier = ValueNotifier([]);

  @override
  ValueNotifier<List<DiaryEntry>> get entriesNotifier => _entriesNotifier;

  FakeDiaryRepository() {
    // Initial test data for junior developers
    _entriesNotifier.value = [
      DiaryEntry(
        id: '1',
        title: 'Amazing day day day day day dayday day day day day day',
        content:
            'Today was an amazing day! I managed to complete the first draft of the Pitch Deck.',
        //emoji: '😴',
        createdAt: DateTime.now().subtract(const Duration(hours: 3)),
        structuredData: {
          'mood': 'excited',
          'tags': ['pitch', 'productivity'],
        },
      ),
      DiaryEntry(
        id: '2',
        title: 'Tired after commute',
        content:
            'Feeling a bit tired after the long commute, but happy with the progress on the coding task.',
        emoji: '😌',
        createdAt: DateTime.now().subtract(const Duration(days: 1, hours: 2)),
        structuredData: {
          'mood': 'tired',
          'tags': ['commute', 'coding'],
        },
      ),
      DiaryEntry(
        id: '3',
        title: 'Good weather',
        content:
            'The weather is perfect for a walk. I should take more breaks like this.',
        emoji: '😄',
        createdAt: DateTime.now().subtract(const Duration(days: 2, hours: 5)),
        structuredData: {
          'mood': 'peaceful',
          'tags': ['nature', 'wellness'],
        },
      ),
      DiaryEntry(
        id: '4',
        title: 'A learning day',
        content:
            'Exploring some new Flutter animations. It is quite fun to see things move smoothly!',
        emoji: '🤓',
        createdAt: DateTime.now().subtract(const Duration(days: 3, hours: 1)),
        structuredData: {
          'mood': 'curious',
          'tags': ['flutter', 'ui'],
        },
      ),
    ];
  }

  @override
  Future<List<DiaryEntry>> fetchEntries() async {
    // Simulate network delay to help junior members understand loading states
    await Future.delayed(const Duration(seconds: 1));
    return _entriesNotifier.value;
  }

  @override
  Future<DiaryEntry> saveEntry({
    required String content,
    String? title,
    String? emoji,
    List<String>? tags,
  }) async {
    // Simulate slight delay for saving
    await Future.delayed(const Duration(milliseconds: 500));

    final newEntry = DiaryEntry(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      content: content,
      title: title,
      emoji: emoji,
      tags: tags,
      createdAt: DateTime.now(),
      structuredData: {
        'mood': 'neutral',
        'tags': tags ?? ['new-entry'],
      },
    );

    _entriesNotifier.value = [newEntry, ..._entriesNotifier.value];
    return newEntry;
  }

  @override
  Future<void> syncData() async {
    await Future.delayed(const Duration(seconds: 1));
    debugPrint('Fake Sync: Success');
  }
}
