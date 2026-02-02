import 'package:flutter/material.dart';
import '../../../data/providers/diary_provider.dart';

class InsightsViewModel extends ChangeNotifier {
  final DiaryProvider _diaryProvider;

  InsightsViewModel(this._diaryProvider) {
    _diaryProvider.addListener(_onDiaryProviderChanged);
  }

  void _onDiaryProviderChanged() {
    notifyListeners();
  }

  int get totalEntries => _diaryProvider.entries.length;

  @override
  void dispose() {
    _diaryProvider.removeListener(_onDiaryProviderChanged);
    super.dispose();
  }
}
