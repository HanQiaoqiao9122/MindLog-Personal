import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

import '../../../data/model/diary_entry.dart';
import '../../../data/repositories/diary_repository.dart';

enum CaptureStep { reflection, mood, processing, result }

class CaptureViewModel extends ChangeNotifier {
  final IDiaryRepository _repository;

  CaptureViewModel({
    required IDiaryRepository repository,
  }) : _repository = repository {
    _dateTime = _dateOnly(DateTime.now());
  }

  CaptureStep _step = CaptureStep.reflection;
  String? _mood;
  DateTime? _dateTime;
  final List<String> _tags = [];
  final List<XFile> _images = [];
  bool _isLoading = false;

  DiaryEntry? _aiEntry;
  int? _aiCount = 0;

  VoidCallback? _entriesListener;

  final TextEditingController reflectionController = TextEditingController();
  final TextEditingController tagInputController = TextEditingController();
  final TextEditingController resultEditController = TextEditingController();

  final ImagePicker _picker = ImagePicker();

  // ===== Recommended tags from API =====
  final List<String> _recommendedTags = [];
  bool _isRecommendedTagsLoading = false;
  String? _recommendedTagsError;
  bool _recommendedTagsLoadedOnce = false;

  // ===== Speech To Text =====
  final stt.SpeechToText _speech = stt.SpeechToText();
  bool _speechAvailable = false;
  bool _isListening = false;
  bool _isStoppingSpeech = false;

  String _speechBaseText = '';
  String _currentRecognizedWords = '';

  Timer? _speechTimer;
  int _remainingSeconds = _maxSpeechSeconds;
  bool _lastMinuteWarned = false;

  static const int _maxSpeechSeconds = 300; // 5 min

  CaptureStep get step => _step;
  String? get mood => _mood;
  DateTime? get dateTime => _dateTime;
  List<String> get tags => List.unmodifiable(_tags);
  List<XFile> get images => List.unmodifiable(_images);
  bool get isLoading => _isLoading;
  DiaryEntry? get aiEntry => _aiEntry;
  int? get aiCount => _aiCount;

  List<String> get recommendedTags => List.unmodifiable(_recommendedTags);
  bool get isRecommendedTagsLoading => _isRecommendedTagsLoading;
  String? get recommendedTagsError => _recommendedTagsError;
  bool get hasRecommendedTagsLoadedOnce => _recommendedTagsLoadedOnce;

  DateTime get selectedDate => _dateOnly(_dateTime ?? DateTime.now());

  bool get speechAvailable => _speechAvailable;
  bool get isListening => _isListening;
  int get remainingSeconds => _remainingSeconds;
  bool get showSpeechCountdown => _remainingSeconds <= 60;

  bool isTagSelected(String tag) => _tags.contains(_normalizeTag(tag));

  void goTo(CaptureStep s) {
    if (_step == s) return;

    if (_step == CaptureStep.reflection && s != CaptureStep.reflection) {
      _stopListeningInternal();
    }

    _step = s;
    notifyListeners();
  }

  void back() {
    switch (_step) {
      case CaptureStep.reflection:
        break;
      case CaptureStep.mood:
        _step = CaptureStep.reflection;
        break;
      case CaptureStep.processing:
        _disposeWaitListener();
        _isLoading = false;
        _step = CaptureStep.mood;
        break;
      case CaptureStep.result:
        _step = CaptureStep.reflection;
        break;
    }
    notifyListeners();
  }

  bool get canGoNext {
    if (_step == CaptureStep.reflection) {
      return reflectionController.text.trim().isNotEmpty;
    }
    if (_step == CaptureStep.mood) {
      return _mood != null;
    }
    return false;
  }

  void next() {
    if (!canGoNext) return;

    if (_step == CaptureStep.reflection) {
      _stopListeningInternal();
      goTo(CaptureStep.mood);
    } else if (_step == CaptureStep.mood) {
      goTo(CaptureStep.processing);
    }
  }

  void setMood(String value) {
    _mood = value;
    notifyListeners();
  }

  static DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  void setDate(DateTime date) {
    _dateTime = _dateOnly(date);
    notifyListeners();
  }

  String _normalizeTag(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return '';
    final withHash = trimmed.startsWith('#') ? trimmed : '#$trimmed';
    return withHash.toUpperCase();
  }

