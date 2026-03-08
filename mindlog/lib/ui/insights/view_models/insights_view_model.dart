import 'package:flutter/material.dart';
import '../../../data/repositories/diary_repository.dart';

class InsightsViewModel extends ChangeNotifier {
  final IDiaryRepository _repository;

  InsightsViewModel({required IDiaryRepository repository})
    : _repository = repository {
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
