// lib/data/repositories/diary_repository.dart

import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../model/diary_ai_generation.dart';
import '../model/diary_entry.dart';
import '../model/diary_image.dart';
import '../model/diary_schema.dart';
import '../services/supabase_service.dart';
import 'diary_image_local_data_source.dart';
import 'diary_image_remote_data_source.dart';
import 'diary_local_data_source.dart';
import 'diary_remote_data_source.dart';

// ============================================================================
// 1) UI-facing DTOs (CRUD inputs)
// ============================================================================

class DiaryImageInput {
  /// Path returned by camera/gallery picker (may be temp / original source path).
  final String? cameraPath;

  /// Path saved into app local storage (offline reliable, UI should use this).
  final String? localPath;

  /// Supabase storage path (remote).
  final String? remotePath;

  const DiaryImageInput({this.cameraPath, this.localPath, this.remotePath});

  /// Prefer existing app-local path; otherwise fallback to raw picker path.
  String? get bestLocalPath => (localPath?.isNotEmpty == true)
      ? localPath
      : (cameraPath?.isNotEmpty == true ? cameraPath : null);

  DiaryImageInput copyWith({
    String? cameraPath,
    String? localPath,
    String? remotePath,
  }) {
    return DiaryImageInput(
      cameraPath: cameraPath ?? this.cameraPath,
      localPath: localPath ?? this.localPath,
      remotePath: remotePath ?? this.remotePath,
    );
  }

  @override
  String toString() =>
      'DiaryImageInput(cameraPath=$cameraPath, localPath=$localPath, remotePath=$remotePath)';
}

class DiaryCreateInput {
  final DateTime entryDate;
  final String content;
  final String emoji;
  final List<String>? tags;
  final Map<String, dynamic>? structuredData;

  /// Images desired list (0..3). If provided, it replaces current pending list.
  final List<DiaryImageInput>? images;

  const DiaryCreateInput({
    required this.entryDate,
    required this.content,
    required this.emoji,
    this.tags,
    this.structuredData,
    this.images,
  });

  DiaryCreateInput copyWith({
    DateTime? entryDate,
    String? content,
    String? emoji,
    List<String>? tags,
    Map<String, dynamic>? structuredData,
    List<DiaryImageInput>? images,
  }) {
    return DiaryCreateInput(
      entryDate: entryDate ?? this.entryDate,
      content: content ?? this.content,
      emoji: emoji ?? this.emoji,
      tags: tags ?? this.tags,
      structuredData: structuredData ?? this.structuredData,
      images: images ?? this.images,
    );
  }
}

class DiaryUpdatePatch {
  final String? content;
  final String? emoji;
  final List<String>? tags;
  final Map<String, dynamic>? structuredData;

  final String? title;
  final String? generatedBody;
  final Map<String, dynamic>? structuredPatch;

  final String? finalBody;

  /// Images update (0..3). UI sends full desired list each time.
  final List<DiaryImageInput>? images;

  final bool regenerateAI;
  final bool finalize;
  final bool saveOriginalOnly;
  final bool clearPreviousOnRegenerate;

  const DiaryUpdatePatch({
    this.content,
    this.emoji,
    this.tags,
    this.structuredData,
    this.title,
    this.generatedBody,
    this.structuredPatch,
    this.finalBody,
    this.images,
    this.regenerateAI = false,
    this.finalize = false,
    this.saveOriginalOnly = false,
    this.clearPreviousOnRegenerate = false,
  });

  DiaryUpdatePatch copyWith({
    String? content,
    String? emoji,
    List<String>? tags,
    Map<String, dynamic>? structuredData,
    String? title,
    String? generatedBody,
    Map<String, dynamic>? structuredPatch,
    String? finalBody,
    List<DiaryImageInput>? images,
    bool? regenerateAI,
    bool? finalize,
    bool? saveOriginalOnly,
    bool? clearPreviousOnRegenerate,
  }) {
    return DiaryUpdatePatch(
      content: content ?? this.content,
      emoji: emoji ?? this.emoji,
      tags: tags ?? this.tags,
      structuredData: structuredData ?? this.structuredData,
      title: title ?? this.title,
      generatedBody: generatedBody ?? this.generatedBody,
      structuredPatch: structuredPatch ?? this.structuredPatch,
      finalBody: finalBody ?? this.finalBody,
      images: images ?? this.images,
      regenerateAI: regenerateAI ?? this.regenerateAI,
      finalize: finalize ?? this.finalize,
      saveOriginalOnly: saveOriginalOnly ?? this.saveOriginalOnly,
      clearPreviousOnRegenerate:
          clearPreviousOnRegenerate ?? this.clearPreviousOnRegenerate,
    );
  }

