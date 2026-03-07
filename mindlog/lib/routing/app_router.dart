import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../ui/login/widgets/login_page.dart';
import '../ui/signup/widgets/signup_page.dart';
import '../ui/signup/widgets/signup_email_verify.dart';

import '../ui/signup/widgets/signup_onboarding_nickname.dart';
import '../ui/signup/widgets/signup_onboarding_avatar.dart';
import '../ui/signup/widgets/signup_onboarding_ai_tone.dart';
import '../ui/signup/widgets/signup_onboarding_ai_writingstyle.dart';
import '../ui/signup/widgets/signup_onboarding_ai_detailhandle.dart';
import '../ui/signup/widgets/signup_onboarding_ai_emphasize.dart';
import '../ui/signup/widgets/signup_onboarding_insight.dart';
import '../ui/signup/widgets/signup_onboarding_scaffold.dart';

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

class AppRouter {
  static final AuthRepository _auth = AuthRepository();

  static final router = GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/login',

    redirect: (context, state) async {
      final isLoggedIn = _auth.currentUser != null;
      final loc = state.matchedLocation;

      final isOnLogin = loc == '/login' || loc == '/login_back';
      final isOnAuthFlow =
          loc == '/signup' ||
          loc == '/signup/verify' ||
          loc.startsWith('/onboarding');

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

      // 这里先允许未登录用户访问 signup / verify / onboarding
      // 因为 OTP 验证前 currentUser 可能还没有建立 session
      if (!isLoggedIn && isOnAuthFlow) {
        return null;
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
          final data = state.extra as Map;

          return SignupEmailVerifyPage(
            email: data['email'],
            password: data['password'],
          );
        },
      ),

      // -----------------------------
      // Onboarding routes
      // -----------------------------
      GoRoute(
        path: '/onboarding/nickname',
        builder: (context, state) {
          final data = state.extra is SignupOnboardingData
              ? state.extra as SignupOnboardingData
              : const SignupOnboardingData();
          return SignupOnboardingNicknamePage(data: data);
        },
      ),

      GoRoute(
        path: '/onboarding/avatar',
        builder: (context, state) {
          final data = state.extra is SignupOnboardingData
              ? state.extra as SignupOnboardingData
              : const SignupOnboardingData();
          return SignupOnboardingAvatarPage(data: data);
        },
      ),

      GoRoute(
        path: '/onboarding/ai-tone',
        builder: (context, state) {
          final data = state.extra is SignupOnboardingData
              ? state.extra as SignupOnboardingData
              : const SignupOnboardingData();
          return SignupOnboardingAiTonePage(data: data);
        },
      ),

      GoRoute(
        path: '/onboarding/writing-style',
        builder: (context, state) {
          final data = state.extra is SignupOnboardingData
              ? state.extra as SignupOnboardingData
              : const SignupOnboardingData();
          return SignupOnboardingAiWritingStylePage(data: data);
        },
      ),

      GoRoute(
        path: '/onboarding/detail-handle',
        builder: (context, state) {
          final data = state.extra is SignupOnboardingData
              ? state.extra as SignupOnboardingData
              : const SignupOnboardingData();
          return SignupOnboardingAiDetailHandlePage(data: data);
        },
      ),

      GoRoute(
        path: '/onboarding/emphasize',
        builder: (context, state) {
          final data = state.extra is SignupOnboardingData
              ? state.extra as SignupOnboardingData
              : const SignupOnboardingData();
          return SignupOnboardingAiEmphasizePage(data: data);
        },
      ),

      GoRoute(
        path: '/onboarding/insight',
        builder: (context, state) {
          final data = state.extra is SignupOnboardingData
              ? state.extra as SignupOnboardingData
              : const SignupOnboardingData();
          return SignupOnboardingInsightPage(data: data);
        },
      ),

      GoRoute(
        path: '/capture',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => CapturePage(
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