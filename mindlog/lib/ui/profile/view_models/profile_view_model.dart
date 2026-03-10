import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../data/model/user_preferences.dart'
    show AiTone, WritingStyle, FocusArea, HandleUnclear, InsightDepth;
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

  String? _avatarUrl; // online fallback
  String? _avatarLocalPath; // offline first

  bool _isLoadingProfile = false;
  bool _isLoadingPreferences = false;

  bool _hasLoadedProfile = false;
  bool _hasLoadedPreferences = false;

  String? _errorMessage;

  // nickname button state
  String _dbNickname = '';
  bool _nicknameDirty = false;
  bool _isSavingNickname = false;
  bool _suppressNickListener = false;

  // avatar uploading state
  bool _isUploadingAvatar = false;

  // ===== Preferences (UI state) =====
  AiTone? _aiTone;
  WritingStyle? _writingStyle;
  final Set<FocusArea> _focusAreas = <FocusArea>{};
  HandleUnclear? _handleUnclear;
  InsightDepth? _insightDepth;

  // ===== Getters =====
  TextEditingController get nicknameController => _nicknameController;
  String get email => _email;

  String? get avatarUrl => _avatarUrl;
  String? get avatarLocalPath => _avatarLocalPath;

  bool get isLoadingProfile => _isLoadingProfile;
  bool get isLoadingPreferences => _isLoadingPreferences;

  bool get hasLoadedProfile => _hasLoadedProfile;
  bool get hasLoadedPreferences => _hasLoadedPreferences;

  String? get errorMessage => _errorMessage;

  bool get isSavingNickname => _isSavingNickname;
  bool get isUploadingAvatar => _isUploadingAvatar;

  bool get nicknameDirty => _nicknameDirty;

  bool get canChangeNickname =>
      hasLoadedProfile &&
      !_isSavingNickname &&
      (_nicknameController.text.trim() != _dbNickname);

  AiTone? get aiTone => _aiTone;
  WritingStyle? get writingStyle => _writingStyle;
  Set<FocusArea> get focusAreas => _focusAreas;
  HandleUnclear? get handleUnclear => _handleUnclear;
  InsightDepth? get insightDepth => _insightDepth;

  // ===== Init =====
  void _init() {
    _initFromAuth();

    _nicknameController.addListener(_onNicknameTextChanged);

    _userProfileRepository.profileNotifier.addListener(_onProfileChanged);
    _userPreferencesRepository.preferencesNotifier
        .addListener(_onPreferencesChanged);

    _refreshProfile();
    _refreshPreferences();
  }

  void _initFromAuth() {
    final user = _authRepository.currentUser;
    _email = user?.email ?? '';
    notifyListeners();
  }

  void _onNicknameTextChanged() {
    if (_suppressNickListener) return;

    final draft = _nicknameController.text.trim();
    final dirty = draft != _dbNickname;
    if (dirty != _nicknameDirty) {
      _nicknameDirty = dirty;
      notifyListeners();
    }
  }

  void _setError(String? msg) {
    _errorMessage = msg;
    notifyListeners();
  }

  void clearError() => _setError(null);

  // ===== Profile =====
  Future<void> _refreshProfile() async {
    _isLoadingProfile = true;
    notifyListeners();

    try {
      await _userProfileRepository.load();
      await _applyProfileToUI();
    } catch (e) {
      _setError(e.toString());
    } finally {
      _isLoadingProfile = false;
      _hasLoadedProfile = true;
      notifyListeners();
    }
  }

  void _onProfileChanged() {
    // listener 里不要直接 await
    unawaited(_applyProfileToUI());
  }

  Future<void> _applyProfileToUI() async {
    bool changed = false;
    final profile = _userProfileRepository.profileNotifier.value;

    // ---- nickname from DB ----
    final dbNick = profile?.nickname?.trim() ?? '';
    if (_dbNickname != dbNick) {
      _dbNickname = dbNick;
      changed = true;
    }

    // 如果用户正在编辑且内容和 DB 不一致，就不要强行覆盖输入框
    final currentText = _nicknameController.text;
    final shouldKeepUserTyping =
        currentText.trim() != _dbNickname && _nicknameDirty;

    if (!shouldKeepUserTyping) {
      if (currentText != dbNick) {
        _suppressNickListener = true;
        _nicknameController.text = dbNick;
        _suppressNickListener = false;
      }

      final newDirty = _nicknameController.text.trim() != _dbNickname;
      if (newDirty != _nicknameDirty) {
        _nicknameDirty = newDirty;
        changed = true;
      }
    }

    // ---- offline-first avatar (local cache path) ----
    try {
      final local = await _userProfileRepository.getAvatarLocalPath();
      final normalizedLocal =
          (local != null && local.isNotEmpty) ? local : null;
      if (_avatarLocalPath != normalizedLocal) {
        _avatarLocalPath = normalizedLocal;
        changed = true;
      }
    } catch (_) {
      if (_avatarLocalPath != null) {
        _avatarLocalPath = null;
        changed = true;
      }
    }

    // ---- online fallback url ----
    final path = profile?.avatarPath;
    if (path == null || path.isEmpty) {
      if (_avatarUrl != null) {
        _avatarUrl = null;
        changed = true;
      }
      if (changed) notifyListeners();
      return;
    }

    try {
      final url = await _userProfileRepository.getAvatarSignedUrl();
      final normalizedUrl = (url != null && url.isNotEmpty) ? url : null;
      if (_avatarUrl != normalizedUrl) {
        _avatarUrl = normalizedUrl;
        changed = true;
      }
    } catch (_) {
      if (_avatarUrl != null) {
        _avatarUrl = null;
        changed = true;
      }
    }

    if (changed) notifyListeners();
  }

  // ===== Preferences =====
  Future<void> _refreshPreferences() async {
    _isLoadingPreferences = true;
    notifyListeners();

    try {
      await _userPreferencesRepository.load();
      _applyPreferencesToUI();
    } catch (e) {
      _setError(e.toString());
    } finally {
      _isLoadingPreferences = false;
      _hasLoadedPreferences = true;
      notifyListeners();
    }
  }

  void _onPreferencesChanged() {
    _applyPreferencesToUI();
  }

  void _applyPreferencesToUI() {
    final p = _userPreferencesRepository.preferencesNotifier.value;
    if (p == null) return;

    bool changed = false;

    if (_aiTone != p.aiTone) {
      _aiTone = p.aiTone;
      changed = true;
    }
    if (_writingStyle != p.writingStyle) {
      _writingStyle = p.writingStyle;
      changed = true;
    }
    if (_handleUnclear != p.handleUnclear) {
      _handleUnclear = p.handleUnclear;
      changed = true;
    }
    if (_insightDepth != p.insightDepth) {
      _insightDepth = p.insightDepth;
      changed = true;
    }

    final list = p.emphasis ?? const <FocusArea>[];
    final newSet = list.toSet();
    if (!setEquals(_focusAreas, newSet)) {
      _focusAreas
        ..clear()
        ..addAll(newSet);
      changed = true;
    }

    if (changed) notifyListeners();
  }

  // ===== Preferences Actions (optimistic + rollback) =====
  Future<void> setAiTone(AiTone tone) async {
    final prev = _aiTone;
    _aiTone = tone;
    notifyListeners();

    try {
      await _userPreferencesRepository.update(aiTone: tone);
    } catch (e) {
      _aiTone = prev;
      _setError(e.toString());
    }
  }

  Future<void> setWritingStyle(WritingStyle style) async {
    final prev = _writingStyle;
    _writingStyle = style;
    notifyListeners();

    try {
      await _userPreferencesRepository.update(writingStyle: style);
    } catch (e) {
      _writingStyle = prev;
      _setError(e.toString());
    }
  }

  Future<void> setHandleUnclear(HandleUnclear value) async {
    final prev = _handleUnclear;
    _handleUnclear = value;
    notifyListeners();

    try {
      await _userPreferencesRepository.update(handleUnclear: value);
    } catch (e) {
      _handleUnclear = prev;
      _setError(e.toString());
    }
  }

  Future<void> setInsightDepth(InsightDepth value) async {
    final prev = _insightDepth;
    _insightDepth = value;
    notifyListeners();

    try {
      await _userPreferencesRepository.update(insightDepth: value);
    } catch (e) {
      _insightDepth = prev;
      _setError(e.toString());
    }
  }

  Future<void> toggleFocusArea(FocusArea area) async {
    final prev = Set<FocusArea>.from(_focusAreas);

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
    } catch (e) {
      _focusAreas
        ..clear()
        ..addAll(prev);
      _setError(e.toString());
    }
  }

  // ===== Profile actions =====
  void changePassword() {
    debugPrint('Change password tapped');
  }

  Future<void> submitNicknameChange() async {
    if (!canChangeNickname) return;

    _isSavingNickname = true;
    notifyListeners();

    final newNick = _nicknameController.text.trim();

    try {
      if (newNick.isEmpty) {
        await _userProfileRepository.clearNickname();
      } else {
        await _userProfileRepository.updateNickname(newNick);
      }
      // 成功后 profileNotifier 会更新 -> _applyProfileToUI 会把按钮置灰
    } catch (e) {
      _setError(e.toString());

      // 回滚输入框到 DB
      _suppressNickListener = true;
      _nicknameController.text = _dbNickname;
      _suppressNickListener = false;
      _nicknameDirty = false;
      notifyListeners();
    } finally {
      _isSavingNickname = false;
      notifyListeners();
    }
  }

