import 'package:flutter/material.dart';
import '../../../data/repositories/diary_repository.dart';
import '../../../data/model/diary_entry.dart';

class TimelineViewModel extends ChangeNotifier {
  final IDiaryRepository _repository;

  TimelineViewModel({IDiaryRepository? repository})
    : _repository = repository ?? DiaryRepository() {
    _repository.entriesNotifier.addListener(_onRepositoryChanged);
  }

  void _onRepositoryChanged() {
    notifyListeners();
  }

  List<DiaryEntry> get entries => _repository.entriesNotifier.value;

  Future<void> fetchEntries() async {
    await _repository.fetchEntries();
  }

  @override
  void dispose() {
    _repository.entriesNotifier.removeListener(_onRepositoryChanged);
    super.dispose();
  }
}
