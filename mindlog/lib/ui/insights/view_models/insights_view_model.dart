import 'package:flutter/material.dart';
import '../../../data/repositories/diary_repository.dart';

class InsightsViewModel extends ChangeNotifier {
  final IDiaryRepository _repository;

  InsightsViewModel({IDiaryRepository? repository})
    : _repository = repository ?? DiaryRepository() {
    _repository.entriesNotifier.addListener(_onRepositoryChanged);
  }

  void _onRepositoryChanged() {
    notifyListeners();
  }

  int get totalEntries => _repository.entriesNotifier.value.length;

  @override
  void dispose() {
    _repository.entriesNotifier.removeListener(_onRepositoryChanged);
    super.dispose();
  }
}
