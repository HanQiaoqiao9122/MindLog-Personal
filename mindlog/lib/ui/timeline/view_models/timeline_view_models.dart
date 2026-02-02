import 'package:flutter/material.dart';

class TimelineViewModel extends ChangeNotifier {
  final List<String> _entries = [
    'Had a productive day.',
    'Feeling a bit stuck today.',
  ];

  List<String> get entries => _entries;
}
