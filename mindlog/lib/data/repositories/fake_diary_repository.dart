import 'package:flutter/foundation.dart';

import '../model/diary_entry.dart';
import '../model/diary_image.dart';
import 'diary_repository.dart';
import '../model/diary_ai_generation.dart';


class FakeDiaryRepository implements IDiaryRepository {
  final ValueNotifier<List<DiaryEntry>> _entriesNotifier = ValueNotifier([]);

  @override
  ValueNotifier<List<DiaryEntry>> get entriesNotifier => _entriesNotifier;

  // Fake in-memory images store: diaryId -> images[]
  final Map<String, List<DiaryImage>> _imagesByDiaryId = {};

  FakeDiaryRepository() {
    _entriesNotifier.value = [
      DiaryEntry(
        id: '1',
        entryDate: DateTime.now(),
        origin: 'online',
        status: 'need_review',
        title: 'Amazing day day day day day dayday day day day day day',
        content:
            'Today was an amazing day! I managed to complete the first draft of the Pitch Deck.',
        emoji: 'good',
        tags: ['pitch', 'productivity'],
        structuredData: {
          'mood': 'good',
          'tags': ['pitch', 'productivity'],
        },
        usedPreference: null,
        generatedBody: 'AI draft: Great progress on your pitch deck today.',
        finalBody: null,
        aiCount: 1,
        createdAt: DateTime.now().subtract(const Duration(hours: 3)),
        updatedAt: null,
        userId: null,
      ),
      DiaryEntry(
        id: '2',
        entryDate: DateTime.now().subtract(const Duration(days: 1)),
        origin: 'online',
        status: 'need_review',
        title: 'Tired after commute',
        content:
            'Feeling a bit tired after the long commute, but happy with the progress on the coding task.',
        emoji: 'tired',
        tags: ['commute', 'coding'],
        structuredData: {
          'mood': 'tired',
          'tags': ['commute', 'coding'],
        },
        usedPreference: null,
        generatedBody:
            'AI draft: You felt tired, but still moved forward with coding.',
        finalBody: null,
        aiCount: 1,
        createdAt: DateTime.now().subtract(const Duration(days: 1, hours: 2)),
        updatedAt: null,
        userId: null,
      ),
      DiaryEntry(
        id: '3',
        entryDate: DateTime.now().subtract(const Duration(days: 2)),
        origin: 'online',
        status: 'need_review',
        title: 'Good weather',
        content:
            'The weather is perfect for a walk. I should take more breaks like this.',
        emoji: 'happy',
        tags: ['nature', 'wellness'],
        structuredData: {
          'mood': 'happy',
          'tags': ['nature', 'wellness'],
        },
        usedPreference: null,
        generatedBody: 'AI draft: A walk sounds restorative—nice self-care.',
        finalBody: null,
        aiCount: 1,
        createdAt: DateTime.now().subtract(const Duration(days: 2, hours: 5)),
        updatedAt: null,
        userId: null,
      ),
      DiaryEntry(
        id: '4',
        entryDate: DateTime.now().subtract(const Duration(days: 3)),
        origin: 'online',
        status: 'need_review',
        title: 'A learning day',
        content:
            'Exploring some new Flutter animations. It is quite fun to see things move smoothly!',
        emoji: 'sad',
        tags: ['flutter', 'ui'],
        structuredData: {
          'mood': 'sad',
          'tags': ['flutter', 'ui'],
        },
        usedPreference: null,
        generatedBody: 'AI draft: Learning animations can be really rewarding.',
        finalBody: null,
        aiCount: 1,
        createdAt: DateTime.now().subtract(const Duration(days: 3, hours: 1)),
        updatedAt: null,
        userId: null,
      ),
    ];
  }

  // -------------------------
  // Helpers
  // -------------------------
  DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

  int _indexOfDay(List<DiaryEntry> list, DateTime day) {
    return list.indexWhere(
      (e) =>
          e.entryDate.year == day.year &&
          e.entryDate.month == day.month &&
          e.entryDate.day == day.day,
    );
  }

  void _sortAndSet(List<DiaryEntry> list) {
    list.sort((a, b) => b.entryDate.compareTo(a.entryDate));
    _entriesNotifier.value = list;
  }

