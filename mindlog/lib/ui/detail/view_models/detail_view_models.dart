import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../data/model/diary_entry.dart';
import '../../../data/model/diary_image.dart';
import '../../../data/repositories/diary_repository.dart';
import '../../core/models/mood.dart';

class DetailViewModel extends ChangeNotifier {
  final IDiaryRepository _repository;
  DiaryEntry _entry;
  DiaryEntry get entry => _entry;

  DetailViewModel({
    required DiaryEntry entry,
    required IDiaryRepository repository,
  })  : _entry = entry,
        _repository = repository {
    _initControllers();
    fetchImagesIfNeeded();
  }

  // ---------------------------
  // Controllers
  // ---------------------------
  late final TextEditingController titleController;
  late final TextEditingController bodyController;

  void _initControllers() {
    titleController = TextEditingController(text: _entry.title ?? '');
    bodyController = TextEditingController(
      text: _entry.generatedBody ?? _entry.finalBody ?? _entry.content,
    );
  }

  @override
  void dispose() {
    _disposeRegenerateListener();
    titleController.dispose();
    bodyController.dispose();
    super.dispose();
  }

  // ---------------------------
  // UI State
  // ---------------------------
  bool _isEditing = false;
  bool get isEditing => _isEditing;

  bool _isSaving = false;
  bool get isSaving => _isSaving;

  bool _showOriginal = false;
  bool get showOriginal => _showOriginal;

  String? _error;
  String? get error => _error;

  // regenerate state
  bool _isRegenerating = false;
  bool get isRegenerating => _isRegenerating;

  VoidCallback? _entriesListener;

  // ---------------------------
  // Images State
  // ---------------------------
  bool _isLoadingImages = false;
  bool get isLoadingImages => _isLoadingImages;

  final List<String> _imageUrls = [];
  List<String> get imageUrls => List.unmodifiable(_imageUrls);

  // ---------------------------
  // Derived values for UI
  // ---------------------------
  DateTime get date => _entry.entryDate;

  String get bigDay => date.day.toString();

  String get monthShort {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return months[date.month - 1];
  }

  String get weekdayName {
    const days = [
      'Monday', 'Tuesday', 'Wednesday',
      'Thursday', 'Friday', 'Saturday', 'Sunday'
    ];
    return days[date.weekday - 1];
  }

  String get dateLine => '$monthShort ${date.year} / $weekdayName';

  String get moodEmoji {
    final moodKey = (_entry.emoji).trim();
    return MoodX.fromKey(moodKey).emoji;
  }

  String get moodLabel {
    final moodKey = (_entry.emoji).trim();
    if (moodKey.isEmpty) return 'NEUTRAL';
    return moodKey.toUpperCase();
  }

  List<String> get tags => _entry.tags ?? const [];

  /// detail 主正文优先显示 finalBody，其次 generatedBody，再其次 content
  /// 因为你这个页面 regenerate 完成后会自动把 generatedBody 写进 finalBody
  String get displayedBody {
    final finalText = (_entry.finalBody ?? '').trim();
    if (finalText.isNotEmpty) return finalText;

    final generatedText = (_entry.generatedBody ?? '').trim();
    if (generatedText.isNotEmpty) return generatedText;

    return _entry.content;
  }

  /// 原始输入
  String get originalInput => _entry.content;

  /// 剩余 AI 次数
  int get remainingRegenerations {
    const max = 3;
    final left = max - _entry.aiCount;
    final content = _entry.content;
    debugPrint("=============={$content}=================");
    return left < 0 ? 0 : left;
  }

  // ---------------------------
  // Helpers
  // ---------------------------
  DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  bool _sameDay(DateTime a, DateTime b) => _dateOnly(a) == _dateOnly(b);

  DiaryEntry? _findEntryForDate(DateTime date, List<DiaryEntry> list) {
    for (final e in list) {
      if (_sameDay(e.entryDate, date)) return e;
    }
    return null;
  }

  bool _isRegeneratedDraftReady(DiaryEntry e) {
    final generated = (e.generatedBody ?? '').trim();

    // 只要后端已经写回 generatedBody，就认为可以进入 finalize
    if (generated.isNotEmpty) return true;

    // 兼容状态判断
    return e.status == 'need_review' || e.status == 'final';
  }

  void _replaceEntry(DiaryEntry newEntry) {
    _entry = newEntry;

    if (!_isEditing) {
      titleController.text = _entry.title ?? '';
      bodyController.text = displayedBody;
    }

    notifyListeners();
  }

  void _disposeRegenerateListener() {
    if (_entriesListener != null) {
      _repository.entriesNotifier.removeListener(_entriesListener!);
      _entriesListener = null;
    }
  }

  // ---------------------------
  // Actions
  // ---------------------------
  void toggleOriginal() {
    _showOriginal = !_showOriginal;
    notifyListeners();
  }

  void startEditing() {
    _isEditing = true;
    _error = null;

    titleController.text = _entry.title ?? '';
    bodyController.text = displayedBody;

    notifyListeners();
  }

  void cancelEditing() {
    _isEditing = false;
    _error = null;

    titleController.text = _entry.title ?? '';
    bodyController.text = displayedBody;

    notifyListeners();
  }

