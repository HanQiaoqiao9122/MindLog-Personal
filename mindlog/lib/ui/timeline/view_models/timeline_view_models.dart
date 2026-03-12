import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../data/model/diary_entry.dart';
import '../../../data/model/diary_image.dart';
import '../../../data/repositories/diary_repository.dart';
import '../../core/models/mood.dart';

class TimelineViewModel extends ChangeNotifier {
  final IDiaryRepository _repository;

  String _searchQuery = '';
  DateTimeRange? _selectedRange;

  List<DiaryEntry> _allEntries = [];

  // ---------------------------
  // Images cache (like Detail)
  // ---------------------------
  final Map<String, List<String>> _imageUrlsByDiaryId = {};
  final Set<String> _loadingDiaryIds = {};

  // bucket name (keep consistent with your upload)
  static const String _bucket = 'diary-images';

  TimelineViewModel({required IDiaryRepository repository})
      : _repository = repository {
    _repository.entriesNotifier.addListener(_onRepositoryChanged);
    _allEntries = _repository.entriesNotifier.value;
  }

  void _onRepositoryChanged() {
    _allEntries = _repository.entriesNotifier.value;
    notifyListeners();
  }

  DateTimeRange? get selectedRange => _selectedRange;

  bool get hasSelectedRange => _selectedRange != null;

  List<DiaryEntry> get entries {
    final q = _searchQuery.trim().toLowerCase();

    final filtered = _allEntries.where((entry) {
      final matchesQuery = q.isEmpty ||
          (entry.title?.toLowerCase().contains(q) == true) ||
          entry.content.toLowerCase().contains(q);

      final matchesRange =
          _selectedRange == null || _isInRange(entry.entryDate, _selectedRange!);

      return matchesQuery && matchesRange;
    }).toList();

    filtered.sort((a, b) => b.entryDate.compareTo(a.entryDate));
    return filtered;
  }

  // ---------------------------
  // Date helpers for picker UI
  // ---------------------------
  static DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  String dateKeyOf(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  bool hasEntryOnDate(DateTime date) {
    final key = dateKeyOf(dateOnly(date));
    for (final e in _allEntries) {
      if (dateKeyOf(dateOnly(e.entryDate)) == key) {
        return true;
      }
    }
    return false;
  }

  Map<String, String> get emojiByDate {
    final map = <String, String>{};

    for (final e in _allEntries) {
      final stored = e.emoji.trim();
      if (stored.isEmpty) continue;

      final emoji = MoodX.fromStoredValue(stored).emoji;
      final key = dateKeyOf(dateOnly(e.entryDate));
      map[key] = emoji;
    }

    return map;
  }

  DateTime? get earliestEntryDate {
    if (_allEntries.isEmpty) return null;

    DateTime earliest = dateOnly(_allEntries.first.entryDate);
    for (final e in _allEntries) {
      final d = dateOnly(e.entryDate);
      if (d.isBefore(earliest)) {
        earliest = d;
      }
    }
    return earliest;
  }

  // ---------------------------
  // Search / filter
  // ---------------------------
  void updateSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void clearSearch() {
    _searchQuery = '';
    notifyListeners();
  }

  void setSelectedRange(DateTimeRange range) {
    final start = dateOnly(range.start);
    final end = dateOnly(range.end);

    _selectedRange = start.isAfter(end)
        ? DateTimeRange(start: end, end: start)
        : DateTimeRange(start: start, end: end);

    notifyListeners();
  }

  void clearSelectedRange() {
    _selectedRange = null;
    notifyListeners();
  }

  // ---------------------------
  // Fetch entries
  // ---------------------------
  Future<void> fetchEntries() async {
    final list = await _repository.fetchEntries();
    _allEntries = list;
    notifyListeners();
  }

  bool _isInRange(DateTime t, DateTimeRange range) {
    final target = dateOnly(t);
    final start = dateOnly(range.start);
    final end = dateOnly(range.end);

    return !target.isBefore(start) && !target.isAfter(end);
  }

  // ---------------------------
  // Images API for UI
  // ---------------------------
  List<String> imageUrlsForDiary(String diaryId) =>
      _imageUrlsByDiaryId[diaryId] ?? const [];

  bool isLoadingImagesForDiary(String diaryId) =>
      _loadingDiaryIds.contains(diaryId);

  /// Like DetailViewModel.fetchImagesIfNeeded()
  /// - local_ entries skip
  /// - cache results per diaryId
  /// - signed URLs for private bucket
  Future<void> fetchImagesIfNeeded(DiaryEntry entry) async {
    if (entry.id.startsWith('local_')) return;

    final diaryId = entry.id;

    if (_imageUrlsByDiaryId.containsKey(diaryId)) return;
    if (_loadingDiaryIds.contains(diaryId)) return;

    _loadingDiaryIds.add(diaryId);
    notifyListeners();

    try {
      final imgs = await _repository.fetchDiaryImages(diaryId: diaryId);

      final storage = Supabase.instance.client.storage.from(_bucket);

      final selected = imgs.take(3).toList();

      final urls = await Future.wait(
        selected.map(
          (DiaryImage img) => storage.createSignedUrl(img.remotePath, 60 * 60),
        ),
      );

      _imageUrlsByDiaryId[diaryId] = urls;
    } catch (_) {
      _imageUrlsByDiaryId[diaryId] = const [];
    } finally {
      _loadingDiaryIds.remove(diaryId);
      notifyListeners();
    }
  }

  Future<void> refreshImages(DiaryEntry entry) async {
    if (entry.id.startsWith('local_')) return;
    final diaryId = entry.id;
    _imageUrlsByDiaryId.remove(diaryId);
    await fetchImagesIfNeeded(entry);
  }

  @override
  void dispose() {
    _repository.entriesNotifier.removeListener(_onRepositoryChanged);
    super.dispose();
  }
}