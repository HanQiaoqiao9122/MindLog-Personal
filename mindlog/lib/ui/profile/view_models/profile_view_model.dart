import 'package:flutter/material.dart';

import '../../../data/model/user_preferences.dart'
    show UserPreferences, AiTone, WritingStyle, FocusArea, HandleUnclear, InsightDepth;
import '../../../data/repositories/auth_repository.dart';
import '../../../data/repositories/user_profile_repository.dart';
import '../../../data/repositories/user_preferences_repository.dart';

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
  AiTone _aiTone = AiTone.neutral;
  WritingStyle _writingStyle = WritingStyle.likeMyself;
  final Set<FocusArea> _focusAreas = {FocusArea.events, FocusArea.emotions};
  HandleUnclear _handleUnclear = HandleUnclear.lightlyFillGaps;
  InsightDepth _insightDepth = InsightDepth.plusPatterns;

  // ===== Getters =====
  TextEditingController get nicknameController => _nicknameController;
  String get email => _email;
  String? get avatarUrl => _avatarUrl;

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

    if (p.aiTone != null) _aiTone = p.aiTone!;
    if (p.writingStyle != null) _writingStyle = p.writingStyle!;
    if (p.handleUnclear != null) _handleUnclear = p.handleUnclear!;
    if (p.insightDepth != null) _insightDepth = p.insightDepth!;

    final list = p.emphasis ?? const <FocusArea>[];
    _focusAreas
      ..clear()
      ..addAll(list);

    notifyListeners();
  }

  // ===== UI Actions (also persist) =====
  Future<void> setAiTone(AiTone tone) async {
    _aiTone = tone;
    notifyListeners();
    try {
      await _userPreferencesRepository.update(aiTone: tone);
    } catch (_) {}
  }

  Future<void> setWritingStyle(WritingStyle style) async {
    _writingStyle = style;
    notifyListeners();
    try {
      await _userPreferencesRepository.update(writingStyle: style);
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
        focusAreas: _focusAreas.toList(),
      );
    } catch (_) {}
  }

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

  @override
  void dispose() {
    _userProfileRepository.profileNotifier.removeListener(_onProfileChanged);
    _userPreferencesRepository.preferencesNotifier.removeListener(_onPreferencesChanged);
    _nicknameController.dispose();
    super.dispose();
  }
}