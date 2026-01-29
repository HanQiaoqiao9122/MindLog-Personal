import 'package:flutter/material.dart';
import 'routing/app_state.dart';
import 'routing/app_view.dart';
import 'ui/login/widgets/login_page.dart';
import 'ui/timeline/widgets/timeline_page.dart';
import 'ui/capture/widgets/capture_page.dart';
import 'ui/insights/widgets/insights_page.dart';
import 'ui/core/ui/bottom_nav.dart';

void main() {
  runApp(const MindLogApp());
}

class MindLogApp extends StatefulWidget {
  const MindLogApp({super.key});

  @override
  State<MindLogApp> createState() => _MindLogAppState();
}

class _MindLogAppState extends State<MindLogApp> {
  final AppState appState = AppState();

  Widget _buildPage() {
    switch (appState.currentView) {
      case AppView.login:
        return LoginPage(
          onLoginSuccess: () =>
              setState(() => appState.changeView(AppView.timeline)),
        );
      case AppView.timeline:
        return const TimelinePage();
      case AppView.capture:
        return CapturePage(
          onSaved: () =>
              setState(() => appState.changeView(AppView.timeline)),
        );
      case AppView.insights:
        return const InsightsPage();
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: _buildPage(),
        bottomNavigationBar:
            appState.currentView == AppView.login
                ? null
                : BottomNav(
                    currentView: appState.currentView,
                    onTap: (view) =>
                        setState(() => appState.changeView(view)),
                  ),
      ),
    );
  }
}
