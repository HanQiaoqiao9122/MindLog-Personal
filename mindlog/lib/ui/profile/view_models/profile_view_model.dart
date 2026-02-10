import 'package:flutter/material.dart';

enum WritingTone {
  neutral,
  empathetic,
  analytical,
  enthusiastic,
}

class ProfileViewModel extends ChangeNotifier {
  ProfileViewModel({
    required String nickname,
    required String email,
    WritingTone tone = WritingTone.enthusiastic,
  })  : _nicknameController = TextEditingController(text: nickname),
        _email = email,
        _writingTone = tone;

  // ===== Fields =====
  final TextEditingController _nicknameController;
  final String _email;

  WritingTone _writingTone;

  // ===== Getters =====
  TextEditingController get nicknameController => _nicknameController;
  String get email => _email;
  WritingTone get writingTone => _writingTone;

  // ===== Actions =====
  void setWritingTone(WritingTone tone) {
    _writingTone = tone;
    notifyListeners();
  }

  void saveProfile() {
    // 🔗 未来接 Supabase
    debugPrint('Nickname: ${_nicknameController.text}');
    debugPrint('Tone: $_writingTone');
  }

  @override
  void dispose() {
    _nicknameController.dispose();
    super.dispose();
  }
}