  bool get hasAnyFieldChange =>
      content != null ||
      emoji != null ||
      tags != null ||
      structuredData != null ||
      title != null ||
      generatedBody != null ||
      structuredPatch != null ||
      finalBody != null ||
      images != null;

  bool get isAnyAction => regenerateAI || finalize || saveOriginalOnly;

  @override
  String toString() {
    return 'DiaryUpdatePatch('
        'content=${content != null}, emoji=${emoji != null}, tags=${tags != null}, structuredData=${structuredData != null}, '
        'title=${title != null}, generatedBody=${generatedBody != null}, structuredPatch=${structuredPatch != null}, '
        'finalBody=${finalBody != null}, images=${images != null}, '
        'regenerateAI=$regenerateAI, finalize=$finalize, saveOriginalOnly=$saveOriginalOnly, clearPreviousOnRegenerate=$clearPreviousOnRegenerate'
        ')';
  }
}

// ============================================================================
// 2) Repo interface
// ============================================================================

abstract class IDiaryImageUploader {
  Future<String> uploadDiaryImage({
    required DateTime entryDate,
    required String localFilePath,
  });
}

abstract class IDiaryImageDownloader {
  Future<String> downloadDiaryImageToLocal({
    required String remotePath,
    required String diaryId,
  });
}

abstract class IDiaryRepository {
  Future<DiaryEntry> createDiary(DiaryCreateInput input);
  Future<DiaryEntry?> readDiary({required DateTime entryDate});
  Future<List<DiaryEntry>> listDiaries();
  Future<DiaryEntry> updateDiary({
    required DateTime entryDate,
    required DiaryUpdatePatch patch,
  });
  Future<void> deleteDiary({required DateTime entryDate});

  Future<List<String>> fetchRecommendedTags();

  Future<List<DiaryEntry>> fetchEntries();

  Future<DiaryEntry> saveOfflineDraft({
    required DateTime entryDate,
    required String content,
    required String emoji,
    List<String>? tags,
    Map<String, dynamic>? structuredData,
  });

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
  });

  Future<DiaryEntry> updateReviewEntry({
    required DateTime entryDate,
    required String title,
    required String generatedBody,
    Map<String, dynamic>? structuredPatch,
  });

  Future<DiaryEntry> finalizeEntry({
    required DateTime entryDate,
    required String title,
    required String finalBody,
  });

  Future<DiaryEntry> updateTags({
    required DateTime entryDate,
    List<String>? tags,
  });

  Future<DiaryEntry> updateEmoji({
    required DateTime entryDate,
    required String emoji,
  });

  Future<DiaryEntry> requestRegenerate({
    required DateTime entryDate,
    bool clearPrevious = false,
  });

  Future<DiaryImage> addDiaryImage({
    required String diaryId,
    required String storagePath,
  });

  Future<List<DiaryImage>> fetchDiaryImages({required String diaryId});

  Future<void> deleteDiaryImage({required String imageId});

  Future<void> addDiaryImageByDate({
    required DateTime entryDate,
    required String localFilePath,
    String? cameraPath,
  });

  Future<void> deletePendingImagesByDate({required DateTime entryDate});

  void startRealtime();
  Future<void> stopRealtime();

  Future<void> syncData();

  Future<List<DiaryAIGeneration>> fetchAIGenerations({required String diaryId});

  ValueNotifier<List<DiaryEntry>> get entriesNotifier;
}

// ============================================================================
// 3) Repo implementation
// ============================================================================

class DiaryRepository implements IDiaryRepository {
  final IDiaryLocalDataSource _local;
  final IDiaryRemoteDataSource _remote;

  /// Current device image cache
  final IDiaryImageLocalDataSource? _imageLocal;

  /// Upload local cached image -> storage
  final IDiaryImageUploader? _uploader;

  /// Download storage image -> current device local cache
  final IDiaryImageDownloader? _downloader;

  /// Copy picked image into app sandbox before queueing/uploading
  final IDiaryImageFileManager? _fileManager;

