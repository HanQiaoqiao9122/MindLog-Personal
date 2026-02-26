import 'package:flutter/material.dart';
import '../../../data/repositories/diary_repository.dart';
import 'package:image_picker/image_picker.dart';

enum CaptureStep { reflection, mood, processing, result }

class CaptureViewModel extends ChangeNotifier {
  final IDiaryRepository _repository;
  final ImagePicker _picker = ImagePicker();
  final List<XFile> _selectedImages = [];
  List<XFile> get selectedImages => List.unmodifiable(_selectedImages);

  final TextEditingController tagInputController = TextEditingController();
  final List<String> _selectedTags = [];
  List<String> get selectedTags => List.unmodifiable(_selectedTags);

  final List<String> recommendedTags = const [
    '#DailyMoments',
    '#LifeNotes',
    '#ExamPrepDiary',
  ];
  bool isTagSelected(String tag) => _selectedTags.contains(tag);

  CaptureViewModel({IDiaryRepository? repository})
      : _repository = repository ?? DiaryRepository();

  CaptureStep _step = CaptureStep.reflection;
  CaptureStep get step => _step;

  final TextEditingController reflectionController = TextEditingController();

  String? _mood;
  String? get mood => _mood;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String _aiSummary = '';
  String get aiSummary => _aiSummary;

  int _regenLeft = 3;
  int get regenLeft => _regenLeft;

  void goTo(CaptureStep s) {
    _step = s;
    notifyListeners();
  }

  void setMood(String value) {
    _mood = value;
    notifyListeners();
  }

  bool get canGoNext {
    if (_step == CaptureStep.reflection) {
      return reflectionController.text.trim().isNotEmpty;
    }
    if (_step == CaptureStep.mood) return _mood != null;
    return false;
  }

  void next() {
    if (!canGoNext) return;
    if (_step == CaptureStep.reflection) goTo(CaptureStep.mood);
    else if (_step == CaptureStep.mood) goTo(CaptureStep.processing);
  }

  void back() {
    if (_step == CaptureStep.mood) goTo(CaptureStep.reflection);
    else if (_step == CaptureStep.result) goTo(CaptureStep.mood);
  }

  Future<void> runAI() async {
    if (_isLoading) return;
    _isLoading = true;
    notifyListeners();

    try {
      await Future.delayed(const Duration(seconds: 2));
      final raw = reflectionController.text.trim();
      _aiSummary = _polish(raw, _mood);
      goTo(CaptureStep.result);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> regenerate() async {
    if (_regenLeft <= 0 || _isLoading) return;
    _regenLeft -= 1;
    notifyListeners();
    await runAI();
  }

  /// ✅ 按你的要求：用 updateReviewEntry() 保存（不消耗 AI 次数）
  /// ⚠️ updateReviewEntry 需要网络；无网时会抛错，所以这里做了兜底：改存 saveOfflineDraft
  Future<void> saveAndFinish(VoidCallback onSaved) async {
    final raw = reflectionController.text.trim();
    if (raw.isEmpty) return;

    _isLoading = true;
    notifyListeners();

    final entryDate = DateTime.now();
    final title = _buildTitle(raw, entryDate);

    final generatedBody = [
      raw,
      if (_mood != null) '\n\nMood: $_mood',
      if (_aiSummary.isNotEmpty) '\n\nAI Summary:\n$_aiSummary',
    ].join();

    try {
      // 1) 先按你说的：用 updateReviewEntry 保存
      await _repository.updateReviewEntry(
        entryDate: entryDate,
        title: title,
        generatedBody: generatedBody,
        structuredPatch: {
          if (_mood != null) 'mood': _mood,
          if (_aiSummary.isNotEmpty) 'aiSummary': _aiSummary,
        },
      );

      // 2) tags 永远由用户控制：单独 updateTags（符合你们交接规则）
      //    如果你现在还没想在这里更新 tags，可以注释掉这一段
      await _repository.updateTags(entryDate: entryDate, tags: _selectedTags);

      onSaved();
    } catch (e) {
      debugPrint('updateReviewEntry failed, fallback to offline draft: $e');

      // 兜底：没网或其它错误，至少把内容存本地，避免丢失
      try {
        await _repository.saveOfflineDraft(
          entryDate: entryDate,
          content: generatedBody,
          emoji: '', // 你现在 emoji 字段没做映射，先留空
          tags: _selectedTags,
          structuredData: {
            if (_mood != null) 'mood': _mood,
            if (_aiSummary.isNotEmpty) 'aiSummary': _aiSummary,
          },
        );
        onSaved();
      } catch (e2) {
        debugPrint('Fallback saveOfflineDraft failed: $e2');
      }
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  String _buildTitle(String raw, DateTime date) {
    final firstLine = raw.split('\n').first.trim();
    if (firstLine.isNotEmpty) return firstLine;

    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  String _polish(String raw, String? mood) {
    if (raw.isEmpty) return '';
    final moodLine = mood == null ? '' : 'It felt like a "$mood" kind of day. ';
    final first = raw.split('\n').first.trim();
    return '$moodLine$first. It\'s worth remembering.';
  }

  // ✅ 追加选图：不覆盖，最多 9 张
  Future<void> pickMoreImages() async {
    final picked = await _picker.pickMultiImage();
    if (picked.isEmpty) return;

    final remain = 9 - _selectedImages.length;
    if (remain <= 0) return;

    _selectedImages.addAll(picked.take(remain));
    notifyListeners();
  }

  Future<void> pickImages() async {
    await pickMoreImages();
  }

  void removeImageAt(int index) {
    if (index < 0 || index >= _selectedImages.length) return;
    _selectedImages.removeAt(index);
    notifyListeners();
  }

  void toggleTag(String tag) {
    if (_selectedTags.contains(tag)) {
      _selectedTags.remove(tag);
    } else {
      _selectedTags.add(tag);
    }
    notifyListeners();
  }

  void removeTag(String tag) {
    _selectedTags.remove(tag);
    notifyListeners();
  }

  void addCustomTagFromInput() {
    final raw = tagInputController.text.trim();
    if (raw.isEmpty) return;

    final normalized = raw.startsWith('#') ? raw : '#$raw';
    if (!_selectedTags.contains(normalized)) {
      _selectedTags.add(normalized);
    }
    tagInputController.clear();
    notifyListeners();
  }

  @override
  void dispose() {
    reflectionController.dispose();
    tagInputController.dispose();
    super.dispose();
  }
}