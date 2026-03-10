import 'package:flutter/foundation.dart';

import '../model/diary_ai_generation.dart';
import '../model/diary_entry.dart';
import '../model/diary_image.dart';
import '../model/diary_schema.dart';
import 'diary_repository.dart';

class FakeDiaryRepository implements IDiaryRepository {
  final ValueNotifier<List<DiaryEntry>> _entriesNotifier = ValueNotifier([]);

  @override
  ValueNotifier<List<DiaryEntry>> get entriesNotifier => _entriesNotifier;

  // Fake in-memory images store: diaryId -> images[]
  final Map<String, List<DiaryImage>> _imagesByDiaryId = {};

  // Fake pending images store: yyyy-mm-dd -> images[]
  final Map<String, List<DiaryImage>> _pendingImagesByDate = {};

  FakeDiaryRepository() {
    _entriesNotifier.value = [
      DiaryEntry(
        id: '1',
        entryDate: DateTime.now(),
        origin: 'online',
        status: DiarySchema.statusNeedReview,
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
        status: DiarySchema.statusNeedReview,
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
        status: DiarySchema.statusNeedReview,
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
        status: DiarySchema.statusNeedReview,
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

  String _dayKey(DateTime d) {
    final day = _day(d);
    final yyyy = day.year.toString().padLeft(4, '0');
    final mm = day.month.toString().padLeft(2, '0');
    final dd = day.day.toString().padLeft(2, '0');
    return '$yyyy-$mm-$dd';
  }

  String _defaultTitle(DateTime date) {
    final yyyy = date.year.toString().padLeft(4, '0');
    final mm = date.month.toString().padLeft(2, '0');
    final dd = date.day.toString().padLeft(2, '0');
    return '$yyyy-$mm-$dd';
  }

  int _indexOfDay(List<DiaryEntry> list, DateTime day) {
    final d = _day(day);
    return list.indexWhere(
      (e) =>
          e.entryDate.year == d.year &&
          e.entryDate.month == d.month &&
          e.entryDate.day == d.day,
    );
  }

  DiaryEntry? _findByDay(DateTime day) {
    final d = _day(day);
    try {
      return _entriesNotifier.value.firstWhere(
        (e) =>
            e.entryDate.year == d.year &&
            e.entryDate.month == d.month &&
            e.entryDate.day == d.day,
      );
    } catch (_) {
      return null;
    }
  }

  void _sortAndSet(List<DiaryEntry> list) {
    list.sort((a, b) => b.entryDate.compareTo(a.entryDate));
    _entriesNotifier.value = list;
  }

  // -------------------------
  // Basic repo methods
  // -------------------------

  @override
  Future<List<DiaryEntry>> fetchEntries() async {
    await Future.delayed(const Duration(milliseconds: 300));
    return _entriesNotifier.value;
  }

  @override
  Future<List<DiaryEntry>> listDiaries() async {
    return fetchEntries();
  }

  @override
  Future<DiaryEntry?> readDiary({required DateTime entryDate}) async {
    await Future.delayed(const Duration(milliseconds: 120));
    return _findByDay(entryDate);
  }

  @override
  Future<DiaryEntry> createDiary(DiaryCreateInput input) async {
    final entry = await saveOfflineDraft(
      entryDate: input.entryDate,
      content: input.content,
      emoji: input.emoji,
      tags: input.tags,
      structuredData: input.structuredData,
    );

    if (input.images != null) {
      await deletePendingImagesByDate(entryDate: input.entryDate);

      final limited = input.images!.take(3).toList();
      for (final image in limited) {
        final path = image.bestLocalPath;
        if (path == null || path.isEmpty) continue;

        await addDiaryImageByDate(
          entryDate: input.entryDate,
          localFilePath: path,
          cameraPath: image.cameraPath,
        );
      }
    }

    return entry;
  }

  @override
  Future<DiaryEntry> updateDiary({
    required DateTime entryDate,
    required DiaryUpdatePatch patch,
  }) async {
    final existing = await readDiary(entryDate: entryDate);

    final resolvedContent = patch.content ?? existing?.content;
    final resolvedEmoji = patch.emoji ?? existing?.emoji;
    final resolvedTags = patch.tags ?? existing?.tags;
    final resolvedStructuredData =
        patch.structuredData ?? existing?.structuredData;

    if (patch.images != null) {
      await deletePendingImagesByDate(entryDate: entryDate);

      final limited = patch.images!.take(3).toList();
      for (final image in limited) {
        final path = image.bestLocalPath;
        if (path == null || path.isEmpty) continue;

        await addDiaryImageByDate(
          entryDate: entryDate,
          localFilePath: path,
          cameraPath: image.cameraPath,
        );
      }
    }

    if (patch.regenerateAI) {
      if (resolvedContent == null || resolvedEmoji == null) {
        throw Exception('updateDiary(regenerateAI=true) requires content+emoji');
      }

      await saveOfflineDraft(
        entryDate: entryDate,
        content: resolvedContent,
        emoji: resolvedEmoji,
        tags: resolvedTags,
        structuredData: resolvedStructuredData,
      );

      return requestRegenerate(
        entryDate: entryDate,
        clearPrevious: patch.clearPreviousOnRegenerate,
      );
    }

    if (patch.finalize || patch.saveOriginalOnly) {
      final finalBody = patch.saveOriginalOnly
          ? (resolvedContent ?? '')
          : (patch.finalBody ?? '');

      if (finalBody.trim().isEmpty) {
        throw Exception('final body is empty');
      }

      return finalizeEntry(
        entryDate: entryDate,
        title: patch.title ?? existing?.title ?? _defaultTitle(entryDate),
        finalBody: finalBody,
      );
    }

    final isReviewEdit = patch.title != null || patch.generatedBody != null;
    if (isReviewEdit) {
      final title = patch.title ?? existing?.title;
      final generatedBody = patch.generatedBody ?? existing?.generatedBody;

      if (title == null || generatedBody == null) {
        throw Exception('review edit requires title and generatedBody');
      }

      return updateReviewEntry(
        entryDate: entryDate,
        title: title,
        generatedBody: generatedBody,
        structuredPatch: patch.structuredPatch,
      );
    }

    final emojiOnly =
        patch.emoji != null &&
        patch.content == null &&
        patch.structuredData == null &&
        patch.tags == null &&
        patch.title == null &&
        patch.generatedBody == null &&
        patch.finalBody == null;

    if (emojiOnly) {
      return updateEmoji(entryDate: entryDate, emoji: patch.emoji!);
    }

    final tagsOnly =
        patch.tags != null &&
        patch.content == null &&
        patch.emoji == null &&
        patch.structuredData == null &&
        patch.title == null &&
        patch.generatedBody == null &&
        patch.finalBody == null;

    if (tagsOnly) {
      return updateTags(entryDate: entryDate, tags: patch.tags);
    }

    final isDraftUpdate =
        patch.content != null ||
        patch.emoji != null ||
        patch.structuredData != null;

    if (isDraftUpdate) {
      if (resolvedContent == null || resolvedEmoji == null) {
        throw Exception('draft update requires content+emoji');
      }

      return saveOfflineDraft(
        entryDate: entryDate,
        content: resolvedContent,
        emoji: resolvedEmoji,
        tags: resolvedTags,
        structuredData: resolvedStructuredData,
      );
    }

    if (existing != null) return existing;

    throw Exception('Unsupported patch combination');
  }

  @override
  Future<void> deleteDiary({required DateTime entryDate}) async {
    await Future.delayed(const Duration(milliseconds: 200));

    final day = _day(entryDate);
    final list = List<DiaryEntry>.from(_entriesNotifier.value);
    final idx = _indexOfDay(list, day);

    if (idx >= 0) {
      final removed = list.removeAt(idx);
      _imagesByDiaryId.remove(removed.id);
    }

    _pendingImagesByDate.remove(_dayKey(day));
    _sortAndSet(list);
  }

  // -------------------------
  // Draft / AI flow
  // -------------------------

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
    final list = List<DiaryEntry>.from(_entriesNotifier.value);
    final idx = _indexOfDay(list, day);
    final prev = idx >= 0 ? list[idx] : null;

    final newEntry = DiaryEntry(
      id: prev?.id ?? DateTime.now().millisecondsSinceEpoch.toString(),
      entryDate: day,
      origin: prev?.origin ?? 'offline',
      status: DiarySchema.statusRawDraft,
      content: content,
      emoji: emoji,
      tags: tags,
      title: prev?.title,
      generatedBody: prev?.generatedBody,
      finalBody: prev?.finalBody,
      usedPreference: prev?.usedPreference,
      structuredData: structuredData,
      aiCount: prev?.aiCount ?? 0,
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
      status: DiarySchema.statusNeedReview,
      content: content,
      emoji: emoji,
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

    final updated = prev.copyWith(
      title: title,
      generatedBody: generatedBody,
      status: DiarySchema.statusNeedReview,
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
      status: DiarySchema.statusFinal,
      updatedAt: DateTime.now(),
    );

    list[idx] = updated;
    _sortAndSet(list);
    return updated;
  }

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
    final updated = prev.copyWith(
      tags: tags,
      updatedAt: DateTime.now(),
    );

    list[idx] = updated;
    _sortAndSet(list);
    return updated;
  }

  @override
  Future<DiaryEntry> updateEmoji({
    required DateTime entryDate,
    required String emoji,
  }) async {
    await Future.delayed(const Duration(milliseconds: 180));

    final day = _day(entryDate);
    final list = List<DiaryEntry>.from(_entriesNotifier.value);
    final idx = _indexOfDay(list, day);
    if (idx < 0) throw Exception('Entry not found for this date');

    final prev = list[idx];
    final updated = prev.copyWith(
      emoji: emoji,
      updatedAt: DateTime.now(),
    );

    list[idx] = updated;
    _sortAndSet(list);
    return updated;
  }

  @override
  Future<DiaryEntry> requestRegenerate({
    required DateTime entryDate,
    bool clearPrevious = false,
  }) async {
    await Future.delayed(const Duration(milliseconds: 250));

    final day = _day(entryDate);
    final list = List<DiaryEntry>.from(_entriesNotifier.value);
    final idx = _indexOfDay(list, day);
    if (idx < 0) {
      throw Exception('Entry not found for this date');
    }

    final prev = list[idx];
    final updated = prev.copyWith(
      status: DiarySchema.statusNeedRegenerate,
      title: clearPrevious ? null : prev.title,
      generatedBody: clearPrevious ? null : prev.generatedBody,
      finalBody: clearPrevious ? null : prev.finalBody,
      updatedAt: DateTime.now(),
    );

    list[idx] = updated;
    _sortAndSet(list);
    return updated;
  }

  // -------------------------
  // Images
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
      remotePath: storagePath,
      createdAt: DateTime.now(),
    );

    list.add(img);
    return img;
  }

