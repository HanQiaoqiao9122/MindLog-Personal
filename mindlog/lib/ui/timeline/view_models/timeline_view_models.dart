import 'package:flutter/material.dart';
import '../../../data/providers/diary_provider.dart';
import '../../../data/model/diary_entry.dart';

class TimelineViewModel extends ChangeNotifier {
  final DiaryProvider _diaryProvider;

  TimelineViewModel(this._diaryProvider) {
    _diaryProvider.addListener(_onDiaryProviderChanged);
  }

  void _onDiaryProviderChanged() {
    notifyListeners();
  }

  List<DiaryEntry> get entries => _diaryProvider.entries;

  @override
  void dispose() {
    _diaryProvider.removeListener(_onDiaryProviderChanged);
    super.dispose();
  }
}
