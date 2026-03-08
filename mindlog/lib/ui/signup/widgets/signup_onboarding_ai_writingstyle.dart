import 'package:flutter/material.dart';
import 'signup_onboarding_ai_detailhandle.dart';
import 'signup_onboarding_scaffold.dart';

class SignupOnboardingAiWritingStylePage extends StatefulWidget {
  final SignupOnboardingData data;

  const SignupOnboardingAiWritingStylePage({
    super.key,
    required this.data,
  });

  @override
  State<SignupOnboardingAiWritingStylePage> createState() =>
      _SignupOnboardingAiWritingStylePageState();
}

class _SignupOnboardingAiWritingStylePageState
    extends State<SignupOnboardingAiWritingStylePage> {
  String? _selected;

  @override
  void initState() {
    super.initState();
    _selected = widget.data.writingStyle;
  }

  void _goNext() {
    final nextData = widget.data.copyWith(writingStyle: _selected);

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SignupOnboardingAiDetailHandlePage(data: nextData),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SignupOnboardingScaffold(
      step: 4,
      icon: Icons.auto_awesome_outlined,
      title: 'Choose writing style',
      subtitle: 'How should your journal sound?',
      onBack: () => Navigator.pop(context),
      onNext: _goNext,
      onSkip: _goNext,
      child: Column(
        children: [
          SignupOptionCard(
            title: 'Like myself',
            subtitle: 'Simple and genuine',
            selected: _selected == 'like_myself',
            onTap: () => setState(() => _selected = 'like_myself'),
          ),
          const SizedBox(height: 14),
          SignupOptionCard(
            title: 'Like a better me',
            subtitle: 'Smoother and more complete',
            selected: _selected == 'like_better_me',
            onTap: () => setState(() => _selected = 'like_better_me'),
          ),
          const SizedBox(height: 14),
          SignupOptionCard(
            title: 'Like a skilled writer',
            subtitle: 'Vivid and expressive',
            selected: _selected == 'like_skilled_writer',
            onTap: () => setState(() => _selected = 'like_skilled_writer'),
          ),
          const SizedBox(height: 14),
          SignupOptionCard(
            title: 'Like a recorder',
            subtitle: 'Objective and clear',
            selected: _selected == 'like_recorder',
            onTap: () => setState(() => _selected = 'like_recorder'),
          ),
        ],
      ),
    );
  }
}