  @override
  Future<List<DiaryImage>> fetchDiaryImages({required String diaryId}) async {
    await Future.delayed(const Duration(milliseconds: 150));

    final remoteImages = _imagesByDiaryId[diaryId] ?? const [];
    final result = <DiaryImage>[
      ...remoteImages,
    ];

    final entry = _entriesNotifier.value.cast<DiaryEntry?>().firstWhere(
      (e) => e?.id == diaryId,
      orElse: () => null,
    );

    if (entry != null) {
      final key = _dayKey(entry.entryDate);
      final pending = _pendingImagesByDate[key] ?? const [];
      result.addAll(pending);
    }

    return List<DiaryImage>.from(result);
  }

  @override
  Future<void> deleteDiaryImage({required String imageId}) async {
    await Future.delayed(const Duration(milliseconds: 150));

    for (final entry in _imagesByDiaryId.entries) {
      entry.value.removeWhere((img) => img.id == imageId);
    }

    for (final entry in _pendingImagesByDate.entries) {
      entry.value.removeWhere((img) => img.id == imageId);
    }
  }

  @override
  Future<void> addDiaryImageByDate({
    required DateTime entryDate,
    required String localFilePath,
    String? cameraPath,
  }) async {
    await Future.delayed(const Duration(milliseconds: 120));

    final key = _dayKey(entryDate);
    final list = _pendingImagesByDate.putIfAbsent(key, () => []);

    if (list.length >= 3) {
      throw Exception('Max 3 pending images per diary');
    }

    list.add(
      DiaryImage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        userId: 'fake_user',
        diaryId: _findByDay(entryDate)?.id ?? 'pending_$key',
        cameraPath: cameraPath,
        localPath: localFilePath,
        remotePath: '',
        createdAt: DateTime.now(),
      ),
    );
  }

  @override
  Future<void> deletePendingImagesByDate({required DateTime entryDate}) async {
    await Future.delayed(const Duration(milliseconds: 100));
    _pendingImagesByDate.remove(_dayKey(entryDate));
  }

  @override
  Future<void> syncData() async {
    await Future.delayed(const Duration(milliseconds: 300));

    final entries = List<DiaryEntry>.from(_entriesNotifier.value);

    for (final entry in entries) {
      final key = _dayKey(entry.entryDate);
      final pending = _pendingImagesByDate[key];
      if (pending == null || pending.isEmpty) continue;

      final remoteList = _imagesByDiaryId.putIfAbsent(entry.id, () => []);

      for (final p in pending) {
        if (remoteList.length >= 3) break;

        remoteList.add(
          p.copyWith(
            diaryId: entry.id,
            remotePath: 'fake_uploaded/${entry.id}/${p.id}.jpg',
          ),
        );
      }
    }

    _pendingImagesByDate.clear();
    debugPrint('Fake Sync: Success');
  }

  // -------------------------
  // Others
  // -------------------------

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

  @override
  Future<List<String>> fetchRecommendedTags() async {
    await Future.delayed(const Duration(milliseconds: 120));
    return [
      'life',
      'study',
      'work',
      'mood',
      'family',
      'friends',
      'health',
      'coding',
      'travel',
      'reflection',
    ];
  }
}