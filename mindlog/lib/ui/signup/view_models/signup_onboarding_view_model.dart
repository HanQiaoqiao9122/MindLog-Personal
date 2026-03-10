import 'dart:io';
import 'package:flutter/material.dart';

import '../../../data/model/user_preferences.dart';
import '../../../data/repositories/user_profile_repository.dart';
import '../../../data/repositories/user_preferences_repository.dart';

class SignupOnboardingViewModel extends ChangeNotifier {
  final IUserProfileRepository _profileRepository;
  final IUserPreferencesRepository _preferencesRepository;

  bool _isLoading = false;
  String? _errorMessage;

  String? _nickname;
  String? _avatarPath;
  AiTone? _aiTone;
  WritingStyle? _writingStyle;
  HandleUnclear? _handleUnclear;
  List<FocusArea> _focusAreas = [];
  InsightDepth? _insightDepth;

  SignupOnboardingViewModel({
    IUserProfileRepository? profileRepository,
    IUserPreferencesRepository? preferencesRepository,
  })  : _profileRepository = profileRepository ?? UserProfileRepository(),
        _preferencesRepository =
            preferencesRepository ?? UserPreferencesRepository();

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
    final trimmed = value.trim();
    _nickname = trimmed.isEmpty ? null : trimmed;
    notifyListeners();
  }

  void setAvatarPath(String? path) {
    final trimmed = path?.trim();
    _avatarPath = (trimmed == null || trimmed.isEmpty) ? null : trimmed;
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
    _focusAreas = List<FocusArea>.from(values);
    notifyListeners();
  }

  void toggleFocusArea(FocusArea area) {
    if (_focusAreas.contains(area)) {
      _focusAreas.remove(area);
    } else {
      _focusAreas.add(area);
    }
    notifyListeners();
  }

  void setInsightDepth(InsightDepth? value) {
    _insightDepth = value;
    notifyListeners();
  }

  Future<bool> _run(Future<void> Function() action) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await action();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> saveNickname() async {
    final nickname = _nickname?.trim() ?? '';

    if (nickname.isEmpty) {
      _errorMessage = 'Nickname cannot be empty.';
      notifyListeners();
      return false;
    }

    return _run(() async {
      await _profileRepository.ensure();
      await _profileRepository.updateNickname(nickname);
    });
  }

  Future<bool> saveAvatar() async {
    return _run(() async {
      await _profileRepository.ensure();

      final path = _avatarPath?.trim();
      if (path != null && path.isNotEmpty) {
        await _profileRepository.uploadAndSetAvatar(File(path));
      }
    });
  }

  Future<bool> saveAiTone() async {
    return _run(() async {
      await _preferencesRepository.ensure();
      await _preferencesRepository.update(aiTone: _aiTone);
    });
  }

  Future<bool> saveWritingStyle() async {
    return _run(() async {
      await _preferencesRepository.ensure();
      await _preferencesRepository.update(writingStyle: _writingStyle);
    });
  }

  Future<bool> saveHandleUnclear() async {
    return _run(() async {
      await _preferencesRepository.ensure();
      await _preferencesRepository.update(handleUnclear: _handleUnclear);
    });
  }

  Future<bool> saveFocusAreas() async {
    return _run(() async {
      await _preferencesRepository.ensure();
      await _preferencesRepository.update(
        focusAreas: List<FocusArea>.from(_focusAreas),
      );
    });
  }

  Future<bool> saveInsightDepth() async {
    return _run(() async {
      await _preferencesRepository.ensure();
      await _preferencesRepository.update(insightDepth: _insightDepth);
    });
  }

  Future<bool> completeInsightOnboarding(String? insightValue) async {
  switch (insightValue) {
    case 'summary_only':
      _insightDepth = InsightDepth.summaryOnly;
      break;
    case 'plus_patterns':
      _insightDepth = InsightDepth.plusPatterns;
      break;
    case 'plus_suggestions':
      _insightDepth = InsightDepth.plusSuggestions;
      break;
    default:
      _insightDepth = InsightDepth.summaryOnly;
  }

  return saveInsightDepth();
}

  Future<bool> saveAll() async {
    final nickname = _nickname?.trim() ?? '';

    if (nickname.isEmpty) {
      _errorMessage = 'Nickname cannot be empty.';
      notifyListeners();
      return false;
    }

    return _run(() async {
      await _profileRepository.ensure();
      await _preferencesRepository.ensure();

      await _profileRepository.updateNickname(nickname);

      final path = _avatarPath?.trim();
      if (path != null && path.isNotEmpty) {
        await _profileRepository.uploadAndSetAvatar(File(path));
      }

      await _preferencesRepository.update(
        aiTone: _aiTone,
        writingStyle: _writingStyle,
        handleUnclear: _handleUnclear,
        focusAreas: List<FocusArea>.from(_focusAreas),
        insightDepth: _insightDepth,
      );
    });
  }

  Future<bool> skipToTimelineAndFillDefaults({
  String? nickname,
  String? avatarPath,
  String? aiTone,
  String? writingStyle,
  String? handleUnclear,
  List<String>? focusAreas,
  String? insightDepth,
}) async {
  _nickname = (nickname?.trim().isNotEmpty ?? false) ? nickname!.trim() : _nickname;
  _avatarPath = (avatarPath?.trim().isNotEmpty ?? false) ? avatarPath!.trim() : _avatarPath;

  _aiTone = AiToneDb.fromDb(aiTone) ?? _aiTone ?? AiTone.neutral;
  _writingStyle =
      WritingStyleDb.fromDb(writingStyle) ?? _writingStyle ?? WritingStyle.likeMyself;
  _handleUnclear = HandleUnclearDb.fromDb(handleUnclear) ??
      _handleUnclear ??
      HandleUnclear.useOnlyWhatISay;

  final parsedFocusAreas = (focusAreas ?? [])
      .map(FocusAreaDb.fromDb)
      .whereType<FocusArea>()
      .toList();

  _focusAreas = parsedFocusAreas.isNotEmpty
      ? parsedFocusAreas
      : (_focusAreas.isNotEmpty ? _focusAreas : [FocusArea.events]);

  _insightDepth = InsightDepthDb.fromDb(insightDepth) ??
      _insightDepth ??
      InsightDepth.summaryOnly;

  return _run(() async {
    await _profileRepository.ensure();
    await _preferencesRepository.ensure();

    if ((_nickname?.trim().isNotEmpty ?? false)) {
      await _profileRepository.updateNickname(_nickname!.trim());
    }

    final path = _avatarPath?.trim();
    if (path != null && path.isNotEmpty) {
      await _profileRepository.uploadAndSetAvatar(File(path));
    }

    await _preferencesRepository.update(
      aiTone: _aiTone,
      writingStyle: _writingStyle,
      handleUnclear: _handleUnclear,
      focusAreas: List<FocusArea>.from(_focusAreas),
      insightDepth: _insightDepth,
    );
  });
}

  
}