  final ValueNotifier<List<DiaryEntry>> _entries =
      ValueNotifier<List<DiaryEntry>>(<DiaryEntry>[]);

  @override
  ValueNotifier<List<DiaryEntry>> get entriesNotifier => _entries;

  RealtimeChannel? _diaryChannel;
  bool _realtimeStarted = false;

  DiaryRepository({
    required IDiaryLocalDataSource local,
    required IDiaryRemoteDataSource remote,
    IDiaryImageLocalDataSource? imageLocal,
    IDiaryImageUploader? uploader,
    IDiaryImageDownloader? downloader,
    IDiaryImageFileManager? fileManager,
  }) : _local = local,
       _remote = remote,
       _imageLocal = imageLocal,
       _uploader = uploader,
       _downloader = downloader,
       _fileManager = fileManager;

  DateTime _dateOnly(DateTime dt) => DateTime(dt.year, dt.month, dt.day);

  String _dateOnlyString(DateTime d) {
    final yyyy = d.year.toString().padLeft(4, '0');
    final mm = d.month.toString().padLeft(2, '0');
    final dd = d.day.toString().padLeft(2, '0');
    return '$yyyy-$mm-$dd';
  }

  String _two(int n) => n < 10 ? '0$n' : '$n';

  String _defaultTitle(DateTime date) =>
      '${date.year}-${_two(date.month)}-${_two(date.day)}';

  Future<bool> _fileExists(String? path) async {
    if (path == null || path.isEmpty) return false;
    try {
      return File(path).exists();
    } catch (_) {
      return false;
    }
  }

  Future<DiaryEntry?> _getExistingEntryByDate(DateTime date) async {
    final d = _dateOnly(date);

    try {
      return _entries.value.firstWhere((e) => _dateOnly(e.entryDate) == d);
    } catch (_) {}

    try {
      final locals = await _local.getEntries();
      for (final e in locals) {
        if (_dateOnly(e.entryDate) == d) return e;
      }
    } catch (_) {}

    return null;
  }

  Future<void> _applyImagesByDate({
    required DateTime entryDate,
    required List<DiaryImageInput>? images,
  }) async {
    if (images == null) return;

    await deletePendingImagesByDate(entryDate: entryDate);

    final limited = images.length <= 3 ? images : images.take(3).toList();

    for (final img in limited) {
      final sourcePath = img.bestLocalPath;
      if (sourcePath == null || sourcePath.isEmpty) continue;

      await addDiaryImageByDate(
        entryDate: entryDate,
        localFilePath: sourcePath,
        cameraPath: img.cameraPath,
      );
    }
  }

  @override
  Future<DiaryEntry> createDiary(DiaryCreateInput input) async {
    final date = _dateOnly(input.entryDate);

    final entry = await saveOfflineDraft(
      entryDate: date,
      content: input.content,
      emoji: input.emoji,
      tags: input.tags,
      structuredData: input.structuredData,
    );

    await _applyImagesByDate(entryDate: date, images: input.images);

    return entry;
  }

