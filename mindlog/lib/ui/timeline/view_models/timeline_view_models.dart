import 'package:flutter/material.dart';
import '../../../data/repositories/diary_repository.dart';
import '../../../data/model/diary_entry.dart';

class TimelineViewModel extends ChangeNotifier {
  final IDiaryRepository _repository;

  String _searchQuery = '';
  DateTimeRange? _selectedRange;


  List<DiaryEntry> _allEntries = [];

  TimelineViewModel({IDiaryRepository? repository})
      : _repository = repository ?? DiaryRepository() {

    _repository.entriesNotifier.addListener(_onRepositoryChanged);


    _allEntries = _repository.entriesNotifier.value;
  }

  void _onRepositoryChanged() {

    _allEntries = _repository.entriesNotifier.value;
    notifyListeners();
  }

  // ===== getter =====
  DateTimeRange? get selectedRange => _selectedRange;


  List<DiaryEntry> get entries {
    final q = _searchQuery.trim().toLowerCase();

    return _allEntries.where((entry) {
      final matchesQuery = q.isEmpty ||
          (entry.title?.toLowerCase().contains(q) == true) ||
          entry.content.toLowerCase().contains(q);

      final matchesRange =
          _selectedRange == null || _isInRange(entry.createdAt, _selectedRange!);

      return matchesQuery && matchesRange;
    }).toList();
  }


  // ===== Search =====
  void updateSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void clearSearch() {
    _searchQuery = '';
    notifyListeners();
  }

  // ===== Calendar =====
  void setSelectedRange(DateTimeRange range) {
    _selectedRange = range;
    notifyListeners();
  }

  void clearSelectedRange() {
    _selectedRange = null;
    notifyListeners();
  }

  // ===== Data =====
  Future<void> fetchEntries() async {
    final list = await _repository.fetchEntries();
    _allEntries = list;
    notifyListeners();
  }

  // ===== Helpers =====
  bool _isInRange(DateTime t, DateTimeRange range) {
    final start = DateTime(range.start.year, range.start.month, range.start.day);
    final endExclusive = DateTime(range.end.year, range.end.month, range.end.day)
        .add(const Duration(days: 1));

    return !t.isBefore(start) && t.isBefore(endExclusive);
  }

  @override
  void dispose() {
    _repository.entriesNotifier.removeListener(_onRepositoryChanged);
    super.dispose();
  }
}