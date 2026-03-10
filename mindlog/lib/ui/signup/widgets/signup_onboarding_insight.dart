import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../data/model/user_preferences.dart';
import '../view_models/signup_onboarding_view_model.dart';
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
  late final SignupOnboardingViewModel viewModel;
  InsightDepth _selected = InsightDepth.summaryOnly;

  @override
  void initState() {
    super.initState();

    viewModel = SignupOnboardingViewModel();
    viewModel.addListener(_onViewModelChanged);

    _selected =
        InsightDepthDb.fromDb(widget.data.insightDepth) ??
        InsightDepth.summaryOnly;

    viewModel.setInsightDepth(_selected);
  }

  void _onViewModelChanged() {
    final msg = viewModel.errorMessage;
    if (msg != null && msg.isNotEmpty && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg)),
      );
      viewModel.clearError();
    }

    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _complete() async {
    viewModel.setInsightDepth(_selected);

    final ok = await viewModel.saveInsightDepth();
    if (!mounted || !ok) return;

    final finalData = widget.data.copyWith(
      insightDepth: _selected.db,
    );

    context.go('/timeline', extra: finalData);
  }

Future<void> _skip() async {
  final ok = await viewModel.skipToTimelineAndFillDefaults(
    nickname: widget.data.nickname,
    avatarPath: widget.data.avatarPath,
    aiTone: widget.data.aiTone,
    writingStyle: widget.data.writingStyle,
    handleUnclear: widget.data.handleUnclear,
    focusAreas: widget.data.focusAreas,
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
      step: 7,
      icon: Icons.trending_up,
      title: 'AI insight depth',
      subtitle: 'How much analysis would you like over time?',
      onBack: viewModel.isLoading ? null : () => Navigator.pop(context),
      onNext: viewModel.isLoading ? () {} : _complete,
      onSkip: viewModel.isLoading ? null : _skip,
      nextLabel: viewModel.isLoading ? 'Saving...' : 'Complete',
      nextEnabled: !viewModel.isLoading,
      child: Column(
        children: [
          SignupOptionCard(
            title: 'Summary only',
            subtitle: 'Just emotion tags',
            selected: _selected == InsightDepth.summaryOnly,
            onTap: () {
              setState(() => _selected = InsightDepth.summaryOnly);
              viewModel.setInsightDepth(_selected);
            },
          ),
          const SizedBox(height: 14),
          SignupOptionCard(
            title: 'Plus patterns',
            subtitle: 'See causes and trends',
            selected: _selected == InsightDepth.plusPatterns,
            onTap: () {
              setState(() => _selected = InsightDepth.plusPatterns);
              viewModel.setInsightDepth(_selected);
            },
          ),
          const SizedBox(height: 14),
          SignupOptionCard(
            title: 'Plus suggestions',
            subtitle: 'Get action ideas',
            selected: _selected == InsightDepth.plusSuggestions,
            onTap: () {
              setState(() => _selected = InsightDepth.plusSuggestions);
              viewModel.setInsightDepth(_selected);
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