  @override
  Future<DiaryEntry?> readDiary({required DateTime entryDate}) async {
    final date = _dateOnly(entryDate);

    final existing = await _getExistingEntryByDate(date);
    if (existing != null) return existing;

    final all = await fetchEntries();
    try {
      return all.firstWhere((e) => _dateOnly(e.entryDate) == date);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<List<DiaryEntry>> listDiaries() => fetchEntries();

  @override
  Future<DiaryEntry> updateDiary({
    required DateTime entryDate,
    required DiaryUpdatePatch patch,
  }) async {
    final date = _dateOnly(entryDate);

    final existing = await readDiary(entryDate: date);

    final resolvedContent = patch.content ?? existing?.content;
    final resolvedEmoji = patch.emoji ?? existing?.emoji;
    final resolvedTags = patch.tags ?? existing?.tags;
    final resolvedStructuredData =
        patch.structuredData ?? existing?.structuredData;

    if (patch.images != null) {
      await _applyImagesByDate(entryDate: date, images: patch.images);
    }

    if (patch.regenerateAI) {
      if (resolvedContent == null || resolvedEmoji == null) {
        throw StateError(
          'updateDiary(regenerateAI=true) requires content+emoji (existing or patched). '
          'Please call createDiary/saveOfflineDraft first.',
        );
      }

      final saved = await saveOfflineDraft(
        entryDate: date,
        content: resolvedContent,
        emoji: resolvedEmoji,
        tags: resolvedTags,
        structuredData: resolvedStructuredData,
      );

      final regenerated = await requestRegenerate(
        entryDate: date,
        clearPrevious: patch.clearPreviousOnRegenerate,
      );

      return regenerated.copyWith(
        content: saved.content,
        emoji: saved.emoji,
        tags: saved.tags,
        structuredData: saved.structuredData,
      );
    }

    if (patch.finalize || patch.saveOriginalOnly) {
      final finalBody = patch.saveOriginalOnly
          ? (resolvedContent ?? '')
          : (patch.finalBody ?? '');

      if (finalBody.trim().isEmpty) {
        throw StateError(
          'updateDiary(finalize/saveOriginalOnly) requires finalBody or existing/patched content.',
        );
      }

      final title = patch.title ?? existing?.title ?? _defaultTitle(date);
      return finalizeEntry(entryDate: date, title: title, finalBody: finalBody);
    }

    final isReviewEdit = (patch.title != null) || (patch.generatedBody != null);
    if (isReviewEdit) {
      final title = patch.title ?? existing?.title;
      final generatedBody = patch.generatedBody ?? existing?.generatedBody;

      if (title == null || generatedBody == null) {
        throw StateError(
          'updateDiary(review edit) requires title and generatedBody (existing or patched).',
        );
      }

      return updateReviewEntry(
        entryDate: date,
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
      return updateEmoji(entryDate: date, emoji: patch.emoji!);
    }

    if (patch.tags != null &&
        patch.content == null &&
        patch.emoji == null &&
        patch.structuredData == null &&
        patch.title == null &&
        patch.generatedBody == null &&
        patch.finalBody == null) {
      return updateTags(entryDate: date, tags: patch.tags);
    }

    final isDraftUpdate =
        patch.content != null ||
        patch.emoji != null ||
        patch.structuredData != null;

    if (isDraftUpdate) {
      if (resolvedContent == null || resolvedEmoji == null) {
        throw StateError(
          'updateDiary(draft fields) requires content+emoji (existing or patched).',
        );
      }
      return saveOfflineDraft(
        entryDate: date,
        content: resolvedContent,
        emoji: resolvedEmoji,
        tags: resolvedTags,
        structuredData: resolvedStructuredData,
      );
    }

    if (!patch.hasAnyFieldChange && !patch.isAnyAction) {
      if (existing != null) return existing;
      throw StateError(
        'updateDiary called but entry not found and patch is empty.',
      );
    }

    if (patch.images != null && existing != null) return existing;

    throw StateError('Unsupported patch combination: $patch');
  }

  @override
  void startRealtime() {
    if (_realtimeStarted) return;
    _realtimeStarted = true;

    final client = SupabaseService.client;
    final uid = client.auth.currentUser?.id;
    final channelName = 'diaries-stream-${uid ?? 'anon'}';

    _diaryChannel = client
        .channel(channelName)
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: DiarySchema.table,
          callback: (payload) async {
            try {
              final newRow = payload.newRecord;
              final oldRow = payload.oldRecord;

              if (payload.eventType == PostgresChangeEvent.delete) {
                final oldMap = (oldRow is Map)
                    ? oldRow.cast<String, dynamic>()
                    : null;

                if (uid != null && oldMap != null) {
                  final oldUid = oldMap['user_id']?.toString();
                  if (oldUid != uid) return;
                }

                final oldEntryDate = oldMap?['entry_date'];
                if (oldEntryDate != null) {
                  final dt = DateTime.tryParse(oldEntryDate.toString());
                  if (dt != null) {
                    final date = _dateOnly(dt);

                    await _local.deleteEntryByDate(date);

                    final cur = List<DiaryEntry>.from(_entries.value);
                    cur.removeWhere((e) => _dateOnly(e.entryDate) == date);
                    _entries.value = cur;
                  }
                }
                return;
              }

              if (newRow is Map) {
                final map = newRow.cast<String, dynamic>();

                if (uid != null) {
                  final rowUid = map['user_id']?.toString();
                  if (rowUid != uid) return;
                }

                final entry = DiaryEntry.fromJson(map);

                await _local.saveEntry(entry, isPending: false);
                _upsertNotifier(entry);
              }
            } catch (_) {}
          },
        )
        .subscribe();
  }

  @override
  Future<void> stopRealtime() async {
    final client = SupabaseService.client;
    final ch = _diaryChannel;
    _diaryChannel = null;
    _realtimeStarted = false;

    if (ch != null) {
      try {
        await client.removeChannel(ch);
      } catch (_) {}
    }
  }

  @override
  Future<List<DiaryEntry>> fetchEntries() async {
    try {
      final remoteEntries = await _remote.fetchEntries();
      final pendingLocal = await _local.getPendingEntries();

      final remoteDates = <String>{};
      for (final r in remoteEntries) {
        remoteDates.add(_dateOnlyString(_dateOnly(r.entryDate)));
      }

      final merged = <DiaryEntry>[...remoteEntries];

      for (final p in pendingLocal) {
        final day = _dateOnlyString(_dateOnly(p.entryDate));
        if (!remoteDates.contains(day)) merged.add(p);
      }

      merged.sort((a, b) {
        final da = _dateOnly(a.entryDate);
        final db = _dateOnly(b.entryDate);
        final c = db.compareTo(da);
        if (c != 0) return c;

        final ua = a.updatedAt;
        final ub = b.updatedAt;
        if (ua == null && ub == null) return 0;
        if (ua == null) return 1;
        if (ub == null) return -1;
        return ub.compareTo(ua);
      });

      _entries.value = merged;
      await _local.saveEntries(remoteEntries, isPending: false);

      return merged;
    } catch (_) {
      final localEntries = await _local.getEntries();
      _entries.value = localEntries;
      return localEntries;
    }
  }

  @override
  Future<DiaryEntry> saveOfflineDraft({
    required DateTime entryDate,
    required String content,
    required String emoji,
    List<String>? tags,
    Map<String, dynamic>? structuredData,
  }) async {
    final date = _dateOnly(entryDate);

    final existing = await _getExistingEntryByDate(date);

    final localDraft = (existing != null)
        ? existing.copyWith(
            content: content,
            emoji: emoji,
            tags: tags,
            structuredData: structuredData,
            updatedAt: DateTime.now(),
          )
        : DiaryEntry(
            id: 'local_${_dateOnlyString(date)}',
            userId: null,
            entryDate: date,
            origin: 'offline',
            status: DiarySchema.statusRawDraft,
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
            updatedAt: DateTime.now(),
          );

    final shouldPending = localDraft.id.startsWith('local_');
    await _local.saveEntry(localDraft, isPending: shouldPending);
    _upsertNotifier(localDraft);

    try {
      final remoteEntry = await _remote.saveOfflineDraft(
        entryDate: date,
        content: content,
        emoji: emoji,
        tags: tags,
        structuredData: structuredData,
      );

      await _local.saveEntry(remoteEntry, isPending: false);
      _upsertNotifier(remoteEntry);
      return remoteEntry;
    } catch (e, st) {
      debugPrint('saveOfflineDraft remote failed: $e');
      debugPrint('$st');
      return localDraft;
    }
  }

  @override
  Future<DiaryEntry> requestRegenerate({
    required DateTime entryDate,
    bool clearPrevious = false,
  }) async {
    final date = _dateOnly(entryDate);

    final existing = await _getExistingEntryByDate(date);
    if (existing == null) {
      throw StateError(
        'requestRegenerate requires an existing draft for that day. '
        'Call createDiary/saveOfflineDraft first.',
      );
    }

    final patched = existing.copyWith(
      status: DiarySchema.statusNeedRegenerate,
      title: clearPrevious ? null : existing.title,
      generatedBody: clearPrevious ? null : existing.generatedBody,
      finalBody: clearPrevious ? null : existing.finalBody,
      updatedAt: DateTime.now(),
    );

    await _local.saveEntry(patched, isPending: false);
    _upsertNotifier(patched);

    try {
      final remoteEntry = await _remote.requestRegenerate(
        entryDate: date,
        clearPrevious: clearPrevious,
      );

      await _local.saveEntry(remoteEntry, isPending: false);
      _upsertNotifier(remoteEntry);
      return remoteEntry;
    } catch (e, st) {
      debugPrint('requestRegenerate failed: $e');
      debugPrint('$st');

      await _local.saveEntry(patched, isPending: true);
      _upsertNotifier(patched);
      return patched;
    }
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
    final date = _dateOnly(entryDate);

    final remoteEntry = await _remote.upsertWithAI(
      entryDate: date,
      content: content,
      emoji: emoji,
      tags: tags,
      structuredData: structuredData,
      title: title,
      usedPreference: usedPreference,
      generatedBody: generatedBody,
      structuredPatch: structuredPatch,
    );

    await _local.saveEntry(remoteEntry, isPending: false);
    _upsertNotifier(remoteEntry);
    return remoteEntry;
  }

  @override
  Future<DiaryEntry> updateReviewEntry({
    required DateTime entryDate,
    required String title,
    required String generatedBody,
    Map<String, dynamic>? structuredPatch,
  }) async {
    final date = _dateOnly(entryDate);

    final remoteEntry = await _remote.updateReviewEntry(
      entryDate: date,
      title: title,
      generatedBody: generatedBody,
      structuredPatch: structuredPatch,
    );

    await _local.saveEntry(remoteEntry, isPending: false);
    _upsertNotifier(remoteEntry);
    return remoteEntry;
  }

  @override
  Future<DiaryEntry> finalizeEntry({
    required DateTime entryDate,
    required String title,
    required String finalBody,
  }) async {
    final date = _dateOnly(entryDate);

    final remoteEntry = await _remote.finalizeEntry(
      entryDate: date,
      title: title,
      finalBody: finalBody,
    );

    await _local.saveEntry(remoteEntry, isPending: false);
    _upsertNotifier(remoteEntry);
    return remoteEntry;
  }

  @override
  Future<DiaryEntry> updateTags({
    required DateTime entryDate,
    List<String>? tags,
  }) async {
    final date = _dateOnly(entryDate);

    final remoteEntry = await _remote.updateTags(entryDate: date, tags: tags);
    await _local.saveEntry(remoteEntry, isPending: false);
    _upsertNotifier(remoteEntry);
    return remoteEntry;
  }

  @override
  Future<DiaryEntry> updateEmoji({
    required DateTime entryDate,
    required String emoji,
  }) async {
    final date = _dateOnly(entryDate);

    final remoteEntry = await _remote.updateEmoji(
      entryDate: date,
      emoji: emoji,
    );
    await _local.saveEntry(remoteEntry, isPending: false);
    _upsertNotifier(remoteEntry);
    return remoteEntry;
  }

  @override
  Future<DiaryImage> addDiaryImage({
    required String diaryId,
    required String storagePath,
  }) {
    return _remote.insertDiaryImage(diaryId: diaryId, storagePath: storagePath);
  }

  /// UI should use localPath, not remotePath.
  @override
  Future<List<DiaryImage>> fetchDiaryImages({required String diaryId}) async {
    final remoteImages = await _remote.fetchDiaryImages(diaryId: diaryId);

    if (remoteImages.isEmpty) {
      return (await _imageLocal?.getImagesByDiaryId(diaryId)) ?? [];
    }

    final cached = (await _imageLocal?.getImagesByDiaryId(diaryId)) ?? [];
    final cacheMap = <String, DiaryImage>{
      for (final img in cached) '${img.diaryId}|${img.remotePath}': img,
    };

    final result = <DiaryImage>[];

    for (final remote in remoteImages) {
      final key = '${remote.diaryId}|${remote.remotePath}';
      final cachedImg = cacheMap[key];

      if (cachedImg != null && await _fileExists(cachedImg.localPath)) {
        final merged = remote.copyWith(
          localPath: cachedImg.localPath,
          cameraPath: cachedImg.cameraPath,
        );
        await _imageLocal?.upsertImage(merged);
        result.add(merged);
        continue;
      }

      String? localPath;
      if (_downloader != null && remote.remotePath.isNotEmpty) {
        try {
          localPath = await _downloader!.downloadDiaryImageToLocal(
            remotePath: remote.remotePath,
            diaryId: remote.diaryId,
          );
        } catch (e) {
          debugPrint('downloadDiaryImageToLocal failed: $e');
        }
      }

      final merged = remote.copyWith(
        localPath: localPath,
        cameraPath: cachedImg?.cameraPath,
      );

      await _imageLocal?.upsertImage(merged);
      result.add(merged);
    }

    return result;
  }

  @override
  Future<void> deleteDiaryImage({required String imageId}) async {
    try {
      await _remote.deleteDiaryImage(imageId: imageId);
    } finally {
      await _imageLocal?.deleteImageById(imageId);
    }
  }

  /// IMPORTANT:
  /// localFilePath can be either:
  /// - a raw picker path
  /// - or an existing app-local path
  ///
  /// We normalize it here:
  /// 1. copy into app sandbox if fileManager exists
  /// 2. enqueue the sandbox localPath
  @override
  Future<void> addDiaryImageByDate({
    required DateTime entryDate,
    required String localFilePath,
    String? cameraPath,
  }) async {
    String finalLocalPath = localFilePath;
    String? finalCameraPath = cameraPath;

    if (_fileManager != null) {
      try {
        final copied = await _fileManager!.copyImageToAppLocalDir(
          entryDate: _dateOnly(entryDate),
          sourceFilePath: localFilePath,
        );

        // If we copied successfully:
        // - keep original source as cameraPath if not already provided
        // - use copied app-local file as localPath
        finalCameraPath = finalCameraPath ?? localFilePath;
        finalLocalPath = copied;
      } catch (e, st) {
        debugPrint('copyImageToAppLocalDir failed: $e');
        debugPrint('$st');
        // fallback: keep original localFilePath
      }
    }

    await _local.enqueuePendingImage(
      entryDate: _dateOnly(entryDate),
      cameraPath: finalCameraPath,
      localPath: finalLocalPath,
    );
  }

  @override
  Future<void> deletePendingImagesByDate({required DateTime entryDate}) async {
    await _local.deletePendingImagesByDate(_dateOnly(entryDate));
  }

  /// Upload pending images -> insert into remote DB -> cache localPath on current device.
  @override
  Future<void> syncData() async {
    if (_uploader == null) return;

    final pending = await _local.getPendingImages();
    if (pending.isEmpty) return;

    final remoteEntries = await fetchEntries();

    for (final p in pending) {
      final entryDate = DateTime.tryParse(p.entryDate);
      if (entryDate == null) continue;

      final dateOnly = _dateOnly(entryDate);

      final matches = remoteEntries.where(
        (e) => _dateOnly(e.entryDate) == dateOnly,
      );
      if (matches.isEmpty) continue;

      final diaryId = matches.first.id;

      final remotePath = await _uploader!.uploadDiaryImage(
        entryDate: dateOnly,
        localFilePath: p.localPath,
      );

      final inserted = await _remote.insertDiaryImage(
        diaryId: diaryId,
        storagePath: remotePath,
      );

      await _imageLocal?.upsertImage(
        inserted.copyWith(localPath: p.localPath, cameraPath: p.cameraPath),
      );

      try {
        await _local.markPendingImageUploaded(id: p.id, remotePath: remotePath);
      } catch (_) {}

      await _local.deletePendingImageById(p.id);
    }
  }

  @override
  Future<void> deleteDiary({required DateTime entryDate}) async {
    final date = _dateOnly(entryDate);
    final existing = await readDiary(entryDate: date);

    try {
      await _remote.deleteDiary(entryDate: date);
    } catch (_) {}

    await _local.deleteEntryByDate(date);

    final pendingForDay = await _local.getPendingImagesByDate(date);
    for (final p in pendingForDay) {
      await _local.deletePendingImageById(p.id);
    }

    if (existing != null && !existing.id.startsWith('local_')) {
      await _imageLocal?.deleteImagesByDiaryId(existing.id);
    }

    final current = List<DiaryEntry>.from(_entries.value);
    current.removeWhere((e) => _dateOnly(e.entryDate) == date);
    _entries.value = current;
  }

  @override
  Future<List<DiaryAIGeneration>> fetchAIGenerations({
    required String diaryId,
  }) {
    return _remote.fetchAIGenerations(diaryId: diaryId);
  }

  void _upsertNotifier(DiaryEntry updated) {
    final date = _dateOnly(updated.entryDate);
    final current = List<DiaryEntry>.from(_entries.value);
    final idx = current.indexWhere((e) => _dateOnly(e.entryDate) == date);
    if (idx >= 0) {
      current[idx] = updated;
    } else {
      current.insert(0, updated);
    }
    _entries.value = current;
  }

  @override
  Future<List<String>> fetchRecommendedTags() {
    return _remote.fetchRecommendedTags();
  }
}
