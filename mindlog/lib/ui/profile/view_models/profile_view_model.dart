import 'package:flutter/material.dart';
<<<<<<< HEAD

import '../../../data/model/user_preferences.dart'
    show UserPreferences, AiTone, WritingStyle, FocusArea, HandleUnclear, InsightDepth;
import '../../../data/repositories/auth_repository.dart';
import '../../../data/repositories/user_profile_repository.dart';
import '../../../data/repositories/user_preferences_repository.dart';
=======
import '../../../data/repositories/auth_repository.dart';
import '../../../data/repositories/user_profile_repository.dart';
import '../../../data/repositories/user_preferences_repository.dart';

enum WritingTone { neutral, empathetic, analytical, enthusiastic }
enum WritingStyle { betterSelf, firstPerson, observer }
enum FocusArea { events, emotions, growth, gratitude, tasks }
enum HandleUnclearDetails { askMe, makeInference, leaveBlank }
enum InsightsSetting { summaryOnly, identifyPatterns, growthGuidance }
>>>>>>> c9232d41c2b393932cbfc089d74b3b88e0ca6841

class ProfileViewModel extends ChangeNotifier {
  ProfileViewModel({
    required IAuthRepository authRepository,
    required IUserProfileRepository userProfileRepository,
    required IUserPreferencesRepository userPreferencesRepository,
  })  : _authRepository = authRepository,
        _userProfileRepository = userProfileRepository,
        _userPreferencesRepository = userPreferencesRepository,
        _nicknameController = TextEditingController() {
    _init();
  }

  final IAuthRepository _authRepository;
  final IUserProfileRepository _userProfileRepository;
  final IUserPreferencesRepository _userPreferencesRepository;

  // ===== Personal fields =====
  final TextEditingController _nicknameController;
  String _email = '';
  String? _avatarUrl;
  bool _isLoadingProfile = false;
  bool _isLoadingPreferences = false;

  // ===== Preferences (UI state) =====
<<<<<<< HEAD
  AiTone _aiTone = AiTone.neutral;
  WritingStyle _writingStyle = WritingStyle.likeMyself;
=======
  WritingTone _writingTone = WritingTone.neutral;
  WritingStyle _writingStyle = WritingStyle.betterSelf;
>>>>>>> c9232d41c2b393932cbfc089d74b3b88e0ca6841
  final Set<FocusArea> _focusAreas = {FocusArea.events, FocusArea.emotions};
  HandleUnclear _handleUnclear = HandleUnclear.lightlyFillGaps;
  InsightDepth _insightDepth = InsightDepth.plusPatterns;

  // ===== Getters =====
  TextEditingController get nicknameController => _nicknameController;
  String get email => _email;
  String? get avatarUrl => _avatarUrl;
<<<<<<< HEAD
=======

  bool get isLoadingProfile => _isLoadingProfile;
  bool get isLoadingPreferences => _isLoadingPreferences;
>>>>>>> c9232d41c2b393932cbfc089d74b3b88e0ca6841

  bool get isLoadingProfile => _isLoadingProfile;
  bool get isLoadingPreferences => _isLoadingPreferences;

  AiTone get aiTone => _aiTone;
  WritingStyle get writingStyle => _writingStyle;
  Set<FocusArea> get focusAreas => _focusAreas;
  HandleUnclear get handleUnclear => _handleUnclear;
  InsightDepth get insightDepth => _insightDepth;

  // ===== Init =====
  void _init() {
    _initFromAuth();

    _userProfileRepository.profileNotifier.addListener(_onProfileChanged);
    _userPreferencesRepository.preferencesNotifier.addListener(_onPreferencesChanged);

    _refreshProfile();
    _refreshPreferences();
  }


  // ===== Init =====
  void _init() {
    _initFromAuth();

    _userProfileRepository.profileNotifier.addListener(_onProfileChanged);
    _userPreferencesRepository.preferencesNotifier.addListener(_onPreferencesChanged);

    _refreshProfile();
    _refreshPreferences();
  }

  void _initFromAuth() {
    final user = _authRepository.currentUser;
    _email = user?.email ?? '';
    notifyListeners();
  }

  // ===== Profile =====
  Future<void> _refreshProfile() async {
    _isLoadingProfile = true;
    notifyListeners();

    try {
      await _userProfileRepository.load();
      await _applyProfileToUI();
    } finally {
      _isLoadingProfile = false;
      notifyListeners();
    }
  }

  void _onProfileChanged() {
    _applyProfileToUI();
  }

