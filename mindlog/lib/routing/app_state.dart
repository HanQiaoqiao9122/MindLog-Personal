import 'package:flutter/material.dart';
import 'app_view.dart';

class AppState extends ChangeNotifier {
  AppView _currentView = AppView.login;

  AppView get currentView => _currentView;

  void changeView(AppView view) {
    if (_currentView == view) return;
    _currentView = view;
    notifyListeners();
  }
}