Future<void> uploadAvatar(File file) async {
  _isUploadingAvatar = true;
  notifyListeners();

  final oldLocal = _avatarLocalPath;
  final oldUrl = _avatarUrl;

  try {
    await _userProfileRepository.uploadAndSetAvatar(file);

    // 你 repo 已封装：用远端重新刷新本地缓存
    await _userProfileRepository.refreshAvatarLocalCache();

    // 重新把本地路径 + signed url 读出来
    await _applyProfileToUI();

    // ✅ 关键：清掉 Flutter 的图片缓存
    // 1) old local
    if (oldLocal != null && oldLocal.isNotEmpty) {
      await FileImage(File(oldLocal)).evict();
    }
    // 2) new local
    if (_avatarLocalPath != null && _avatarLocalPath!.isNotEmpty) {
      await FileImage(File(_avatarLocalPath!)).evict();
    }

    // 3) old network
    if (oldUrl != null && oldUrl.isNotEmpty) {
      await NetworkImage(oldUrl).evict();
    }
    // 4) new network
    if (_avatarUrl != null && _avatarUrl!.isNotEmpty) {
      await NetworkImage(_avatarUrl!).evict();
    }

    // 再通知一次，确保 CircleAvatar 重建
    notifyListeners();
  } catch (e) {
    _setError(e.toString());
  } finally {
    _isUploadingAvatar = false;
    notifyListeners();
  }
}

  @override
  void dispose() {
    _nicknameController.removeListener(_onNicknameTextChanged);
    _userProfileRepository.profileNotifier.removeListener(_onProfileChanged);
    _userPreferencesRepository.preferencesNotifier
        .removeListener(_onPreferencesChanged);
    _nicknameController.dispose();
    super.dispose();
  }
}