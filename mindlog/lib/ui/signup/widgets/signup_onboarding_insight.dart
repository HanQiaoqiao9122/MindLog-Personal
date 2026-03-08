import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'signup_onboarding_scaffold.dart';

class SignupOnboardingInsightPage extends StatefulWidget {
  final SignupOnboardingData data;

  const SignupOnboardingInsightPage({
    super.key,
    required this.data,
  });

  @override
  State<SignupOnboardingInsightPage> createState() =>
      _SignupOnboardingInsightPageState();
}

class _SignupOnboardingInsightPageState
    extends State<SignupOnboardingInsightPage> {
  String? _selected;

  @override
  void initState() {
    super.initState();
    _selected = widget.data.insightDepth;
  }

  void _complete() {
    final finalData = widget.data.copyWith(insightDepth: _selected);

    debugPrint('Onboarding complete:');
    debugPrint('nickname: ${finalData.nickname}');
    debugPrint('avatarPath: ${finalData.avatarPath}');
    debugPrint('aiTone: ${finalData.aiTone}');
    debugPrint('writingStyle: ${finalData.writingStyle}');
    debugPrint('handleUnclear: ${finalData.handleUnclear}');
    debugPrint('focusAreas: ${finalData.focusAreas}');
    debugPrint('insightDepth: ${finalData.insightDepth}');

    // TODO:
    // 1. save profile + preferences into your repository
    // 2. mark onboarding complete
    context.go('/timeline');
  }

  @override
  Widget build(BuildContext context) {
    return SignupOnboardingScaffold(
      step: 7,
      icon: Icons.trending_up,
      title: 'AI insight depth',
      subtitle: 'How much analysis would you like over time?',
      onBack: () => Navigator.pop(context),
      onNext: _complete,
      onSkip: _complete,
      nextLabel: 'Complete',
      child: Column(
        children: [
          SignupOptionCard(
            title: 'Summary only',
            subtitle: 'Just emotion tags',
            selected: _selected == 'summary_only',
            onTap: () => setState(() => _selected = 'summary_only'),
          ),
          const SizedBox(height: 14),
          SignupOptionCard(
            title: 'Plus patterns',
            subtitle: 'See causes and trends',
            selected: _selected == 'plus_patterns',
            onTap: () => setState(() => _selected = 'plus_patterns'),
          ),
          const SizedBox(height: 14),
          SignupOptionCard(
            title: 'Plus suggestions',
            subtitle: 'Get action ideas',
            selected: _selected == 'plus_suggestions',
            onTap: () => setState(() => _selected = 'plus_suggestions'),
          ),
        ],
      ),
    );
  }
}