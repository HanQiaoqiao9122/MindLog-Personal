import 'package:flutter/material.dart';

import '../../../data/model/user_preferences.dart';
import '../view_models/signup_onboarding_view_model.dart';
import 'signup_onboarding_ai_detailhandle.dart';
import 'signup_onboarding_scaffold.dart';
import 'package:go_router/go_router.dart';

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
  late final SignupOnboardingViewModel viewModel;
  WritingStyle _selected = WritingStyle.likeMyself;

  @override
  void initState() {
    super.initState();

    viewModel = SignupOnboardingViewModel();
    viewModel.addListener(_onViewModelChanged);

    _selected =
        WritingStyleDb.fromDb(widget.data.writingStyle) ??
        WritingStyle.likeMyself;
    viewModel.setWritingStyle(_selected);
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
    viewModel.setWritingStyle(_selected);

    final ok = await viewModel.saveWritingStyle();
    if (!mounted || !ok) return;

    final nextData = widget.data.copyWith(writingStyle: _selected.db);

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SignupOnboardingAiDetailHandlePage(data: nextData),
      ),
    );
  }

  Future<void> _skip() async {
  final ok = await viewModel.skipToTimelineAndFillDefaults(
    nickname: widget.data.nickname,
    avatarPath: widget.data.avatarPath,
    aiTone: widget.data.aiTone,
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
      step: 4,
      icon: Icons.auto_awesome_outlined,
      title: 'Choose writing style',
      subtitle: 'How should your journal sound?',
      onBack: viewModel.isLoading ? null : () => Navigator.pop(context),
      onNext: viewModel.isLoading ? () {} : _goNext,
      onSkip: viewModel.isLoading ? null : _skip,
      nextEnabled: !viewModel.isLoading,
      child: Column(
        children: [
          SignupOptionCard(
            title: 'Like myself',
            subtitle: 'Simple and genuine',
            selected: _selected == WritingStyle.likeMyself,
            onTap: () {
              setState(() => _selected = WritingStyle.likeMyself);
              viewModel.setWritingStyle(_selected);
            },
          ),
          const SizedBox(height: 14),
          SignupOptionCard(
            title: 'Like a better me',
            subtitle: 'Smoother and more complete',
            selected: _selected == WritingStyle.likeBetterMe,
            onTap: () {
              setState(() => _selected = WritingStyle.likeBetterMe);
              viewModel.setWritingStyle(_selected);
            },
          ),
          const SizedBox(height: 14),
          SignupOptionCard(
            title: 'Like a skilled writer',
            subtitle: 'Vivid and expressive',
            selected: _selected == WritingStyle.likeSkilledWriter,
            onTap: () {
              setState(() => _selected = WritingStyle.likeSkilledWriter);
              viewModel.setWritingStyle(_selected);
            },
          ),
          const SizedBox(height: 14),
          SignupOptionCard(
            title: 'Like a recorder',
            subtitle: 'Objective and clear',
            selected: _selected == WritingStyle.likeRecorder,
            onTap: () {
              setState(() => _selected = WritingStyle.likeRecorder);
              viewModel.setWritingStyle(_selected);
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