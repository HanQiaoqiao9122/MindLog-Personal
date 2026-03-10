import 'package:flutter/material.dart';

import '../../../data/model/user_preferences.dart';
import '../view_models/signup_onboarding_view_model.dart';
import 'signup_onboarding_ai_writingstyle.dart';
import 'signup_onboarding_scaffold.dart';
import 'package:go_router/go_router.dart';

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
  late final SignupOnboardingViewModel viewModel;
  AiTone _selected = AiTone.neutral;

  @override
  void initState() {
    super.initState();

    viewModel = SignupOnboardingViewModel();
    viewModel.addListener(_onViewModelChanged);

    _selected = AiToneDb.fromDb(widget.data.aiTone) ?? AiTone.neutral;
    viewModel.setAiTone(_selected);
  }

  void _onViewModelChanged() {
    final msg = viewModel.errorMessage;
    if (msg != null && msg.isNotEmpty && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg)),
      );
      viewModel.clearError();
    }

    if (mounted) setState(() {});
  }

  Future<void> _goNext() async {
    viewModel.setAiTone(_selected);

    final ok = await viewModel.saveAiTone();
    if (!mounted || !ok) return;

    final nextData = widget.data.copyWith(aiTone: _selected.db);

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SignupOnboardingAiWritingStylePage(data: nextData),
      ),
    );
  }

Future<void> _skip() async {
  final ok = await viewModel.skipToTimelineAndFillDefaults(
    nickname: widget.data.nickname,
    avatarPath: widget.data.avatarPath,
    aiTone: 'neutral',
    writingStyle: 'like myself',
    handleUnclear: 'use only what I say',
    focusAreas: const ['events'],
    insightDepth: 'summary_only',
  );

  if (!mounted || !ok) return;

  context.go('/timeline');
}

  @override
  void dispose() {
    viewModel.removeListener(_onViewModelChanged);
    viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SignupOnboardingScaffold(
      step: 3,
      icon: Icons.chat_bubble_outline,
      title: 'Choose your AI tone',
      subtitle: 'How should your journal entries feel?',
      onBack: viewModel.isLoading ? null : () => Navigator.pop(context),
      onNext: viewModel.isLoading ? () {} : _goNext,
      onSkip: viewModel.isLoading ? null : _skip,
      nextEnabled: !viewModel.isLoading,
      child: Column(
        children: [
          SignupOptionCard(
            title: 'Neutral',
            subtitle: 'Balanced and natural',
            selected: _selected == AiTone.neutral,
            onTap: () {
              setState(() => _selected = AiTone.neutral);
              viewModel.setAiTone(_selected);
            },
          ),
          const SizedBox(height: 14),
          SignupOptionCard(
            title: 'Empathetic',
            subtitle: 'Warm and understanding',
            selected: _selected == AiTone.empathetic,
            onTap: () {
              setState(() => _selected = AiTone.empathetic);
              viewModel.setAiTone(_selected);
            },
          ),
          const SizedBox(height: 14),
          SignupOptionCard(
            title: 'Analytical',
            subtitle: 'Thoughtful and structured',
            selected: _selected == AiTone.analytical,
            onTap: () {
              setState(() => _selected = AiTone.analytical);
              viewModel.setAiTone(_selected);
            },
          ),
          const SizedBox(height: 14),
          SignupOptionCard(
            title: 'Enthusiastic',
            subtitle: 'Positive and energetic',
            selected: _selected == AiTone.enthusiastic,
            onTap: () {
              setState(() => _selected = AiTone.enthusiastic);
              viewModel.setAiTone(_selected);
            },
          ),
          if (viewModel.isLoading) ...[
            const SizedBox(height: 20),
            const CircularProgressIndicator(),
          ],
        ],
      ),
    );
  }
}