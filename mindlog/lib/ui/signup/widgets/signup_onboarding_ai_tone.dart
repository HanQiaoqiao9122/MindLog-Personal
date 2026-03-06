import 'package:flutter/material.dart';
import 'signup_onboarding_ai_writingstyle.dart';
import 'signup_onboarding_scaffold.dart';

class SignupOnboardingAiTonePage extends StatefulWidget {
  final SignupOnboardingData data;

  const SignupOnboardingAiTonePage({
    super.key,
    required this.data,
  });

  @override
  State<SignupOnboardingAiTonePage> createState() =>
      _SignupOnboardingAiTonePageState();
}

class _SignupOnboardingAiTonePageState
    extends State<SignupOnboardingAiTonePage> {
  String? _selected;

  @override
  void initState() {
    super.initState();
    _selected = widget.data.aiTone;
  }

  void _goNext() {
    final nextData = widget.data.copyWith(aiTone: _selected);

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SignupOnboardingAiWritingStylePage(data: nextData),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SignupOnboardingScaffold(
      step: 3,
      icon: Icons.chat_bubble_outline,
      title: 'Choose your AI tone',
      subtitle: 'How should your journal entries feel?',
      onBack: () => Navigator.pop(context),
      onNext: _goNext,
      onSkip: _goNext,
      child: Column(
        children: [
          SignupOptionCard(
            title: 'Gentle & soothing',
            subtitle: 'Warm and comforting',
            selected: _selected == 'gentle_soothing',
            onTap: () => setState(() => _selected = 'gentle_soothing'),
          ),
          const SizedBox(height: 14),
          SignupOptionCard(
            title: 'Calm & restrained',
            subtitle: 'Balanced and thoughtful',
            selected: _selected == 'calm_restrained',
            onTap: () => setState(() => _selected = 'calm_restrained'),
          ),
          const SizedBox(height: 14),
          SignupOptionCard(
            title: 'Light & humorous',
            subtitle: 'Uplifting and playful',
            selected: _selected == 'light_humorous',
            onTap: () => setState(() => _selected = 'light_humorous'),
          ),
          const SizedBox(height: 14),
          SignupOptionCard(
            title: 'Neutral & natural',
            subtitle: 'Clear and objective',
            selected: _selected == 'neutral_natural',
            onTap: () => setState(() => _selected = 'neutral_natural'),
          ),
        ],
      ),
    );
  }
}