// lib/data/repositories/diary_repository.dart

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../model/diary_entry.dart';
import '../model/diary_schema.dart';
import '../model/diary_image.dart';
import '../model/diary_ai_generation.dart';
import '../services/supabase_service.dart';
import 'diary_local_data_source.dart';
import 'diary_remote_data_source.dart';

// ============================================================================
// 1) UI-facing DTOs (CRUD inputs)
// ============================================================================

/// 3-path image input required by new requirement.
class DiaryImageInput {
  /// Path returned by camera/gallery picker (may be temp).
  final String? cameraPath;

  /// Path saved into app local storage (offline reliable).
  final String? localPath;

  /// Supabase storage path (remote) - optional / informational at UI time.
  final String? remotePath;

  const DiaryImageInput({this.cameraPath, this.localPath, this.remotePath});

  /// Best effort local usable path.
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

/// Create input: UI sends one object instead of scattered params.
class DiaryCreateInput {
  final DateTime entryDate;
  final String content;
  final String emoji; // UI uses "happy" etc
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

/// Patch object: single entry point for all updates (including tags/images).
class DiaryUpdatePatch {
  // Raw draft fields (must always be saved; AI won't overwrite)
  final String? content;
  final String? emoji;
  final List<String>? tags;
  final Map<String, dynamic>? structuredData;

  // AI/review editable fields (when status=need_review, user can edit without consuming AI)
  final String? title;
  final String? generatedBody;
  final Map<String, dynamic>? structuredPatch;

  // Finalization fields
  final String? finalBody;

  // Images update (0..3). UI should send full desired list each time.
  final List<DiaryImageInput>? images;

  // Actions
  final bool regenerateAI; // requestRegenerate (RPC)
  final bool finalize; // save final
  final bool saveOriginalOnly; // finalize using raw content
  final bool
  clearPreviousOnRegenerate; // clear title/generated/final before regenerate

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

/// Upload local file to storage -> return storagePath.
abstract class IDiaryImageUploader {
  Future<String> uploadDiaryImage({
    required DateTime entryDate,
    required String localFilePath,
  });
}

abstract class IDiaryRepository {
  // -----------------------
  // CRUD (UI should use these)
  // -----------------------
  Future<DiaryEntry> createDiary(DiaryCreateInput input);
  Future<DiaryEntry?> readDiary({required DateTime entryDate});
  Future<List<DiaryEntry>> listDiaries();
  Future<DiaryEntry> updateDiary({
    required DateTime entryDate,
    required DiaryUpdatePatch patch,
  });
  Future<void> deleteDiary({required DateTime entryDate});

  /// Query current user's historical tags, ordered by usage count desc.
  Future<List<String>> fetchRecommendedTags();

  // -----------------------
  // Existing API (building blocks / backwards compatible)
  // -----------------------
  Future<List<DiaryEntry>> fetchEntries();

  Future<DiaryEntry> saveOfflineDraft({
    required DateTime entryDate,
    required String content,
    required String emoji,
    List<String>? tags,
    Map<String, dynamic>? structuredData,
  });

  /// (Legacy) App-driven AI generation (should NOT be used in new flow).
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

  /// Save user edits to AI draft (title/generatedBody) WITHOUT consuming an AI count.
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

  /// UI entrypoint: request AI (re)generation via RPC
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
  });

  /// Clear all pending images for the given day (used when replacing image list)
  Future<void> deletePendingImagesByDate({required DateTime entryDate});

  /// Realtime listener lifecycle
  void startRealtime();
  Future<void> stopRealtime();

  Future<void> syncData();

  /// NEW: AI generation history (read)
  Future<List<DiaryAIGeneration>> fetchAIGenerations({required String diaryId});

  ValueNotifier<List<DiaryEntry>> get entriesNotifier;
}

// ============================================================================
// 3) Repo implementation (everything below)
// ============================================================================

class DiaryRepository implements IDiaryRepository {
  final IDiaryLocalDataSource _local;
  final IDiaryRemoteDataSource _remote;
  final IDiaryImageUploader? _uploader;

  final ValueNotifier<List<DiaryEntry>> _entries =
      ValueNotifier<List<DiaryEntry>>(<DiaryEntry>[]);

  @override
  ValueNotifier<List<DiaryEntry>> get entriesNotifier => _entries;

  RealtimeChannel? _diaryChannel;
  bool _realtimeStarted = false;

  DiaryRepository({
    required IDiaryLocalDataSource local,
    required IDiaryRemoteDataSource remote,
    IDiaryImageUploader? uploader,
  }) : _local = local,
       _remote = remote,
       _uploader = uploader;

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

  // -----------------------
  // Helpers
  // -----------------------

  /// Prefer notifier cache; fallback to local DB.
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

    // "update images" means REPLACE list, not append.
    await deletePendingImagesByDate(entryDate: entryDate);

    // enforce max 3
    final limited = images.length <= 3 ? images : images.take(3).toList();