  // -------------------------
  // IDiaryRepository
  // -------------------------

  @override
  Future<List<DiaryEntry>> fetchEntries() async {
    await Future.delayed(const Duration(seconds: 1));
    return _entriesNotifier.value;
  }

  @override
  Future<DiaryEntry> saveOfflineDraft({
    required DateTime entryDate,
    required String content,
    required String emoji,
    List<String>? tags,
    Map<String, dynamic>? structuredData,
  }) async {
    await Future.delayed(const Duration(milliseconds: 300));

    final day = _day(entryDate);

    final newEntry = DiaryEntry(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      entryDate: day,
      origin: 'offline',
      status: 'raw_draft',
      content: content,
      emoji: emoji,
      tags: tags,
      title: null,
      generatedBody: null,
      finalBody: null,
      usedPreference: null,
      structuredData: structuredData,
      aiCount: 0,
      createdAt: DateTime.now(),
      updatedAt: null,
      userId: null,
    );

    final list = List<DiaryEntry>.from(_entriesNotifier.value);
    final idx = _indexOfDay(list, day);
    if (idx >= 0) {
      list[idx] = newEntry;
    } else {
      list.insert(0, newEntry);
    }
    _sortAndSet(list);
    return newEntry;
  }

  @override
  Future<DiaryEntry> upsertWithAI({
    required DateTime entryDate,
    required String content,
    required String emoji,
    List<String>? tags,
    Map<String, dynamic>? structuredData,
    required String title,
    required Map<String, dynamic> usedPreference,
    required String generatedBody,
    Map<String, dynamic>? structuredPatch,
  }) async {
    await Future.delayed(const Duration(milliseconds: 500));

    final day = _day(entryDate);
    final list = List<DiaryEntry>.from(_entriesNotifier.value);
    final idx = _indexOfDay(list, day);
    final prev = idx >= 0 ? list[idx] : null;

    final prevAiCount = prev?.aiCount ?? 0;
    if (prevAiCount >= 3) {
      throw Exception('AI limit reached (3)');
    }

    final mergedStructured = <String, dynamic>{
      ...(structuredData ?? prev?.structuredData ?? {}),
      ...(structuredPatch ?? {}),
    };

    final newEntry = DiaryEntry(
      id: prev?.id ?? DateTime.now().millisecondsSinceEpoch.toString(),
      entryDate: day,
      origin: 'online',
      status: 'need_review',
      content: content,
      emoji: emoji,
      // Tag plan B: your real DB keeps existing tags on conflict; in fake we mimic that:
      tags: prev?.tags ?? tags,
      title: title,
      usedPreference: usedPreference,
      generatedBody: generatedBody,
      finalBody: null,
      structuredData: mergedStructured,
      aiCount: prevAiCount + 1,
      createdAt: prev?.createdAt ?? DateTime.now(),
      updatedAt: DateTime.now(),
      userId: null,
    );

    if (idx >= 0) {
      list[idx] = newEntry;
    } else {
      list.insert(0, newEntry);
    }
    _sortAndSet(list);
    return newEntry;
  }

  @override
  Future<DiaryEntry> updateReviewEntry({
    required DateTime entryDate,
    required String title,
    required String generatedBody,
    Map<String, dynamic>? structuredPatch,
  }) async {
    await Future.delayed(const Duration(milliseconds: 250));

    final day = _day(entryDate);
    final list = List<DiaryEntry>.from(_entriesNotifier.value);
    final idx = _indexOfDay(list, day);
    if (idx < 0) {
      throw Exception('Entry not found for this date');
    }

    final prev = list[idx];

    final mergedStructured = <String, dynamic>{
      ...(prev.structuredData ?? {}),
      ...(structuredPatch ?? {}),
    };

    // IMPORTANT: do NOT increment aiCount
    final updated = prev.copyWith(
      title: title,
      generatedBody: generatedBody,
      status: 'need_review',
      origin: 'online',
      structuredData: mergedStructured,
      updatedAt: DateTime.now(),
    );

    list[idx] = updated;
    _sortAndSet(list);
    return updated;
  }

