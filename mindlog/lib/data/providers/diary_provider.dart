import 'package:flutter/material.dart';

// this is just a placeholder for now
// need to be modified to use supabase
class DiaryEntry {
  final String id;
  final String content;
  final DateTime createdAt;

  DiaryEntry({
    required this.id,
    required this.content,
    required this.createdAt,
  });
}

class DiaryProvider extends ChangeNotifier {
  final List<DiaryEntry> _entries = [];

  List<DiaryEntry> get entries => List.unmodifiable(_entries);

  void addEntry(String content) {
    final entry = DiaryEntry(
      id: DateTime.now().toIso8601String(),
      content: content,
      createdAt: DateTime.now(),
    );
    _entries.insert(0, entry);
    notifyListeners();
  }
}
