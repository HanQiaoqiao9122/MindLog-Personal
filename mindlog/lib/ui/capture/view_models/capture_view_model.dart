import 'package:flutter/material.dart';
import '../../../data/providers/diary_provider.dart';

class CaptureViewModel extends ChangeNotifier {
  final DiaryProvider _diaryProvider;
  final textController = TextEditingController();

  CaptureViewModel(this._diaryProvider) {
    _diaryProvider.addListener(_onDiaryProviderChanged);
  }

  void _onDiaryProviderChanged() {
    notifyListeners();
  }

  bool get isLoading => _diaryProvider.isLoading;

  Future<void> save(VoidCallback onSaved) async {
    if (textController.text.isEmpty) return;

    await _diaryProvider.saveEntry(textController.text);
    onSaved();
  }

  @override
  void dispose() {
    _diaryProvider.removeListener(_onDiaryProviderChanged);
    textController.dispose();
    super.dispose();
  }
}
