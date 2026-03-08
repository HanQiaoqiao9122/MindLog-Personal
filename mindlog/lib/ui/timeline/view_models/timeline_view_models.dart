import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../data/model/diary_entry.dart';
import '../../../data/model/diary_image.dart';
import '../../../data/repositories/diary_repository.dart';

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

  List<DiaryEntry> get entries {
    final q = _searchQuery.trim().toLowerCase();

    final filtered = _allEntries.where((entry) {
      final matchesQuery = q.isEmpty ||
          (entry.title?.toLowerCase().contains(q) == true) ||
          entry.content.toLowerCase().contains(q);

      final matchesRange =
          _selectedRange == null || _isInRange(entry.createdAt, _selectedRange!);

      return matchesQuery && matchesRange;
    }).toList();

    filtered.sort((a, b) => b.entryDate.compareTo(a.entryDate));
    return filtered;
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
    _selectedRange = range;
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
    final start = DateTime(range.start.year, range.start.month, range.start.day);
    final endExclusive = DateTime(range.end.year, range.end.month, range.end.day)
        .add(const Duration(days: 1));

    return !t.isBefore(start) && t.isBefore(endExclusive);
  }

  // ---------------------------
  // Images API for UI
  // ---------------------------
  List<String> imageUrlsForDiary(String diaryId) =>
      _imageUrlsByDiaryId[diaryId] ?? const [];

  bool isLoadingImagesForDiary(String diaryId) => _loadingDiaryIds.contains(diaryId);

  /// Like DetailViewModel.fetchImagesIfNeeded()
  /// - local_ entries skip
  /// - cache results per diaryId
  /// - signed URLs for private bucket
  Future<void> fetchImagesIfNeeded(DiaryEntry entry) async {
    // local_xxx: not synced, no remote images
    if (entry.id.startsWith('local_')) return;

    final diaryId = entry.id;

    // already have cache
    if (_imageUrlsByDiaryId.containsKey(diaryId)) return;

    // prevent duplicate concurrent fetch
    if (_loadingDiaryIds.contains(diaryId)) return;

    _loadingDiaryIds.add(diaryId);
    notifyListeners();

    try {
      final imgs = await _repository.fetchDiaryImages(diaryId: diaryId);

      final storage = Supabase.instance.client.storage.from(_bucket);

      // Only show up to 3 thumbs in timeline
      final selected = imgs.take(3).toList();

      // Signed URLs (1 hour)
      final urls = await Future.wait(
        selected.map((DiaryImage img) => storage.createSignedUrl(img.remotePath, 60 * 60)),
      );

      _imageUrlsByDiaryId[diaryId] = urls;
    } catch (_) {
      // if error, still set empty to avoid refetch loop
      _imageUrlsByDiaryId[diaryId] = const [];
    } finally {
      _loadingDiaryIds.remove(diaryId);
      notifyListeners();
    }
  }

  /// Optional: refresh one entry's images (e.g., after syncing new images)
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