  @override
  Future<DiaryEntry> finalizeEntry({
    required DateTime entryDate,
    required String title,
    required String finalBody,
  }) async {
    await Future.delayed(const Duration(milliseconds: 400));

    final day = _day(entryDate);
    final list = List<DiaryEntry>.from(_entriesNotifier.value);
    final idx = _indexOfDay(list, day);
    if (idx < 0) {
      throw Exception('Entry not found for this date');
    }

    final prev = list[idx];
    final updated = prev.copyWith(
      title: title,
      finalBody: finalBody,
      status: 'final',
      updatedAt: DateTime.now(),
    );

    list[idx] = updated;
    _sortAndSet(list);
    return updated;
  }

  /// Tag plan B: user-only update tags
  @override
  Future<DiaryEntry> updateTags({
    required DateTime entryDate,
    List<String>? tags,
  }) async {
    await Future.delayed(const Duration(milliseconds: 200));

    final day = _day(entryDate);
    final list = List<DiaryEntry>.from(_entriesNotifier.value);
    final idx = _indexOfDay(list, day);
    if (idx < 0) throw Exception('Entry not found for this date');

    final prev = list[idx];
    final updated = prev.copyWith(tags: tags, updatedAt: DateTime.now());

    list[idx] = updated;
    _sortAndSet(list);
    return updated;
  }

  // -------------------------
  // Images (if your interface includes these)
  // -------------------------

  @override
  Future<DiaryImage> addDiaryImage({
    required String diaryId,
    required String storagePath,
  }) async {
    await Future.delayed(const Duration(milliseconds: 250));

    final list = _imagesByDiaryId.putIfAbsent(diaryId, () => []);
    if (list.length >= 3) {
      throw Exception('Max 3 images per diary');
    }

    final img = DiaryImage(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      userId: 'fake_user',
      diaryId: diaryId,
      //storagePath: storagePath,
      remotePath:storagePath,
      createdAt: DateTime.now(),
    );

    list.add(img);
    return img;
  }

  @override
  Future<List<DiaryImage>> fetchDiaryImages({required String diaryId}) async {
    await Future.delayed(const Duration(milliseconds: 150));
    return List<DiaryImage>.from(_imagesByDiaryId[diaryId] ?? const []);
  }

  @override
  Future<void> deleteDiaryImage({required String imageId}) async {
    await Future.delayed(const Duration(milliseconds: 150));
    for (final entry in _imagesByDiaryId.entries) {
      entry.value.removeWhere((img) => img.id == imageId);
    }
  }

  @override
  Future<void> syncData() async {
    await Future.delayed(const Duration(seconds: 1));
    debugPrint('Fake Sync: Success');
  }


  @override
Future<DiaryEntry> createDiary(DiaryCreateInput input) {
  throw UnimplementedError('createDiary not implemented yet');
}

@override
Future<DiaryEntry?> readDiary({required DateTime entryDate}) async {
  return null; // 或 throw UnimplementedError()
}

@override
Future<List<DiaryEntry>> listDiaries() async {
  return <DiaryEntry>[]; // 或 throw UnimplementedError()
}

@override
Future<DiaryEntry> updateDiary({
  required DateTime entryDate,
  required DiaryUpdatePatch patch,
}) {
  throw UnimplementedError('updateDiary not implemented yet');
}

@override
Future<void> deleteDiary({required DateTime entryDate}) async {
  // do nothing
}



@override
Future<DiaryEntry> updateEmoji({
  required DateTime entryDate,
  required String emoji,
}) {
  throw UnimplementedError('updateEmoji not implemented yet');
}

@override
Future<DiaryEntry> requestRegenerate({
  required DateTime entryDate,
  bool clearPrevious = false,
}) {
  throw UnimplementedError('requestRegenerate not implemented yet');
}



@override
Future<void> addDiaryImageByDate({
  required DateTime entryDate,
  required String localFilePath,
}) async {}

@override
Future<void> deletePendingImagesByDate({required DateTime entryDate}) async {}

@override
void startRealtime() {}

@override
Future<void> stopRealtime() async {}

@override
Future<List<DiaryAIGeneration>> fetchAIGenerations({
  required String diaryId,
}) async {
  return <DiaryAIGeneration>[];
}

}
