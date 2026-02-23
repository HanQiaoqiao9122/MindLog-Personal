import 'package:flutter/material.dart';
import '../../../data/repositories/auth_repository.dart';

enum WritingTone { 
  neutral, 
  empathetic, 
  analytical, 
  enthusiastic 
  }
enum WritingStyle { 
  betterSelf, 
  firstPerson, 
  observer 
  }
enum FocusArea { 
  events, 
  emotions, 
  growth, 
  gratitude, 
  tasks }
enum HandleUnclearDetails {
  askMe, 
  makeInference, 
  leaveBlank 
  }
enum InsightsSetting { 
  summaryOnly, 
  identifyPatterns, 
  growthGuidance 
  }

class ProfileViewModel extends ChangeNotifier {
  ProfileViewModel({
    required IAuthRepository authRepository,
  })  : _authRepository = authRepository,
        _nicknameController = TextEditingController() {
    _initFromAuth();
  }

  final IAuthRepository _authRepository;

  // ===== Fields =====
  final TextEditingController _nicknameController;
  String _email = '';

  WritingTone _writingTone = WritingTone.neutral;
  WritingStyle _writingStyle = WritingStyle.betterSelf;
  final Set<FocusArea> _focusAreas = {FocusArea.events, FocusArea.emotions};
  HandleUnclearDetails _handleUnclearDetails = HandleUnclearDetails.askMe;
  InsightsSetting _insightsSetting = InsightsSetting.identifyPatterns;

  // ===== Getters =====
  TextEditingController get nicknameController => _nicknameController;
  String get email => _email;

  WritingTone get writingTone => _writingTone;
  WritingStyle get writingStyle => _writingStyle;
  Set<FocusArea> get focusAreas => _focusAreas;
  HandleUnclearDetails get handleUnclearDetails => _handleUnclearDetails;
  InsightsSetting get insightsSetting => _insightsSetting;

  void _initFromAuth() {
    final user = _authRepository.currentUser;

    _email = user?.email ?? '';

    final meta = user?.userMetadata;
    final nick = (meta?['nickname'] as String?)?.trim();

    if (nick != null && nick.isNotEmpty) {
      _nicknameController.text = nick;
    } else {
      final fallback = (_email.contains('@')) ? _email.split('@').first : 'User';
      _nicknameController.text = fallback;
    }

    notifyListeners();
  }

  // ===== Actions =====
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
    debugPrint('Change password tapped');
  }

  @override
  void dispose() {
    _nicknameController.dispose();
    super.dispose();
  }
}