  Future<void> _applyProfileToUI() async {
    final profile = _userProfileRepository.profileNotifier.value;

    final nick = profile?.nickname?.trim() ?? '';
    if (_nicknameController.text != nick) {
      _nicknameController.text = nick;
    }

    final path = profile?.avatarPath;
    if (path == null || path.isEmpty) {
      if (_avatarUrl != null) {
        _avatarUrl = null;
        notifyListeners();
      }
      return;
    }

    try {
      final url = await _userProfileRepository.getAvatarSignedUrl();
      final normalized = (url != null && url.isNotEmpty) ? url : null;
      if (_avatarUrl != normalized) {
        _avatarUrl = normalized;
        notifyListeners();
      }
    } catch (_) {
      if (_avatarUrl != null) {
        _avatarUrl = null;
        notifyListeners();
      }
    }
  }

  // ===== Preferences =====
  Future<void> _refreshPreferences() async {
    _isLoadingPreferences = true;
    notifyListeners();

    try {
      await _userPreferencesRepository.load();
      _applyPreferencesToUI();
    } finally {
      _isLoadingPreferences = false;
      notifyListeners();
    }
  }

  void _onPreferencesChanged() {
    _applyPreferencesToUI();
  }

  void _applyPreferencesToUI() {
    final p = _userPreferencesRepository.preferencesNotifier.value;
    if (p == null) return;

<<<<<<< HEAD
    if (p.aiTone != null) _aiTone = p.aiTone!;
    if (p.writingStyle != null) _writingStyle = p.writingStyle!;
    if (p.handleUnclear != null) _handleUnclear = p.handleUnclear!;
    if (p.insightDepth != null) _insightDepth = p.insightDepth!;

    final list = p.emphasis ?? const <FocusArea>[];
    _focusAreas
      ..clear()
      ..addAll(list);
=======
    // 1) tone
    final tone = _toneFromDb(p.aiTone);
    if (tone != null) _writingTone = tone;

    // 2) writing style
    final style = _styleFromDb(p.writingStyle);
    if (style != null) _writingStyle = style;

    // 3) handle unclear
    final unclear = _unclearFromDb(p.handleUnclear);
    if (unclear != null) _handleUnclearDetails = unclear;

    // 4) emphasis -> focusAreas
    final emphasis = p.emphasis ?? const <String>[];
    _focusAreas
      ..clear()
      ..addAll(emphasis.map(_focusFromDb).whereType<FocusArea>());

    // 5) insight depth
    final depth = _insightsFromDb(p.insightDepth);
    if (depth != null) _insightsSetting = depth;
>>>>>>> c9232d41c2b393932cbfc089d74b3b88e0ca6841

    notifyListeners();
  }

