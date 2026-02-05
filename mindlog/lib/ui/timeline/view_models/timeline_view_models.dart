import 'package:flutter/material.dart';
import '../../../data/repositories/diary_repository.dart';
import '../../../data/model/diary_entry.dart';

class TimelineViewModel extends ChangeNotifier {
  final IDiaryRepository _repository;

  TimelineViewModel({IDiaryRepository? repository})
      : _repository = repository ?? DiaryRepository() {
    _repository.entriesNotifier.addListener(_onRepositoryChanged);
  }

  String _searchQuery = '';

  void _onRepositoryChanged() {
    notifyListeners();
  }


  List<DiaryEntry> get entries {
    final allEntries = _repository.entriesNotifier.value;

    if (_searchQuery.isEmpty) {
      return allEntries;
    }

    final query = _searchQuery.toLowerCase();

    return allEntries.where((entry) {
      return entry.title?.toLowerCase().contains(query) == true ||
          entry.content.toLowerCase().contains(query);
    }).toList();
  }


  void updateSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }


  void clearSearch() {
    _searchQuery = '';
    notifyListeners();
  }

  Future<void> fetchEntries() async {
    await _repository.fetchEntries();
  }

  @override
  void dispose() {
    _repository.entriesNotifier.removeListener(_onRepositoryChanged);
    super.dispose();
  }
}
