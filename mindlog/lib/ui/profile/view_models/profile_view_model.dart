import 'package:flutter/material.dart';

/// ===== Enums =====

enum WritingTone {
  neutral,
  empathetic,
  analytical,
  enthusiastic,
}

enum WritingStyle {
  betterSelf,
  firstPerson,
  observer,
}

enum FocusArea {
  events,
  emotions,
  growth,
  gratitude,
  tasks,
}

enum HandleUnclearDetails {
  askMe,
  makeInference,
  leaveBlank,
}

enum InsightsSetting {
  summaryOnly,
  identifyPatterns,
  growthGuidance,
}

/// ===== ViewModel =====

class ProfileViewModel extends ChangeNotifier {
  ProfileViewModel({
    required String nickname,
    required String email,
  })  : _nicknameController = TextEditingController(text: nickname),
        _email = email;

  // ========================
  // Fields
  // ========================

  final TextEditingController _nicknameController;
  final String _email;

  WritingTone _writingTone = WritingTone.neutral;
  WritingStyle _writingStyle = WritingStyle.betterSelf;

  final Set<FocusArea> _focusAreas = {
    FocusArea.events,
    FocusArea.emotions,
  };

  HandleUnclearDetails _handleUnclearDetails =
      HandleUnclearDetails.askMe;

  InsightsSetting _insightsSetting =
      InsightsSetting.identifyPatterns;

  // ========================
  // Getters
  // ========================

  TextEditingController get nicknameController =>
      _nicknameController;

  String get email => _email;

  WritingTone get writingTone => _writingTone;

  WritingStyle get writingStyle => _writingStyle;

  Set<FocusArea> get focusAreas => _focusAreas;

  HandleUnclearDetails get handleUnclearDetails =>
      _handleUnclearDetails;

  InsightsSetting get insightsSetting =>
      _insightsSetting;

  // ========================
  // Actions
  // ========================

  void setWritingTone(WritingTone tone) {
    _writingTone = tone;
    notifyListeners();
  }

  void setWritingStyle(WritingStyle style) {
    _writingStyle = style;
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

  void setHandleUnclearDetails(HandleUnclearDetails value) {
    _handleUnclearDetails = value;
    notifyListeners();
  }

  void setInsightsSetting(InsightsSetting value) {
    _insightsSetting = value;
    notifyListeners();
  }

  void changePassword() {
    debugPrint("Change password tapped");
  }

  void logout() {
    debugPrint("Logout tapped");
  }

  // ========================
  // Dispose
  // ========================

  @override
  void dispose() {
    _nicknameController.dispose();
    super.dispose();
  }
}