import 'package:flutter/material.dart';
import '../model/diary_entry.dart';
import '../repositories/diary_repository.dart';

class DiaryProvider extends ChangeNotifier {
  final IDiaryRepository _repository;
  List<DiaryEntry> _entries = [];
  bool _isLoading = false;

  DiaryProvider({IDiaryRepository? repository})
    : _repository = repository ?? DiaryRepository();

  List<DiaryEntry> get entries => List.unmodifiable(_entries);
  bool get isLoading => _isLoading;

  Future<void> fetchEntries() async {
    _isLoading = true;
    notifyListeners();

    _entries = await _repository.fetchEntries();

    _isLoading = false;
    notifyListeners();
  }

  Future<void> saveEntry(String content) async {
    _isLoading = true;
    notifyListeners();

    try {
      // 1. Save to Repository (Supabase handles LLM processing)
      final entry = await _repository.saveEntry(content);

      // 2. Update local state and notify
      _entries.insert(0, entry);
    } catch (e) {
      // Handle error
      debugPrint('Error saving entry: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