  DiaryEntry? _findEntryForDate(DateTime date, List<DiaryEntry> list) {
    final target = _dateOnly(date);
    for (final e in list) {
      if (_dateOnly(e.entryDate) == target) {
        return e;
      }
    }
    return null;
  }

  bool _isAIDraftReady(DiaryEntry e) {
    final gb = (e.generatedBody ?? '').trim();
    return gb.isNotEmpty || e.status == 'need_review';
  }

  Future<void> submitAndWaitAI({
    required VoidCallback onSaved,
    Duration timeout = const Duration(seconds: 45),
  }) async {
    final raw = reflectionController.text.trim();
    if (raw.isEmpty) return;

    final entryDate = _dateOnly(dateTime ?? DateTime.now());
    final emojiKey = (_mood ?? '').trim();

    if (emojiKey.isEmpty) {
      throw StateError('emoji/mood is required before createDiary');
    }

    _isLoading = true;
    notifyListeners();

    try {
      final imageInputs =
          _images.map((x) => DiaryImageInput(cameraPath: x.path)).toList();

      final input = DiaryCreateInput(
        entryDate: entryDate,
        content: raw,
        emoji: emojiKey,
        tags: _tags.isEmpty ? null : List.unmodifiable(_tags),
        images: imageInputs.isEmpty ? null : imageInputs,
      );

      await _repository.createDiary(input);
      await _repository.syncData();
      await _repository.fetchEntries();

      goTo(CaptureStep.processing);

      final ok = await _waitForAIDraft(entryDate, timeout: timeout);
      if (!ok) {
        debugPrint('AI draft timeout for $entryDate');
      }
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  bool hasEntryOnDate(DateTime date) {
    final target = _dateOnly(date);
    for (final e in _repository.entriesNotifier.value) {
      final d = _dateOnly(e.entryDate);
      if (d == target) return true;
    }
    return false;
  }

  DateTime? findNearestPreviousEmptyDate({DateTime? from}) {
    final base = _dateOnly(from ?? DateTime.now());

    for (int i = 1; i <= 3650; i++) {
      final candidate = DateTime(base.year, base.month, base.day - i);
      if (!hasEntryOnDate(candidate)) {
        return candidate;
      }
    }
    return null;
  }

  Future<bool> prepareInitialReflectionDate() async {
    await ensureEntriesLoaded();

    final today = _dateOnly(DateTime.now());
    debugPrint('=== prepareInitialReflectionDate ===');
    debugPrint('today = $today');

    final todayHasEntry = hasEntryOnDate(today);
    debugPrint('todayHasEntry = $todayHasEntry');

    if (!todayHasEntry) {
      _dateTime = today;
      debugPrint('final _dateTime = $_dateTime');
      notifyListeners();
      return false;
    }

    final fallback = findNearestPreviousEmptyDate(from: today);
    debugPrint('fallback = $fallback');

    _dateTime = _dateOnly(fallback ?? today);
    debugPrint('final _dateTime = $_dateTime');

    notifyListeners();
    return true;
  }

  Future<bool> _waitForAIDraft(
    DateTime entryDate, {
    required Duration timeout,
  }) async {
    _disposeWaitListener();

    final completer = Completer<bool>();
    final deadline = DateTime.now().add(timeout);

    Timer? pollTimer;

    void finish(bool ok) {
      pollTimer?.cancel();
      _disposeWaitListener();
      if (!completer.isCompleted) {
        completer.complete(ok);
      }
    }

    void check() {
      final list = _repository.entriesNotifier.value;
      final e = _findEntryForDate(entryDate, list);
      if (e == null) return;

      if (_isAIDraftReady(e)) {
        _aiEntry = e;
        _aiCount = e.aiCount;
        resultEditController.text = (e.generatedBody ?? '').trim();
        goTo(CaptureStep.result);
        finish(true);
      }
    }

    check();

    _entriesListener = () {
      if (DateTime.now().isAfter(deadline)) {
        finish(false);
        return;
      }
      check();
    };
    _repository.entriesNotifier.addListener(_entriesListener!);

    pollTimer = Timer.periodic(const Duration(milliseconds: 1500), (_) async {
      if (DateTime.now().isAfter(deadline)) {
        finish(false);
        return;
      }
      try {
        await _repository.fetchEntries();
      } catch (_) {}
    });

    Future.delayed(timeout).then((_) {
      if (!completer.isCompleted) {
        finish(false);
      }
    });

    return completer.future;
  }

  void _disposeWaitListener() {
    if (_entriesListener != null) {
      _repository.entriesNotifier.removeListener(_entriesListener!);
      _entriesListener = null;
    }
  }

  Future<void> finalizeEditedResult(VoidCallback onFinish) async {
    final e = _aiEntry;
    if (e == null) return;

    final edited = resultEditController.text.trim();
    if (edited.isEmpty) return;

    _isLoading = true;
    notifyListeners();

    try {
      await _repository.updateDiary(
        entryDate: e.entryDate,
        patch: DiaryUpdatePatch(
          finalize: true,
          title: e.title ?? '',
          finalBody: edited,
        ),
      );

      onFinish();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> regenerate({
    required VoidCallback onSaved,
    Duration timeout = const Duration(seconds: 45),
  }) async {
    final e = _aiEntry;
    if (e == null) return;

    final raw = reflectionController.text.trim();
    final emojiKey = (_mood ?? '').trim();

    if (raw.isEmpty) {
      debugPrint('regenerate: reflection is empty');
      return;
    }
    if (emojiKey.isEmpty) {
      debugPrint('regenerate: mood/emoji is empty');
      return;
    }

    _isLoading = true;
    notifyListeners();

    try {
      _disposeWaitListener();
      goTo(CaptureStep.processing);

      await _repository.updateDiary(
        entryDate: e.entryDate,
        patch: DiaryUpdatePatch(
          regenerateAI: true,
          content: raw,
          emoji: emojiKey,
          tags: _tags.isEmpty ? null : List.unmodifiable(_tags),
          clearPreviousOnRegenerate: true,
        ),
      );

      final ok = await _waitForAIDraft(
        _dateOnly(e.entryDate),
        timeout: timeout,
      );

      if (!ok) {
        debugPrint('regenerate: AI draft timeout for ${e.entryDate}');
      }

      onSaved();
    } catch (err, st) {
      debugPrint('regenerate failed: $err\n$st');
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> pickMoreImages() async {
    final picked = await _picker.pickMultiImage();
    if (picked.isEmpty) return;

    final remain = 3 - _images.length;
    if (remain <= 0) return;

    _images.addAll(picked.take(remain));
    notifyListeners();
  }

  Future<void> pickImages() async {
    await pickMoreImages();
  }

  void removeImageAt(int index) {
    if (index < 0 || index >= _images.length) return;
    _images.removeAt(index);
    notifyListeners();
  }

  void toggleTag(String tag) {
    final normalized = _normalizeTag(tag);
    if (normalized.isEmpty) return;

    if (_tags.contains(normalized)) {
      _tags.remove(normalized);
    } else {
      _tags.add(normalized);
    }
    notifyListeners();
  }

  void removeTag(String tag) {
    final normalized = _normalizeTag(tag);
    _tags.remove(normalized);
    notifyListeners();
  }

  void addCustomTagFromInput() {
    final normalized = _normalizeTag(tagInputController.text);
    if (normalized.isEmpty) return;

    if (!_tags.contains(normalized)) {
      _tags.add(normalized);
    }

    tagInputController.clear();
    notifyListeners();
  }

  Future<void> loadRecommendedTags({bool forceRefresh = false}) async {
    if (_isRecommendedTagsLoading) return;
    if (_recommendedTagsLoadedOnce && !forceRefresh) return;

    _isRecommendedTagsLoading = true;
    _recommendedTagsError = null;
    notifyListeners();

    try {
      final result = await _repository.fetchRecommendedTags();

      final normalizedList = result
          .map(_normalizeTag)
          .where((e) => e.isNotEmpty)
          .toSet()
          .toList();

      _recommendedTags
        ..clear()
        ..addAll(normalizedList);

      _recommendedTagsLoadedOnce = true;
    } catch (e, st) {
      debugPrint('loadRecommendedTags failed: $e\n$st');
      _recommendedTagsError = e.toString();
    } finally {
      _isRecommendedTagsLoading = false;
      notifyListeners();
    }
  }

  Set<String> get existingEntryDays {
    final set = <String>{};
    for (final e in _repository.entriesNotifier.value) {
      set.add(_dateKey(e.entryDate));
    }
    return set;
  }

  String _dateKey(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<void> ensureEntriesLoaded() async {
    await _repository.fetchEntries();
  }

  Future<void> toggleVoiceInput(BuildContext context) async {
    if (_isListening) {
      await stopListening(context);
    } else {
      await startListening(context);
    }
  }

  Future<void> startListening(BuildContext context) async {
    if (_isListening) return;
    if (_step != CaptureStep.reflection) return;

    final available = await _speech.initialize(
      onStatus: _onSpeechStatus,
      onError: (error) {
        debugPrint('speech error: $error');

        if (_isListening) {
          stopListening(context, showMessage: false);
        }

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Voice input failed: ${error.errorMsg}'),
          ),
        );
      },
      debugLogging: false,
    );

    _speechAvailable = available;

    if (!available) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Speech recognition is not available on this device.'),
        ),
      );
      notifyListeners();
      return;
    }

    _speechBaseText = reflectionController.text.trimRight();
    _currentRecognizedWords = '';
    _remainingSeconds = _maxSpeechSeconds;
    _lastMinuteWarned = false;
    _isListening = true;
    notifyListeners();

    _startSpeechCountdown(context);

    await _speech.listen(
      onResult: (result) {
        _currentRecognizedWords = result.recognizedWords.trim();

        final combined = _buildCombinedText(
          base: _speechBaseText,
          recognized: _currentRecognizedWords,
        );

        reflectionController.value = TextEditingValue(
          text: combined,
          selection: TextSelection.collapsed(offset: combined.length),
        );

        notifyListeners();
      },
      listenMode: stt.ListenMode.dictation,
      partialResults: true,
      cancelOnError: true,
      listenFor: const Duration(minutes: 5),
      pauseFor: const Duration(seconds: 10),
      localeId: 'en_US',
    );
  }

  Future<void> stopListening(
    BuildContext context, {
    bool showMessage = false,
  }) async {
    if (!_isListening || _isStoppingSpeech) return;

    await _stopListeningInternal();

    if (showMessage) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Voice input stopped.'),
        ),
      );
    }
  }

  Future<void> _stopListeningInternal() async {
    if (!_isListening || _isStoppingSpeech) return;

    _isStoppingSpeech = true;
    _speechTimer?.cancel();

    try {
      await _speech.stop();
    } catch (e) {
      debugPrint('speech stop error: $e');
    }

    _isListening = false;
    _isStoppingSpeech = false;
    notifyListeners();
  }

  void _onSpeechStatus(String status) {
    debugPrint('speech status: $status');

    final lower = status.toLowerCase();

    if (_isStoppingSpeech) return;

    if (lower == 'notlistening' || lower == 'done') {
      if (_isListening) {
        _speechTimer?.cancel();
        _isListening = false;
        notifyListeners();
      }
    }
  }

  void _startSpeechCountdown(BuildContext context) {
    _speechTimer?.cancel();

    _speechTimer = Timer.periodic(const Duration(seconds: 1), (timer) async {
      if (!_isListening) {
        timer.cancel();
        return;
      }

      final next = _remainingSeconds - 1;

      if (next <= 0) {
        timer.cancel();
        _remainingSeconds = 0;
        notifyListeners();

        await _stopListeningInternal();

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Maximum voice input time reached (5 minutes).'),
          ),
        );
        return;
      }

      if (!_lastMinuteWarned && next <= 60) {
        _lastMinuteWarned = true;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('1 minute remaining for voice input.'),
          ),
        );
      }

      _remainingSeconds = next;
      notifyListeners();
    });
  }

  String buildSpeechCountdownText() {
    final m = (_remainingSeconds ~/ 60).toString().padLeft(2, '0');
    final s = (_remainingSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  String _buildCombinedText({
    required String base,
    required String recognized,
  }) {
    final cleanBase = base.trimRight();
    final cleanRecognized = recognized.trim();

    if (cleanBase.isEmpty) return cleanRecognized;
    if (cleanRecognized.isEmpty) return cleanBase;
    return '$cleanBase $cleanRecognized';
  }

  @override
  void dispose() {
    _disposeWaitListener();
    _speechTimer?.cancel();
    _speech.stop();
    reflectionController.dispose();
    tagInputController.dispose();
    resultEditController.dispose();
    super.dispose();
  }
}