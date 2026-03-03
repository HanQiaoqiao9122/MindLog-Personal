import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../ui/login/widgets/login_page.dart';
import '../ui/signup/widgets/signup_page.dart';
import '../ui/signup/widgets/signup_email_verify.dart';
import '../ui/login/widgets/login_back_page.dart';
import '../ui/timeline/widgets/timeline_page.dart';
import '../ui/capture/widgets/capture_page.dart';
import '../ui/insights/widgets/insights_page.dart';
import '../ui/profile/widgets/profile_page.dart';
import '../ui/detail/widgets/detail_page.dart';
import '../ui/core/ui/bottom_nav.dart';
import '../data/repositories/auth_repository.dart';
import 'app_view.dart';

final GlobalKey<NavigatorState> _rootNavigatorKey = GlobalKey<NavigatorState>();
final GlobalKey<NavigatorState> _shellNavigatorKey =
    GlobalKey<NavigatorState>();

// this is inspired by compass_app from flutter samples
class AppRouter {
  static final AuthRepository _auth = AuthRepository();
  static final router = GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/login',

    redirect: (context, state) async {
      final isLoggedIn = _auth.currentUser != null;

      final loc = state.matchedLocation;
      final isOnLogin = loc == '/login' || loc == '/login_back';

      if (isLoggedIn && isOnLogin) return '/timeline';

      if (!isLoggedIn && loc == '/login') {
        final lastEmail = await _auth.getLastLoginEmail();
        if (lastEmail != null && lastEmail.trim().isNotEmpty) {
          return '/login_back';
        }
      }

      if (!isLoggedIn && loc == '/login_back') {
        final lastEmail = await _auth.getLastLoginEmail();
        if (lastEmail == null || lastEmail.trim().isEmpty) {
          return '/login';
        }
      }

      return null;
    },
    routes: [
      GoRoute(
        path: '/login',
        builder: (context, state) =>
            LoginPage(onLoginSuccess: () => context.go('/timeline')),
      ),
      GoRoute(
        path: '/login_back',
        builder: (context, state) =>
            LoginBackPage(onLoginSuccess: () => context.go('/timeline')),
      ),
      GoRoute(
        path: '/signup',
        builder: (context, state) => const SignupPage(),
      ),
      GoRoute(
        path: '/signup/verify',
        builder: (context, state) {
          final email = state.uri.queryParameters['email'] ?? '';
          return SignupEmailVerifyPage(email: email);
        },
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
            return const Scaffold(
              body: Center(child: Text('No entry provided')),
            );
          }
          return DetailPage(
            entry: entry as dynamic,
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
