import 'package:flutter/material.dart';

import '../../../data/model/user_preferences.dart';
import '../view_models/signup_onboarding_view_model.dart';
import 'signup_onboarding_insight.dart';
import 'signup_onboarding_scaffold.dart';
import 'package:go_router/go_router.dart';

class SignupOnboardingAiEmphasizePage extends StatefulWidget {
  final SignupOnboardingData data;

  const SignupOnboardingAiEmphasizePage({
    super.key,
    required this.data,
  });

  @override
  State<SignupOnboardingAiEmphasizePage> createState() =>
      _SignupOnboardingAiEmphasizePageState();
}

class _SignupOnboardingAiEmphasizePageState
    extends State<SignupOnboardingAiEmphasizePage> {
  late final SignupOnboardingViewModel viewModel;
  late List<FocusArea> _selectedAreas;

  @override
  void initState() {
    super.initState();

    viewModel = SignupOnboardingViewModel();
    viewModel.addListener(_onViewModelChanged);

    final parsed =
        widget.data.focusAreas
            .map(FocusAreaDb.fromDb)
            .whereType<FocusArea>()
            .toList();

    _selectedAreas = parsed.isEmpty ? [FocusArea.events] : parsed;
    viewModel.setFocusAreas(_selectedAreas);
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

  void _toggle(FocusArea value) {
    setState(() {
      if (_selectedAreas.contains(value)) {
        _selectedAreas.remove(value);
      } else {
        _selectedAreas.add(value);
      }

      if (_selectedAreas.isEmpty) {
        _selectedAreas = [FocusArea.events];
      }
    });

    viewModel.setFocusAreas(_selectedAreas);
  }

  Future<void> _goNext() async {
    if (_selectedAreas.isEmpty) {
      _selectedAreas = [FocusArea.events];
      viewModel.setFocusAreas(_selectedAreas);
    }

    final ok = await viewModel.saveFocusAreas();
    if (!mounted || !ok) return;

    final nextData = widget.data.copyWith(
      focusAreas: _selectedAreas.map((e) => e.db).toList(),
    );

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SignupOnboardingInsightPage(data: nextData),
      ),
    );
  }

Future<void> _skip() async {
  final ok = await viewModel.skipToTimelineAndFillDefaults(
    nickname: widget.data.nickname,
    avatarPath: widget.data.avatarPath,
    aiTone: widget.data.aiTone,
    writingStyle: widget.data.writingStyle,
    handleUnclear: widget.data.handleUnclear,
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
      step: 6,
      icon: Icons.gps_fixed,
      title: 'What to emphasize?',
      subtitle: 'Select multiple focus areas for your journal.',
      onBack: viewModel.isLoading ? null : () => Navigator.pop(context),
      onNext: viewModel.isLoading ? () {} : _goNext,
      onSkip: viewModel.isLoading ? null : _skip,
      nextEnabled: !viewModel.isLoading,
      child: Column(
        children: [
          SignupOptionCard(
            title: 'What happened',
            subtitle: 'Events and activities',
            selected: _selectedAreas.contains(FocusArea.events),
            onTap: () => _toggle(FocusArea.events),
          ),
          const SizedBox(height: 14),
          SignupOptionCard(
            title: 'How I felt',
            subtitle: 'Emotions and feelings',
            selected: _selectedAreas.contains(FocusArea.emotions),
            onTap: () => _toggle(FocusArea.emotions),
          ),
          const SizedBox(height: 14),
          SignupOptionCard(
            title: 'What I appreciated',
            subtitle: 'Gratitude and positive moments',
            selected: _selectedAreas.contains(FocusArea.gratitude),
            onTap: () => _toggle(FocusArea.gratitude),
          ),
          const SizedBox(height: 14),
          SignupOptionCard(
            title: 'What I want to do',
            subtitle: 'Actions and plans',
            selected: _selectedAreas.contains(FocusArea.tasks),
            onTap: () => _toggle(FocusArea.tasks),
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