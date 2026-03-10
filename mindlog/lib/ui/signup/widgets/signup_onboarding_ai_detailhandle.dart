import 'package:flutter/material.dart';

import '../../../data/model/user_preferences.dart';
import '../view_models/signup_onboarding_view_model.dart';
import 'signup_onboarding_ai_emphasize.dart';
import 'signup_onboarding_scaffold.dart';
import 'package:go_router/go_router.dart';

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
  late final SignupOnboardingViewModel viewModel;
  HandleUnclear _selected = HandleUnclear.useOnlyWhatISay;

  @override
  void initState() {
    super.initState();

    viewModel = SignupOnboardingViewModel();
    viewModel.addListener(_onViewModelChanged);

    _selected =
        HandleUnclearDb.fromDb(widget.data.handleUnclear) ??
        HandleUnclear.useOnlyWhatISay;
    viewModel.setHandleUnclear(_selected);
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
    viewModel.setHandleUnclear(_selected);

    final ok = await viewModel.saveHandleUnclear();
    if (!mounted || !ok) return;

    final nextData = widget.data.copyWith(handleUnclear: _selected.db);

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SignupOnboardingAiEmphasizePage(data: nextData),
      ),
    );
  }

Future<void> _skip() async {
  final ok = await viewModel.skipToTimelineAndFillDefaults(
    nickname: widget.data.nickname,
    avatarPath: widget.data.avatarPath,
    aiTone: widget.data.aiTone,
    writingStyle: widget.data.writingStyle,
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
      step: 5,
      icon: Icons.description_outlined,
      title: 'Handle unclear details',
      subtitle: 'How should AI fill in missing information?',
      onBack: viewModel.isLoading ? null : () => Navigator.pop(context),
      onNext: viewModel.isLoading ? () {} : _goNext,
      onSkip: viewModel.isLoading ? null : _skip,
      nextEnabled: !viewModel.isLoading,
      child: Column(
        children: [
          SignupOptionCard(
            title: 'Use only what I say',
            subtitle: 'No added details',
            selected: _selected == HandleUnclear.useOnlyWhatISay,
            onTap: () {
              setState(() => _selected = HandleUnclear.useOnlyWhatISay);
              viewModel.setHandleUnclear(_selected);
            },
          ),
          const SizedBox(height: 14),
          SignupOptionCard(
            title: 'Lightly fill gaps',
            subtitle: 'Stay realistic',
            selected: _selected == HandleUnclear.lightlyFillGaps,
            onTap: () {
              setState(() => _selected = HandleUnclear.lightlyFillGaps);
              viewModel.setHandleUnclear(_selected);
            },
          ),
          const SizedBox(height: 14),
          SignupOptionCard(
            title: 'Polish like a diary',
            subtitle: 'Allow imagination',
            selected: _selected == HandleUnclear.polishLikeDiary,
            onTap: () {
              setState(() => _selected = HandleUnclear.polishLikeDiary);
              viewModel.setHandleUnclear(_selected);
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