    for (final img in limited) {
      final local = img.bestLocalPath;
      if (local == null || local.isEmpty) continue;

      await addDiaryImageByDate(entryDate: entryDate, localFilePath: local);
    }
  }

  // -----------------------
  // CRUD (UI should use these)
  // -----------------------

  @override
  Future<DiaryEntry> createDiary(DiaryCreateInput input) async {
    final date = _dateOnly(input.entryDate);

    // 1) create/save local draft (offline-first + tries remote)
    final entry = await saveOfflineDraft(
      entryDate: date,
      content: input.content,
      emoji: input.emoji,
      tags: input.tags,
      structuredData: input.structuredData,
    );

    // 2) images: replace pending list for that date (max 3)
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

    // Resolve baseline values needed for internal commands.
    final resolvedContent = patch.content ?? existing?.content;
    final resolvedEmoji = patch.emoji ?? existing?.emoji;
    final resolvedTags = patch.tags ?? existing?.tags;
    final resolvedStructuredData =
        patch.structuredData ?? existing?.structuredData;

    // 0) Images update (field change, not separate API)
    if (patch.images != null) {
      await _applyImagesByDate(entryDate: date, images: patch.images);
    }

    // ---- Priority 1: Regenerate AI (action) ----
    // Required order:
    //   (1) saveOfflineDraft
    //   (2) requestRegenerate (RPC)
    if (patch.regenerateAI) {
      if (resolvedContent == null || resolvedEmoji == null) {
        // do NOT fallback to a hardcoded emoji like 🙂; UI uses "happy"
        throw StateError(
          'updateDiary(regenerateAI=true) requires content+emoji (existing or patched). '
          'Please call createDiary/saveOfflineDraft first.',
        );
      }

      // (1) Save latest raw draft first
      final saved = await saveOfflineDraft(
        entryDate: date,
        content: resolvedContent,
        emoji: resolvedEmoji,
        tags: resolvedTags,
        structuredData: resolvedStructuredData,
      );

      // (2) Trigger AI generation via RPC
      final regenerated = await requestRegenerate(
        entryDate: date,
        clearPrevious: patch.clearPreviousOnRegenerate,
      );

      // Defensive: keep draft fields consistent in case server returns older snapshot
      return regenerated.copyWith(
        content: saved.content,
        emoji: saved.emoji,
        tags: saved.tags,
        structuredData: saved.structuredData,
        // keep status from server/local optimistic patch
      );
    }

    // ---- Priority 2: Finalize (action) ----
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

    // ---- Priority 3: Save edits to AI result without consuming AI ----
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

    // ---- Priority 4: Emoji-only update ----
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

    // ---- Priority 5: Tags-only update ----
    if (patch.tags != null &&
        patch.content == null &&
        patch.emoji == null &&
        patch.structuredData == null &&
        patch.title == null &&
        patch.generatedBody == null &&
        patch.finalBody == null) {
      return updateTags(entryDate: date, tags: patch.tags);
    }

    // ---- Priority 6: Raw draft fields update ----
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

    // Nothing to do
    if (!patch.hasAnyFieldChange && !patch.isAnyAction) {
      if (existing != null) return existing;
      throw StateError(
        'updateDiary called but entry not found and patch is empty.',
      );
    }

    // If only images changed, we already applied it above.
    if (patch.images != null && existing != null) return existing;

    throw StateError('Unsupported patch combination: $patch');
  }

  // -----------------------
  // Realtime (filtered by user)
  // -----------------------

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

              // DELETE
              if (payload.eventType == PostgresChangeEvent.delete) {
                final oldMap = (oldRow is Map)
                    ? oldRow.cast<String, dynamic>()
                    : null;

                // hard filter by user_id (defensive)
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

              // INSERT / UPDATE
              if (newRow is Map) {
                final map = newRow.cast<String, dynamic>();

                // hard filter by user_id (defensive)
                if (uid != null) {
                  final rowUid = map['user_id']?.toString();
                  if (rowUid != uid) return;
                }

                final entry = DiaryEntry.fromJson(map);

                // remote record => synced
                await _local.saveEntry(entry, isPending: false);

                // notifier update
                _upsertNotifier(entry);
              }
            } catch (_) {
              // swallow realtime errors
            }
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

  // -----------------------
  // READ timeline (existing)
  // -----------------------

  @override
  Future<List<DiaryEntry>> fetchEntries() async {
    try {
      final remoteEntries = await _remote.fetchEntries();

      // merge local pending entries (remote may not have those dates)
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

      // Sort by entry_date desc, then updated_at desc (best-effort)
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

      // cache remote entries locally as non-pending (DO NOT wipe pending)
      await _local.saveEntries(remoteEntries, isPending: false);

      return merged;
    } catch (_) {
      // offline fallback
      final localEntries = await _local.getEntries();
      _entries.value = localEntries;
      return localEntries;
    }
  }

  // -----------------------
  // Draft save (offline-first)
  // -----------------------

