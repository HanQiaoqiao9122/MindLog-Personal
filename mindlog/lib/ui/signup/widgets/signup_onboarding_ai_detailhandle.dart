import 'package:flutter/material.dart';
import 'signup_onboarding_ai_emphasize.dart';
import 'signup_onboarding_scaffold.dart';

class SignupOnboardingAiDetailHandlePage extends StatefulWidget {
  final SignupOnboardingData data;

  const SignupOnboardingAiDetailHandlePage({
    super.key,
    required this.data,
  });

  @override
  State<SignupOnboardingAiDetailHandlePage> createState() =>
      _SignupOnboardingAiDetailHandlePageState();
}

class _SignupOnboardingAiDetailHandlePageState
    extends State<SignupOnboardingAiDetailHandlePage> {
  String? _selected;

  @override
  void initState() {
    super.initState();
    _selected = widget.data.handleUnclear;
  }

  void _goNext() {
    final nextData = widget.data.copyWith(handleUnclear: _selected);

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SignupOnboardingAiEmphasizePage(data: nextData),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SignupOnboardingScaffold(
      step: 5,
      icon: Icons.description_outlined,
      title: 'Handle unclear details',
      subtitle: 'How should AI fill in missing information?',
      onBack: () => Navigator.pop(context),
      onNext: _goNext,
      onSkip: _goNext,
      child: Column(
        children: [
          SignupOptionCard(
            title: 'Use only what I say',
            subtitle: 'No added details',
            selected: _selected == 'use_only_what_i_say',
            onTap: () => setState(() => _selected = 'use_only_what_i_say'),
          ),
          const SizedBox(height: 14),
          SignupOptionCard(
            title: 'Lightly fill gaps',
            subtitle: 'Stay realistic',
            selected: _selected == 'lightly_fill_gaps',
            onTap: () => setState(() => _selected = 'lightly_fill_gaps'),
          ),
          const SizedBox(height: 14),
          SignupOptionCard(
            title: 'Polish like a diary',
            subtitle: 'Allow imagination',
            selected: _selected == 'polish_like_diary',
            onTap: () => setState(() => _selected = 'polish_like_diary'),
          ),
        ],
      ),
    );
  }
}