import 'package:flutter/material.dart';
import '../../../data/repositories/diary_repository.dart';

enum CaptureStep { reflection, mood, processing, result }

class CaptureViewModel extends ChangeNotifier {
  final IDiaryRepository _repository;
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

  Future<void> saveAndFinish(VoidCallback onSaved) async {
    final raw = reflectionController.text.trim();
    if (raw.isEmpty) return;

    _isLoading = true;
    notifyListeners();

    try {
      final contentToSave = [
        raw,
        if (_mood != null) '\n\nMood: $_mood',
        if (_aiSummary.isNotEmpty) '\n\nAI Summary:\n$_aiSummary',
      ].join();

      await _repository.saveEntry(content: contentToSave);
      onSaved();
    } catch (e) {
      debugPrint('Error saving entry: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  String _polish(String raw, String? mood) {
    if (raw.isEmpty) return '';
    final moodLine = mood == null ? '' : 'It felt like a "$mood" kind of day. ';
    final first = raw.split('\n').first.trim();
    return '$moodLine$first. It\'s worth remembering.';
  }

  @override
  void dispose() {
    reflectionController.dispose();
    super.dispose();
  }
}