  @override
  Future<DiaryEntry> saveOfflineDraft({
    required DateTime entryDate,
    required String content,
    required String emoji,
    List<String>? tags,
    Map<String, dynamic>? structuredData,
  }) async {
    final date = _dateOnly(entryDate);

    // inherit origin/status/title/... if exists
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

    // is_pending only means "not synced to cloud"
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

  // -----------------------
  // request AI regenerate (RPC)
  // -----------------------

  @override
  Future<DiaryEntry> requestRegenerate({
    required DateTime entryDate,
    bool clearPrevious = false,
  }) async {
    final date = _dateOnly(entryDate);

    final existing = await _getExistingEntryByDate(date);
    if (existing == null) {
      // do not create fake emoji/content; UI must have saved draft first
      throw StateError(
        'requestRegenerate requires an existing draft for that day. '
        'Call createDiary/saveOfflineDraft first.',
      );
    }

    // optimistic local patch for UI
    final patched = existing.copyWith(
      status: DiarySchema.statusNeedRegenerate,
      title: clearPrevious ? null : existing.title,
      generatedBody: clearPrevious ? null : existing.generatedBody,
      finalBody: clearPrevious ? null : existing.finalBody,
      updatedAt: DateTime.now(),
    );

    await _local.saveEntry(patched, isPending: false);
    _upsertNotifier(patched);

    // remote request (RPC)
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

  // -----------------------
  // Legacy AI upsert (keep for compatibility)
  // -----------------------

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

  // -----------------------
  // Review edit (no AI count)
  // -----------------------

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

  // -----------------------
  // Finalize
  // -----------------------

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

  // -----------------------
  // Tags / Emoji
  // -----------------------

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

  // -----------------------
  // Images (remote DB)
  // -----------------------

  @override
  Future<DiaryImage> addDiaryImage({
    required String diaryId,
    required String storagePath,
  }) {
    return _remote.insertDiaryImage(diaryId: diaryId, storagePath: storagePath);
  }

  @override
  Future<List<DiaryImage>> fetchDiaryImages({required String diaryId}) {
    return _remote.fetchDiaryImages(diaryId: diaryId);
  }

  @override
  Future<void> deleteDiaryImage({required String imageId}) {
    return _remote.deleteDiaryImage(imageId: imageId);
  }

  // -----------------------
  // Images (offline queue)
  // -----------------------

  @override
  Future<void> addDiaryImageByDate({
    required DateTime entryDate,
    required String localFilePath,
  }) async {
    await _local.enqueuePendingImage(
      entryDate: _dateOnly(entryDate),
      localPath: localFilePath,
    );
  }

  @override
  Future<void> deletePendingImagesByDate({required DateTime entryDate}) async {
    await _local.deletePendingImagesByDate(_dateOnly(entryDate));
  }

  /// Upload pending images -> insert into diary_images -> delete pending row.
  /// DB enforces max 3 images per diary.
  @override
  Future<void> syncData() async {
    if (_uploader == null) return;

    final pending = await _local.getPendingImages();
    if (pending.isEmpty) return;

    // Fetch remote entries once so we can map entryDate -> diaryId
    final remoteEntries = await fetchEntries();

    for (final p in pending) {
      final entryDate = DateTime.tryParse(p.entryDate);
      if (entryDate == null) continue;

      final dateOnly = _dateOnly(entryDate);

      // Find the diary row on remote (same day)
      final matches = remoteEntries.where(
        (e) => _dateOnly(e.entryDate) == dateOnly,
      );
      if (matches.isEmpty) continue;

      final diaryId = matches.first.id;

      final remotePath = await _uploader!.uploadDiaryImage(
        entryDate: dateOnly,
        localFilePath: p.localPath,
      );

      await _remote.insertDiaryImage(diaryId: diaryId, storagePath: remotePath);

      try {
        await _local.markPendingImageUploaded(id: p.id, remotePath: remotePath);
      } catch (_) {}

      await _local.deletePendingImageById(p.id);
    }
  }

  // -----------------------
  // Delete diary (remote + local + pending images)
  // -----------------------

  @override
  Future<void> deleteDiary({required DateTime entryDate}) async {
    final date = _dateOnly(entryDate);

    try {
      await _remote.deleteDiary(entryDate: date);
    } catch (_) {}

    await _local.deleteEntryByDate(date);

    final pendingForDay = await _local.getPendingImagesByDate(date);
    for (final p in pendingForDay) {
      await _local.deletePendingImageById(p.id);
    }

    final current = List<DiaryEntry>.from(_entries.value);
    current.removeWhere((e) => _dateOnly(e.entryDate) == date);
    _entries.value = current;
  }

  // -----------------------
  // AI generation history (read)
  // -----------------------

  @override
  Future<List<DiaryAIGeneration>> fetchAIGenerations({
    required String diaryId,
  }) {
    return _remote.fetchAIGenerations(diaryId: diaryId);
  }

  // -----------------------
  // notifier helper
  // -----------------------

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
