import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../ui/login/widgets/login_page.dart';
import '../ui/timeline/widgets/timeline_page.dart';
import '../ui/capture/widgets/capture_page.dart';
import '../ui/insights/widgets/insights_page.dart';
import '../ui/profile/widgets/profile_page.dart';
import '../ui/detail/widgets/detail_page.dart';
import '../ui/core/ui/bottom_nav.dart';
import 'app_view.dart';

final GlobalKey<NavigatorState> _rootNavigatorKey = GlobalKey<NavigatorState>();
final GlobalKey<NavigatorState> _shellNavigatorKey =
    GlobalKey<NavigatorState>();

// this is inspired by compass_app from flutter samples
class AppRouter {
  static final router = GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/login',
    routes: [
      GoRoute(
        path: '/login',
        builder: (context, state) =>
            LoginPage(onLoginSuccess: () => context.go('/timeline')),
      ),
      GoRoute(
        path: '/capture',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) =>
            CapturePage(
              onSaved: () => context.go('/timeline'),
              onCancel: () => context.pop(),
            ),
      ),
      GoRoute(
        path: '/profile',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => ProfilePage(
        onBack: () => context.pop(),
        ),
      ),
      GoRoute(
        path: '/detail',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final entry = state.extra;
          if (entry == null) {
            // 防止误跳转导致崩溃：回到 timeline
            return const Scaffold(
              body: Center(child: Text('No entry provided')),
            );
          }
          return DetailPage(
            entry: entry as dynamic, // 这里保持最小侵入；你项目里应该是 DiaryEntry
            onBack: () => context.pop(),
          );
        },
      ),
      ShellRoute(
        navigatorKey: _shellNavigatorKey,
        builder: (context, state, child) {
          return Scaffold(
            backgroundColor: Colors.white,
            body: child,
            bottomNavigationBar: BottomNav(
              currentView: _getCurrentView(state.matchedLocation),
              onTap: (view) {
                switch (view) {
                  case AppView.timeline:
                    context.go('/timeline');
                    break;
                  case AppView.insights:
                    context.go('/insights');
                    break;
                  case AppView.capture:
                    context.push('/capture');
                    break;
                  case AppView.login:
                    context.go('/login');
                    break;
                  case AppView.profile:
                    context.push('/profile');
                    break;
                }
              },
            ),
          );
        },
        routes: [
          GoRoute(
            path: '/timeline',
            builder: (context, state) => const TimelinePage(),
          ),
          GoRoute(
            path: '/insights',
            builder: (context, state) => const InsightsPage(),
          ),
        ],
      ),
    ],
  );

  static AppView _getCurrentView(String location) {
    if (location == '/timeline') return AppView.timeline;
    if (location == '/insights') return AppView.insights;
    if (location == '/capture') return AppView.capture;
    if (location.startsWith('/profile')) return AppView.profile;
    return AppView.login;
  }
}