  // ===== UI Actions (also persist) =====
<<<<<<< HEAD
  Future<void> setAiTone(AiTone tone) async {
    _aiTone = tone;
    notifyListeners();
    try {
      await _userPreferencesRepository.update(aiTone: tone);
=======
  Future<void> setWritingTone(WritingTone tone) async {
    _writingTone = tone;
    notifyListeners();

    try {
      await _userPreferencesRepository.update(aiTone: _toneToDb(tone));
>>>>>>> c9232d41c2b393932cbfc089d74b3b88e0ca6841
    } catch (_) {}
  }

  Future<void> setWritingStyle(WritingStyle style) async {
    _writingStyle = style;
    notifyListeners();
<<<<<<< HEAD
    try {
      await _userPreferencesRepository.update(writingStyle: style);
=======

    try {
      await _userPreferencesRepository.update(writingStyle: _styleToDb(style));
>>>>>>> c9232d41c2b393932cbfc089d74b3b88e0ca6841
    } catch (_) {}
  }

  Future<void> toggleFocusArea(FocusArea area) async {
    if (_focusAreas.contains(area)) {
      _focusAreas.remove(area);
    } else {
      _focusAreas.add(area);
    }
    notifyListeners();

    try {
      await _userPreferencesRepository.update(
<<<<<<< HEAD
        focusAreas: _focusAreas.toList(),
=======
        emphasis: _focusAreas.map(_focusToDb).toList(),
>>>>>>> c9232d41c2b393932cbfc089d74b3b88e0ca6841
      );
    } catch (_) {}
  }

<<<<<<< HEAD
  Future<void> setHandleUnclear(HandleUnclear value) async {
    _handleUnclear = value;
    notifyListeners();
    try {
      await _userPreferencesRepository.update(handleUnclear: value);
    } catch (_) {}
  }

  Future<void> setInsightDepth(InsightDepth value) async {
    _insightDepth = value;
    notifyListeners();
    try {
      await _userPreferencesRepository.update(insightDepth: value);
=======
  Future<void> setHandleUnclearDetails(HandleUnclearDetails value) async {
    _handleUnclearDetails = value;
    notifyListeners();

    try {
      await _userPreferencesRepository.update(handleUnclear: _unclearToDb(value));
    } catch (_) {}
  }

  Future<void> setInsightsSetting(InsightsSetting value) async {
    _insightsSetting = value;
    notifyListeners();

    try {
      await _userPreferencesRepository.update(insightDepth: _insightsToDb(value));
>>>>>>> c9232d41c2b393932cbfc089d74b3b88e0ca6841
    } catch (_) {}
  }

  // ===== Profile actions =====
  void changePassword() {
    debugPrint('Change password tapped');
  }

  Future<void> saveNickname() async {
    final newNick = _nicknameController.text.trim();
    await _userProfileRepository.updateNickname(newNick);
  }

<<<<<<< HEAD
=======
  // ===== DB <-> Enum mapping =====
  // 你 DB 里存的字符串如果和这里不一致，就把下面映射改成你真实的值！

  WritingTone? _toneFromDb(String? v) {
    switch ((v ?? '').toLowerCase()) {
      case 'neutral':
        return WritingTone.neutral;
      case 'empathetic':
        return WritingTone.empathetic;
      case 'analytical':
        return WritingTone.analytical;
      case 'enthusiastic':
        return WritingTone.enthusiastic;
      default:
        return null;
    }
  }

  String _toneToDb(WritingTone t) {
    switch (t) {
      case WritingTone.neutral:
        return 'neutral';
      case WritingTone.empathetic:
        return 'empathetic';
      case WritingTone.analytical:
        return 'analytical';
      case WritingTone.enthusiastic:
        return 'enthusiastic';
    }
  }

  WritingStyle? _styleFromDb(String? v) {
    switch ((v ?? '').toLowerCase()) {
      case 'better_self':
      case 'better':
      case 'betters':
      case 'bettersel':
      case 'betterself':
        return WritingStyle.betterSelf;
      case 'first_person':
      case 'firstperson':
        return WritingStyle.firstPerson;
      case 'observer':
        return WritingStyle.observer;
      default:
        return null;
    }
  }

  String _styleToDb(WritingStyle s) {
    switch (s) {
      case WritingStyle.betterSelf:
        return 'better_self';
      case WritingStyle.firstPerson:
        return 'first_person';
      case WritingStyle.observer:
        return 'observer';
    }
  }

  HandleUnclearDetails? _unclearFromDb(String? v) {
    switch ((v ?? '').toLowerCase()) {
      case 'ask_me':
      case 'askme':
        return HandleUnclearDetails.askMe;
      case 'make_inference':
      case 'makeinference':
        return HandleUnclearDetails.makeInference;
      case 'leave_blank':
      case 'leaveblank':
        return HandleUnclearDetails.leaveBlank;
      default:
        return null;
    }
  }

  String _unclearToDb(HandleUnclearDetails u) {
    switch (u) {
      case HandleUnclearDetails.askMe:
        return 'ask_me';
      case HandleUnclearDetails.makeInference:
        return 'make_inference';
      case HandleUnclearDetails.leaveBlank:
        return 'leave_blank';
    }
  }

  FocusArea? _focusFromDb(String v) {
    switch (v.toLowerCase()) {
      case 'events':
        return FocusArea.events;
      case 'emotions':
        return FocusArea.emotions;
      case 'growth':
        return FocusArea.growth;
      case 'gratitude':
        return FocusArea.gratitude;
      case 'tasks':
        return FocusArea.tasks;
      default:
        return null;
    }
  }

  String _focusToDb(FocusArea a) {
    switch (a) {
      case FocusArea.events:
        return 'events';
      case FocusArea.emotions:
        return 'emotions';
      case FocusArea.growth:
        return 'growth';
      case FocusArea.gratitude:
        return 'gratitude';
      case FocusArea.tasks:
        return 'tasks';
    }
  }

  InsightsSetting? _insightsFromDb(String? v) {
    switch ((v ?? '').toLowerCase()) {
      case 'summary_only':
      case 'summary':
        return InsightsSetting.summaryOnly;
      case 'identify_patterns':
      case 'patterns':
        return InsightsSetting.identifyPatterns;
      case 'growth_guidance':
      case 'guidance':
        return InsightsSetting.growthGuidance;
      default:
        return null;
    }
  }

  String _insightsToDb(InsightsSetting s) {
    switch (s) {
      case InsightsSetting.summaryOnly:
        return 'summary_only';
      case InsightsSetting.identifyPatterns:
        return 'identify_patterns';
      case InsightsSetting.growthGuidance:
        return 'growth_guidance';
    }
  }

>>>>>>> c9232d41c2b393932cbfc089d74b3b88e0ca6841
  @override
  void dispose() {
    _userProfileRepository.profileNotifier.removeListener(_onProfileChanged);
    _userPreferencesRepository.preferencesNotifier.removeListener(_onPreferencesChanged);
    _nicknameController.dispose();
    super.dispose();
  }
}