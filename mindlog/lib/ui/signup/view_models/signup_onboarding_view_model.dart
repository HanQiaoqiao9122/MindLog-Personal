import 'dart:io';

import 'package:flutter/material.dart';
import '../../../data/model/user_preferences.dart';
import '../../../data/repositories/user_profile_repository.dart';
import '../../../data/repositories/user_preferences_repository.dart';

class SignupOnboardingViewModel extends ChangeNotifier {
  final IUserProfileRepository _profileRepository;
  final IUserPreferencesRepository _preferencesRepository;

  SignupOnboardingViewModel({
    required IUserProfileRepository profileRepository,
    required IUserPreferencesRepository preferencesRepository,
  })  : _profileRepository = profileRepository,
        _preferencesRepository = preferencesRepository;

  bool _isLoading = false;
  String? _errorMessage;

  String? _nickname;
  String? _avatarPath;
  AiTone? _aiTone;
  WritingStyle? _writingStyle;
  HandleUnclear? _handleUnclear;
  List<FocusArea> _focusAreas = [];
  InsightDepth? _insightDepth;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  String? get nickname => _nickname;
  String? get avatarPath => _avatarPath;
  AiTone? get aiTone => _aiTone;
  WritingStyle? get writingStyle => _writingStyle;
  HandleUnclear? get handleUnclear => _handleUnclear;
  List<FocusArea> get focusAreas => List.unmodifiable(_focusAreas);
  InsightDepth? get insightDepth => _insightDepth;

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  void setNickname(String value) {
    _nickname = value.trim().isEmpty ? null : value.trim();
    notifyListeners();
  }

  void setAvatarPath(String? path) {
    _avatarPath = path;
    notifyListeners();
  }

  void setAiTone(AiTone? value) {
    _aiTone = value;
    notifyListeners();
  }

  void setWritingStyle(WritingStyle? value) {
    _writingStyle = value;
    notifyListeners();
  }

  void setHandleUnclear(HandleUnclear? value) {
    _handleUnclear = value;
    notifyListeners();
  }

  void setFocusAreas(List<FocusArea> values) {
    _focusAreas = values;
    notifyListeners();
  }

  void setInsightDepth(InsightDepth? value) {
    _insightDepth = value;
    notifyListeners();
  }

  Future<void> _run(Future<void> Function() action) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await action();
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> saveNickname() async {
    if ((_nickname ?? '').isEmpty) {
      _errorMessage = 'Nickname cannot be empty.';
      notifyListeners();
      return false;
    }

    await _run(() async {
      await _profileRepository.ensure();
      await _profileRepository.updateNickname(_nickname!);
    });

    return _errorMessage == null;
  }

  Future<bool> saveAvatar() async {
    await _run(() async {
      await _profileRepository.ensure();

      if (_avatarPath != null && _avatarPath!.isNotEmpty) {
        await _profileRepository.uploadAndSetAvatar(File(_avatarPath!));
      }
    });

    return _errorMessage == null;
  }

  Future<bool> saveAiTone() async {
    await _run(() async {
      await _preferencesRepository.ensure();
      await _preferencesRepository.update(aiTone: _aiTone);
    });

    return _errorMessage == null;
  }

  Future<bool> saveWritingStyle() async {
    await _run(() async {
      await _preferencesRepository.ensure();
      await _preferencesRepository.update(writingStyle: _writingStyle);
    });

    return _errorMessage == null;
  }

  Future<bool> saveHandleUnclear() async {
    await _run(() async {
      await _preferencesRepository.ensure();
      await _preferencesRepository.update(handleUnclear: _handleUnclear);
    });

    return _errorMessage == null;
  }

  Future<bool> saveFocusAreas() async {
    await _run(() async {
      await _preferencesRepository.ensure();
      await _preferencesRepository.update(focusAreas: _focusAreas);
    });

    return _errorMessage == null;
  }

  Future<bool> saveInsightDepth() async {
    await _run(() async {
      await _preferencesRepository.ensure();
      await _preferencesRepository.update(insightDepth: _insightDepth);
    });

    return _errorMessage == null;
  }
}