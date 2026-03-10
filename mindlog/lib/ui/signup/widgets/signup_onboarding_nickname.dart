import 'package:flutter/material.dart';

import '../view_models/signup_onboarding_view_model.dart';
import 'signup_onboarding_avatar.dart';
import 'signup_onboarding_scaffold.dart';
import 'package:go_router/go_router.dart';

class SignupOnboardingNicknamePage extends StatefulWidget {
  final SignupOnboardingData data;

  const SignupOnboardingNicknamePage({
    super.key,
    this.data = const SignupOnboardingData(),
  });

  @override
  State<SignupOnboardingNicknamePage> createState() =>
      _SignupOnboardingNicknamePageState();
}

class _SignupOnboardingNicknamePageState
    extends State<SignupOnboardingNicknamePage> {
  late final SignupOnboardingViewModel viewModel;
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();

    viewModel = SignupOnboardingViewModel();
    viewModel.addListener(_onViewModelChanged);

    final initialNickname = widget.data.nickname ?? viewModel.nickname ?? '';
    _controller = TextEditingController(text: initialNickname);
  }

  void _onViewModelChanged() {
    final msg = viewModel.errorMessage;
    if (msg != null && msg.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg)),
      );
      viewModel.clearError();
    }

    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    viewModel.removeListener(_onViewModelChanged);
    viewModel.dispose();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _goNext() async {
    final nickname = _controller.text.trim();

    viewModel.setNickname(nickname);

    final ok = await viewModel.saveNickname();
    if (!mounted || !ok) return;

    final nextData = widget.data.copyWith(
      nickname: nickname.isEmpty ? null : nickname,
    );

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SignupOnboardingAvatarPage(data: nextData),
      ),
    );
  }

  Future<void> _skip() async {
  final ok = await viewModel.skipToTimelineAndFillDefaults(
    nickname: 'User',
    avatarPath: null,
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
  Widget build(BuildContext context) {
    return SignupOnboardingScaffold(
      step: 1,
      icon: Icons.person_outline,
      title: 'What should we call you?',
      subtitle: 'This will personalize your journal experience.',
      showBack: false,
      onNext: viewModel.isLoading ? () {} : _goNext,
      onSkip: viewModel.isLoading ? null : _skip,
      nextEnabled: !viewModel.isLoading,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'NICKNAME',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.2,
              color: Color(0xFF94A3B8),
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _controller,
            enabled: !viewModel.isLoading,
            decoration: InputDecoration(
              hintText: 'Enter your nickname',
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 18,
                vertical: 18,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(18),
                borderSide: const BorderSide(color: Color(0xFFBFDBFE)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(18),
                borderSide: const BorderSide(
                  color: Color(0xFF2563EB),
                  width: 2,
                ),
              ),
            ),
          ),
          if (viewModel.isLoading) ...[
            const SizedBox(height: 16),
            const Center(child: CircularProgressIndicator()),
          ],
        ],
      ),
    );
  }
}