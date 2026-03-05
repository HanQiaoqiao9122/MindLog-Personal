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
  String? _mood; // your emoji key like 'happy'
  DateTime? _dateTime;
  final List<String> _tags = [];
  final List<XFile> _images = [];
  bool _isLoading = false;
    // ---- AI result editing state ----
  DiaryEntry? _aiEntry;
  int? _aiCount=0;

//getter
  CaptureStep get step => _step;
  String? get mood => _mood;
  DateTime? get dateTime => _dateTime;
  List<String> get tags => List.unmodifiable(_tags);
  List<XFile> get images => List.unmodifiable(_images);
  bool get isLoading => _isLoading;
  DiaryEntry? get aiEntry => _aiEntry;
  int? get aiCount => _aiCount; 

//text controller
  final TextEditingController reflectionController = TextEditingController();
  final TextEditingController tagInputController = TextEditingController();
  final TextEditingController resultEditController = TextEditingController();
//image picker
  final ImagePicker _picker = ImagePicker();

  StreamSubscription? _waitSub; // not required, but keep for cancellation

  VoidCallback? _entriesListener;

  final List<String> recommendedTags = const [ '#DailyMoments', '#LifeNotes', '#ExamPrepDiary', ];

  bool isTagSelected(String tag) => _tags.contains(tag);

  void goTo(CaptureStep s) {
    _step = s;
    notifyListeners();
  }

  void back() {
  switch (_step) {
    case CaptureStep.reflection:
      // 已经是第一步，不做处理
      break;

    case CaptureStep.mood:
      _step = CaptureStep.reflection;
      break;

    case CaptureStep.processing:
      // 如果用户返回，取消 AI 等待
      _disposeWaitListener();
      _isLoading = false;
      _step = CaptureStep.mood;
      break;

    case CaptureStep.result:
      // 返回编辑 reflection
      _step = CaptureStep.reflection;
      break;
  }

  notifyListeners();
}

bool get canGoNext {
  if (_step == CaptureStep.reflection) { 
    return reflectionController.text.trim().isNotEmpty; 
  } 
  if (_step == CaptureStep.mood) return _mood != null; return false;
  
} 

void next() {
  if (!canGoNext) return; 
  if (_step == CaptureStep.reflection) goTo(CaptureStep.mood); 
  else if (_step == CaptureStep.mood) goTo(CaptureStep.processing); 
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

    final entryDate = _dateOnly(dateTime ?? DateTime.now());
    final emojiKey = (_mood ?? '').trim();
    if (emojiKey.isEmpty) {
      throw StateError('emoji/mood is required before createDiary');
    }

    _isLoading = true;
    notifyListeners();

    try {
      // 1) create (raw draft + enqueue images)
      final imageInputs =
          _images.map((x) => DiaryImageInput(cameraPath: x.path)).toList();

      final input = DiaryCreateInput(
        entryDate: entryDate,
        content: raw,
        emoji: emojiKey,
        tags: _tags.isEmpty ? null : List.unmodifiable(_tags),
        structuredData: {
          'mood': emojiKey,
          // 可选：你也可以放别的字段
        },
        images: imageInputs.isEmpty ? null : imageInputs,
      );

      await _repository.createDiary(input);
      await _repository.fetchEntries();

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

Future<bool> _waitForAIDraft(DateTime entryDate, {required Duration timeout}) async {
  _disposeWaitListener();

  final completer = Completer<bool>();
  final deadline = DateTime.now().add(timeout);

  Timer? pollTimer;

  void finish(bool ok) {
    pollTimer?.cancel();
    _disposeWaitListener();
    if (!completer.isCompleted) completer.complete(ok);
  }

  void check() {
    final list = _repository.entriesNotifier.value;
    final e = _findEntryForDate(entryDate, list);
    if (e == null) return;

    if (_isAIDraftReady(e)) {
      _aiEntry = e;
      _aiCount = e.aiCount;
      resultEditController.text = (e.generatedBody ?? '').trim();
      goTo(CaptureStep.result);
      finish(true);
    }
  }

  // 先检查一次
  check();

  // ✅ 监听 notifier（realtime/fetch 都会触发）
  _entriesListener = () {
    if (DateTime.now().isAfter(deadline)) return finish(false);
    check();
  };
  _repository.entriesNotifier.addListener(_entriesListener!);

  // ✅ 轮询兜底：每 1.5s 拉一次最新 entries（会更新 notifier）
  pollTimer = Timer.periodic(const Duration(milliseconds: 1500), (_) async {
    if (DateTime.now().isAfter(deadline)) return finish(false);
    try {
      await _repository.fetchEntries();
    } catch (_) {}
  });

  // timeout 保险
  Future.delayed(timeout).then((_) {
    if (!completer.isCompleted) finish(false);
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

  Future<void> regenerate (VoidCallback onSaved) async {
    final e = _aiEntry;
    if (e == null) return;


    _isLoading = true;
    notifyListeners();

    try {
      // 用 updateDiary 的 finalize action（你的 repo 已实现）
      await _repository.updateDiary(
        entryDate: e.entryDate,
        patch: DiaryUpdatePatch(
          // title 你可以传 e.title 或者让用户也编辑 title
          regenerateAI: true,
          //finalBody: edited,
        ),
      );

      onSaved();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
  Future<void> pickMoreImages() async { 
    final picked = await _picker.pickMultiImage(); 
    if (picked.isEmpty) return; 
    final remain = 9 - _images.length; 
    if (remain <= 0) return; _images.addAll(picked.take(remain));
    notifyListeners(); 
  } 
  
  Future<void> pickImages() async { 
    await pickMoreImages(); 
    } 
    
  void removeImageAt(int index) { 
    if (index < 0 || index >= _images.length) return; 
    _images.removeAt(index); notifyListeners(); 
    } 
    
    void toggleTag(String tag) { 
      if (tags.contains(tag)) { 
        _tags.remove(tag); 
      } 
      else { 
        _tags.add(tag);
      } notifyListeners();
    } 
    
    void removeTag(String tag) { 
      _tags.remove(tag); 
      notifyListeners(); 
      } 
    void addCustomTagFromInput() { 
      final raw = tagInputController.text.trim(); 
      if (raw.isEmpty) return; 
      final normalized = raw.startsWith('#') ? raw : '#$raw'; 
      if (!_tags.contains(normalized)) { 
        _tags.add(normalized); 
      } 
      tagInputController.clear(); notifyListeners(); 
    }

  @override
  void dispose() {
    _disposeWaitListener();
    reflectionController.dispose();
    resultEditController.dispose();
    super.dispose();
  }
}