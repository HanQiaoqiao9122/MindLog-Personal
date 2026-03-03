import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../data/repositories/auth_repository.dart';
import '../../../data/repositories/user_profile_repository.dart';

class LoginViewModel extends ChangeNotifier {
  final IAuthRepository _authRepository;
  final IUserProfileRepository _userProfileRepository;

  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  User? _user;
  bool _isLoading = false;
  String? _errorMessage;

  String? _avatarUrl;
  String? _nickName;

  VoidCallback? _profileListenerDisposer;

  LoginViewModel({
    IAuthRepository? authRepository,
    IUserProfileRepository? userProfileRepository,
  })  : _authRepository = authRepository ?? AuthRepository(),
        _userProfileRepository = userProfileRepository ?? UserProfileRepository() {
    _init();
  }

  // ======= getters =======
  User? get user => _user;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  String? get avatarUrl => _avatarUrl;
  String? get nickName => _nickName;

  String get email => emailController.text.trim();

  String get displayName {
    final nick = _nickName?.trim();
    if (nick != null && nick.isNotEmpty) return nick;

    final e = email;
    if (e.isEmpty) return 'Welcome back';
    final idx = e.indexOf('@');
    return idx > 0 ? e.substring(0, idx) : e;
  }

  // ======= lifecycle =======
  void _init() {
    _user = _authRepository.currentUser;


    _loadLastLoginEmail();


    if (_user != null) {
      _loadProfileAndAvatar();
      _bindProfileNotifier();
    }


    _authRepository.authStateChanges.listen((state) async {
      _user = state.session?.user;

      if (_user != null) {
        await _loadProfileAndAvatar();
        _bindProfileNotifier();
      } else {

        _nickName = null;
        _avatarUrl = null;
      }

      notifyListeners();
    });
  }

  void _bindProfileNotifier() {

    if (_profileListenerDisposer != null) return;

    void listener() {
      _syncFromProfileNotifier();
    }

    _userProfileRepository.profileNotifier.addListener(listener);
    _profileListenerDisposer = () {
      _userProfileRepository.profileNotifier.removeListener(listener);
    };
  }

  Future<void> _loadLastLoginEmail() async {
    try {
      final lastEmail = await _authRepository.getLastLoginEmail();
      if (lastEmail != null && lastEmail.trim().isNotEmpty) {
        emailController.text = lastEmail.trim();
        notifyListeners();
      }
    } catch (_) {
      // ignore
    }
  }

  Future<void> _loadProfileAndAvatar() async {
    try {

      await _userProfileRepository.load();
      _syncFromProfileNotifier();

      final url = await _userProfileRepository.getAvatarSignedUrl();
      final normalized = (url != null && url.isNotEmpty) ? url : null;
      if (_avatarUrl != normalized) {
        _avatarUrl = normalized;
        notifyListeners();
      }
    } catch (_) {

    }
  }

  void _syncFromProfileNotifier() {
    final profile = _userProfileRepository.profileNotifier.value;
    final nick = profile?.nickname?.trim();
    if (_nickName != nick) {
      _nickName = nick;
      notifyListeners();
    }
  }

  // ======= actions =======
  Future<void> login(VoidCallback onSuccess) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final e = emailController.text.trim();
      final p = passwordController.text.trim();

      if (e.isEmpty) throw Exception('Email is empty');
      if (p.isEmpty) throw Exception('Password is empty');

      await _authRepository.signIn(e, p);
      await _authRepository.saveLastLoginEmail(e);


      onSuccess();
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void clearPassword() {
    passwordController.clear();
    notifyListeners();
  }
  

  @override
  void dispose() {
    _profileListenerDisposer?.call();
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }
}