  /// 保存用户对 AI draft 的编辑
  Future<void> saveEdits() async {
    _isSaving = true;
    _error = null;
    notifyListeners();

    try {
      final newTitle = titleController.text.trim();
      final newBody = bodyController.text.trim();

      if (newTitle.isEmpty) {
        throw Exception('Title cannot be empty');
      }
      if (newBody.isEmpty) {
        throw Exception('Body cannot be empty');
      }

      final updated = await _repository.updateReviewEntry(
        entryDate: _entry.entryDate,
        title: newTitle,
        generatedBody: newBody,
        structuredPatch: null,
      );

      _entry = _entry.copyWith(
        title: updated.title,
        generatedBody: updated.generatedBody,
        finalBody: updated.finalBody,
        tags: updated.tags,
        aiCount: updated.aiCount,
        status: updated.status,
        origin: updated.origin,
        updatedAt: updated.updatedAt,
        emoji: updated.emoji,
      );

      _isEditing = false;
    } catch (e) {
      _error = e.toString();
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  /// Detail 页专用 regenerate：
  /// 1. 改 status -> need_regenerate
  /// 2. 等 webhook 回写 generatedBody / status
  /// 3. 自动把 generatedBody 复制进 finalBody
  /// 4. 刷新 detail 展示内容
  Future<void> regenerateWithAI({
    Duration timeout = const Duration(seconds: 45),
  }) async {
    if (_isRegenerating) return;

    if (remainingRegenerations <= 0) {
      _error = 'No regenerations remaining.';
      notifyListeners();
      return;
    }

    _error = null;
    _isRegenerating = true;
    notifyListeners();

    try {
      _disposeRegenerateListener();

      // 先把当前这篇 diary 标记为需要 regenerate
      await _repository.updateDiary(
        entryDate: _entry.entryDate,
        patch: DiaryUpdatePatch(
          regenerateAI: true,
          content: _entry.content,
          emoji: _entry.emoji,
          tags: _entry.tags,
          structuredData: _entry.structuredData,
          clearPreviousOnRegenerate: true,
        ),
      );

      // 主动刷新一次，拿到最新 status
      await _repository.fetchEntries();

      final updatedDraft = await _waitForRegeneratedDraft(
        entryDate: _entry.entryDate,
        timeout: timeout,
      );

      if (updatedDraft == null) {
        throw Exception('AI regenerate timed out.');
      }

      final generated = (updatedDraft.generatedBody ?? '').trim();
      if (generated.isEmpty) {
        throw Exception('AI regenerate finished but generatedBody is empty.');
      }

      // 你的需求：前端把 generatedBody 复制到 finalBody
      final finalized = await _repository.updateDiary(
        entryDate: updatedDraft.entryDate,
        patch: DiaryUpdatePatch(
          finalize: true,
          title: (updatedDraft.title ?? '').trim().isEmpty
              ? '${updatedDraft.entryDate.year}-${updatedDraft.entryDate.month.toString().padLeft(2, '0')}-${updatedDraft.entryDate.day.toString().padLeft(2, '0')}'
              : updatedDraft.title!,
          finalBody: generated,
        ),
      );

      _replaceEntry(finalized);
    } catch (e, st) {
      debugPrint('regenerateWithAI failed: $e');
      debugPrint('$st');
      _error = e.toString();
      notifyListeners();
    } finally {
      _isRegenerating = false;
      _disposeRegenerateListener();
      notifyListeners();
    }
  }

  Future<DiaryEntry?> _waitForRegeneratedDraft({
    required DateTime entryDate,
    required Duration timeout,
  }) async {
    final completer = Completer<DiaryEntry?>();
    final deadline = DateTime.now().add(timeout);

    Timer? pollTimer;

    void finish(DiaryEntry? result) {
      pollTimer?.cancel();
      _disposeRegenerateListener();
      if (!completer.isCompleted) {
        completer.complete(result);
      }
    }

    void check() {
      final list = _repository.entriesNotifier.value;
      final e = _findEntryForDate(entryDate, list);
      if (e == null) return;

      // 实时更新当前 entry，保证界面状态同步
      _entry = e;
      notifyListeners();

      if (_isRegeneratedDraftReady(e)) {
        finish(e);
      }
    }

    check();

    _entriesListener = () {
      if (DateTime.now().isAfter(deadline)) {
        finish(null);
        return;
      }
      check();
    };

    _repository.entriesNotifier.addListener(_entriesListener!);

    pollTimer = Timer.periodic(const Duration(milliseconds: 1500), (_) async {
      if (DateTime.now().isAfter(deadline)) {
        finish(null);
        return;
      }

      try {
        await _repository.fetchEntries();
      } catch (_) {}
    });

    Future.delayed(timeout).then((_) {
      if (!completer.isCompleted) {
        finish(null);
      }
    });

    return completer.future;
  }

  // ---------------------------
  // Images
  // ---------------------------
  Future<void> fetchImagesIfNeeded() async {
    if (_entry.id.startsWith('local_')) return;

    _isLoadingImages = true;
    _error = null;
    notifyListeners();

    try {
      final imgs = await _repository.fetchDiaryImages(diaryId: _entry.id);

      const bucket = 'diary-images';
      final storage = Supabase.instance.client.storage.from(bucket);

      final urls = await Future.wait(
        imgs.take(3).map(
          (img) => storage.createSignedUrl(img.remotePath, 60 * 60),
        ),
      );

      _imageUrls
        ..clear()
        ..addAll(urls);
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoadingImages = false;
      notifyListeners();
    }
  }

  String _toPublicUrl(DiaryImage img) {
    const bucket = 'diary-images';
    return Supabase.instance.client.storage
        .from(bucket)
        .getPublicUrl(img.remotePath);
  }
}