import 'package:flutter/material.dart';
import '../../../data/repositories/diary_repository.dart';
import '../../../data/model/diary_entry.dart';

class TimelineViewModel extends ChangeNotifier {
  final IDiaryRepository _repository;
    String _searchQuery = '';
  DateTime? _selectedDate;

  TimelineViewModel({IDiaryRepository? repository})
      : _repository = repository ?? DiaryRepository() {
    _repository.entriesNotifier.addListener(_onRepositoryChanged);
  }


  void _onRepositoryChanged() {
    notifyListeners();
  }


List<DiaryEntry> get entries {
  final allEntries = _repository.entriesNotifier.value;

  return allEntries.where((entry) {
    final matchesQuery = _searchQuery.isEmpty ||
        entry.title?.toLowerCase().contains(_searchQuery.toLowerCase()) == true ||
        entry.content.toLowerCase().contains(_searchQuery.toLowerCase());

    final matchesDate = _selectedDate == null ||
        _isSameDay(entry.createdAt, _selectedDate!);

    return matchesQuery && matchesDate;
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

  void setSelectedDate(DateTime date) {
  _selectedDate = date;
  notifyListeners();
}

void clearSelectedDate() {
  _selectedDate = null;
  notifyListeners();
}


bool _isSameDay(DateTime a, DateTime b) {
  return a.year == b.year &&
      a.month == b.month &&
      a.day == b.day;
}


  @override
  void dispose() {
    _repository.entriesNotifier.removeListener(_onRepositoryChanged);
    super.dispose();
  }
}
