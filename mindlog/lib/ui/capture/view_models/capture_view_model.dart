import 'package:flutter/material.dart';
import '../../../data/repositories/diary_repository.dart';

class CaptureViewModel extends ChangeNotifier {
  final IDiaryRepository _repository;
  final textController = TextEditingController();

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  CaptureViewModel({IDiaryRepository? repository})
    : _repository = repository ?? DiaryRepository();

  Future<void> save(VoidCallback onSaved) async {
    if (textController.text.isEmpty) return;

    _isLoading = true;
    notifyListeners();

    try {
      await _repository.saveEntry(content: textController.text);
      onSaved();
    } catch (e) {
      debugPrint('Error saving entry: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    textController.dispose();
    super.dispose();
  }
}
