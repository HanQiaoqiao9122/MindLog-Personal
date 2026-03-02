// lib/data/repositories/diary_crud_facade.dart

// - Entry status: raw_draft / need_review / need_regenerate / final
// - AI generation is NOT called by App anymore.
//   App only saves latest raw draft -> requestRegenerate() (RPC) -> webhook triggers edge function.
// - Repo should listen to Supabase Realtime and update UI when status becomes need_review.
//

import 'dart:async';

import 'package:mindlog/data/repositories/diary_repository.dart';
import 'package:mindlog/data/model/diary_entry.dart';
import 'package:mindlog/data/model/diary_schema.dart';

/// 3-path image input required by new requirement.
class DiaryImageInput {
  /// Path returned by camera/gallery picker (may be temp).
  final String? cameraPath;

  /// Path saved into app local storage (offline reliable).
  final String? localPath;

  /// Supabase storage path (remote).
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
  final bool regenerateAI; // requestRegenerate (RPC), no AI content from app
  final bool finalize; // save final
  final bool saveOriginalOnly; // finalize using raw content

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
        'regenerateAI=$regenerateAI, finalize=$finalize, saveOriginalOnly=$saveOriginalOnly'
        ')';
  }
}

/// CRUD interface exposed to UI (diary only).
abstract class IDiaryCrudRepository {
  Future<DiaryEntry> createDiary(DiaryCreateInput input);
  Future<DiaryEntry?> readDiary({required DateTime entryDate});
  Future<List<DiaryEntry>> listDiaries();

  Future<DiaryEntry> updateDiary({
    required DateTime entryDate,
    required DiaryUpdatePatch patch,
  });

  Future<void> deleteDiary({required DateTime entryDate});
}

/// Implementation: UI talks CRUD, internal routes to your command repository.
class DiaryCrudFacadeRepository implements IDiaryCrudRepository {
  final IDiaryRepository _repo;

  DiaryCrudFacadeRepository(this._repo);

  // ---------- CRUD ----------

  @override
  Future<DiaryEntry> createDiary(DiaryCreateInput input) async {
    final date = _dateOnly(input.entryDate);

    // 1) create/save local draft (offline-first)
    final entry = await _repo.saveOfflineDraft(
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
    final all = await _repo.fetchEntries();
    try {
      return all.firstWhere((e) => _dateOnly(e.entryDate) == date);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<List<DiaryEntry>> listDiaries() => _repo.fetchEntries();

  @override
  Future<DiaryEntry> updateDiary({
    required DateTime entryDate,
    required DiaryUpdatePatch patch,
  }) async {
    final date = _dateOnly(entryDate);

    // Load current entry (if exists) to support defaults.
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
    // ✅ Required order:
    //   (1) saveOfflineDraft => ensures latest content is persisted to Supabase when online
    //   (2) requestRegenerate => triggers edge generation (RPC)
    if (patch.regenerateAI) {
      if (resolvedContent == null || resolvedEmoji == null) {
        throw StateError(
          'updateDiary(regenerateAI=true) requires content+emoji (existing or patched).',
        );
      }

      // (1) Save latest raw draft first (offline-first + remote RPC when online)
      final saved = await _repo.saveOfflineDraft(
        entryDate: date,
        content: resolvedContent,
        emoji: resolvedEmoji,
        tags: resolvedTags,
        structuredData: resolvedStructuredData,
      );

      // (2) Trigger AI generation via repo.requestRegenerate (NO status string in facade)
      final regenerated = await _repo.requestRegenerate(
        entryDate: date,
        clearPrevious:
            false, // default: keep old content (UI can choose to expose a flag later)
      );

      // Defensive: keep draft fields consistent in case server returns older snapshot
      return regenerated.copyWith(
        content: saved.content,
        emoji: saved.emoji,
        tags: saved.tags,
        structuredData: saved.structuredData,
        // also ensure status is the expected one while waiting
        status: DiarySchema.statusNeedRegenerate,
      );
    }

    // ---- Priority 2: Finalize (action) ----
    if (patch.finalize || patch.saveOriginalOnly) {
      final finalBody = patch.saveOriginalOnly
          ? (resolvedContent ?? '')
          : (patch.finalBody ?? '');

      if (finalBody.isEmpty) {
        throw StateError(
          'updateDiary(finalize/saveOriginalOnly) requires finalBody or existing/patched content.',
        );
      }

      final title = patch.title ?? existing?.title ?? _defaultTitle(date);

      return _repo.finalizeEntry(
        entryDate: date,
        title: title,
        finalBody: finalBody,
      );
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

      return _repo.updateReviewEntry(
        entryDate: date,
        title: title,
        generatedBody: generatedBody,
        structuredPatch: patch.structuredPatch,
      );
    }

    // ---- Priority 4: Emoji-only update ----
    if (patch.emoji != null &&
        patch.content == null &&
        patch.structuredData == null &&
        patch.tags == null &&
        patch.title == null &&
        patch.generatedBody == null &&
        patch.finalBody == null) {
      return _repo.updateEmoji(entryDate: date, emoji: patch.emoji!);
    }

    // ---- Priority 5: Tags-only update ----
    if (patch.tags != null) {
      return _repo.updateTags(entryDate: date, tags: patch.tags);
    }

    // ---- Priority 6: Raw draft fields update ----
    if (patch.content != null ||
        patch.emoji != null ||
        patch.structuredData != null) {
      if (resolvedContent == null || resolvedEmoji == null) {
        throw StateError(
          'updateDiary(draft fields) requires content+emoji (existing or patched).',
        );
      }
      return _repo.saveOfflineDraft(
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

  @override
  Future<void> deleteDiary({required DateTime entryDate}) async {
    await _repo.deleteDiary(entryDate: _dateOnly(entryDate));
  }

  // ---------- Helpers ----------

  DateTime _dateOnly(DateTime dt) => DateTime(dt.year, dt.month, dt.day);

  String _defaultTitle(DateTime date) =>
      '${date.year}-${_two(date.month)}-${_two(date.day)}';

  String _two(int n) => n < 10 ? '0$n' : '$n';

  Future<void> _applyImagesByDate({
    required DateTime entryDate,
    required List<DiaryImageInput>? images,
  }) async {
    if (images == null) return;

    // IMPORTANT: "update images" means REPLACE list, not append.
    await _repo.deletePendingImagesByDate(entryDate: entryDate);

    // enforce max 3
    final limited = images.length <= 3 ? images : images.take(3).toList();

    for (final img in limited) {
      final local = img.bestLocalPath;
      if (local == null || local.isEmpty) continue;

      await _repo.addDiaryImageByDate(
        entryDate: entryDate,
        localFilePath: local,
      );
    }
  }
}
