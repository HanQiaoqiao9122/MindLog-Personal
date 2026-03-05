import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import '../../../data/repositories/diary_repository.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:async';
import '../../../data/model/diary_entry.dart';

enum CaptureStep { reflection, mood, processing, result }

class CaptureViewModel extends ChangeNotifier {
  final IDiaryRepository _repository;

  CaptureViewModel({required IDiaryRepository repository})
      : _repository = repository;

  // ---- existing fields you already have ----
  CaptureStep _step = CaptureStep.reflection;
  CaptureStep get step => _step;

  final TextEditingController reflectionController = TextEditingController();

  String? _mood; // your emoji key like 'happy'
  String? get mood => _mood;

  final List<String> _tags = [];
  List<String> get tags => List.unmodifiable(_tags);

  final List<XFile> _images = [];
  List<XFile> get images => List.unmodifiable(_images);

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  // ---- NEW: AI result editing state ----
  DiaryEntry? _aiEntry;
  DiaryEntry? get aiEntry => _aiEntry;

  final TextEditingController resultEditController = TextEditingController();

  StreamSubscription? _waitSub; // not required, but keep for cancellation
  VoidCallback? _entriesListener;

  void goTo(CaptureStep s) {
    _step = s;
    notifyListeners();
  }

  void setMood(String value) {
    _mood = value;
    notifyListeners();
  }

  DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  DiaryEntry? _findEntryForDate(DateTime date, List<DiaryEntry> list) {
    final target = _dateOnly(date);
    for (final e in list) {
      if (_dateOnly(e.entryDate) == target) return e;
    }
    return null;
  }

  bool _isAIDraftReady(DiaryEntry e) {
    final gb = (e.generatedBody ?? '').trim();
    // 你们的 schema 里 isAIDraftReady: status=need_review && hasGeneratedBody
    // 但为了更稳，这里只要 generatedBody 有值就认为 ready
    return gb.isNotEmpty || e.status == 'need_review';
  }

  /// ✅ 用户点击提交：创建 diary -> 跳 processing -> 等 webhook 回写 -> 跳 result
  Future<void> submitAndWaitAI({
    required VoidCallback onSaved, // 如果你还想在最终完成时回 timeline
    Duration timeout = const Duration(seconds: 45),
  }) async {
    final raw = reflectionController.text.trim();
    if (raw.isEmpty) return;

    final entryDate = DateTime.now();
    final emojiKey = (_mood ?? '').trim();
    if (emojiKey.isEmpty) {
      throw StateError('emoji/mood is required before createDiary');
    }

    _isLoading = true;
    notifyListeners();

    try {
      // 1) create (raw draft + enqueue images)
      final imageInputs =
          _selectedImages.map((x) => DiaryImageInput(cameraPath: x.path)).toList();

      final input = DiaryCreateInput(
        entryDate: entryDate,
        content: raw,
        emoji: emojiKey,
        tags: _selectedTags.isEmpty ? null : List.unmodifiable(_selectedTags),
        structuredData: {
          'mood': emojiKey,
          // 可选：你也可以放别的字段
        },
        images: imageInputs.isEmpty ? null : imageInputs,
      );

      await _repository.createDiary(input);

      // 2) go processing and wait for AI update
      goTo(CaptureStep.processing);

      final ok = await _waitForAIDraft(entryDate, timeout: timeout);
      if (!ok) {
        // 超时：你可以选择提示用户“稍后再看”，或继续停留 processing
        // 这里我保持在 processing，并把 loading 关掉
        debugPrint('AI draft timeout for $entryDate');
      }
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> _waitForAIDraft(DateTime entryDate,
      {required Duration timeout}) async {
    // 先清理旧监听
    _disposeWaitListener();

    final completer = Completer<bool>();
    final deadline = DateTime.now().add(timeout);

    void check() {
      final list = _repository.entriesNotifier.value;
      final e = _findEntryForDate(entryDate, list);
      if (e == null) return;

      if (_isAIDraftReady(e)) {
        _aiEntry = e;

        // 把 AI draft 放进可编辑 controller（你 result 页直接用这个）
        resultEditController.text = (e.generatedBody ?? '').trim();

        goTo(CaptureStep.result);

        _disposeWaitListener();
        if (!completer.isCompleted) completer.complete(true);
      }
    }

    // 先检查一次（可能 webhook 很快已经写回）
    check();

    // 监听 entriesNotifier（你的 repo realtime 会更新它）
    _entriesListener = () {
      // 如果超时了也结束
      if (DateTime.now().isAfter(deadline)) {
        _disposeWaitListener();
        if (!completer.isCompleted) completer.complete(false);
        return;
      }
      check();
    };

    _repository.entriesNotifier.addListener(_entriesListener!);

    // 再加一个 timeout 保险
    Future.delayed(timeout).then((_) {
      if (!completer.isCompleted) {
        _disposeWaitListener();
        completer.complete(false);
      }
    });

    return completer.future;
  }

  void _disposeWaitListener() {
    if (_entriesListener != null) {
      _repository.entriesNotifier.removeListener(_entriesListener!);
      _entriesListener = null;
    }
  }

  /// ✅ 用户在 Result 页编辑后点击保存：写 final_body
  Future<void> finalizeEditedResult(VoidCallback onFinish) async {
    final e = _aiEntry;
    if (e == null) return;

    final edited = resultEditController.text.trim();
    if (edited.isEmpty) return;

    _isLoading = true;
    notifyListeners();

    try {
      // 用 updateDiary 的 finalize action（你的 repo 已实现）
      await _repository.updateDiary(
        entryDate: e.entryDate,
        patch: DiaryUpdatePatch(
          finalize: true,
          // title 你可以传 e.title 或者让用户也编辑 title
          title: e.title ?? '',
          finalBody: edited,
        ),
      );

      onFinish();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposeWaitListener();
    reflectionController.dispose();
    resultEditController.dispose();
    super.dispose();
  }
}