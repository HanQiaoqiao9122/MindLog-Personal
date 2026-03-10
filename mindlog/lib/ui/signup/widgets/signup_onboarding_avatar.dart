import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../view_models/signup_onboarding_view_model.dart';
import 'signup_onboarding_ai_tone.dart';
import 'signup_onboarding_scaffold.dart';
import 'package:go_router/go_router.dart';

class SignupOnboardingAvatarPage extends StatefulWidget {
  final SignupOnboardingData data;

  const SignupOnboardingAvatarPage({
    super.key,
    required this.data,
  });

  @override
  State<SignupOnboardingAvatarPage> createState() =>
      _SignupOnboardingAvatarPageState();
}

class _SignupOnboardingAvatarPageState
    extends State<SignupOnboardingAvatarPage> {
  final ImagePicker _picker = ImagePicker();

  late final SignupOnboardingViewModel viewModel;
  String? _avatarPath;

  @override
  void initState() {
    super.initState();

    viewModel = SignupOnboardingViewModel();
    viewModel.addListener(_onViewModelChanged);

    _avatarPath = widget.data.avatarPath ?? viewModel.avatarPath;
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

  Future<void> _pickImage() async {
    if (viewModel.isLoading) return;

    final file = await _picker.pickImage(source: ImageSource.gallery);
    if (file == null) return;

    setState(() {
      _avatarPath = file.path;
    });

    viewModel.setAvatarPath(file.path);
  }

  Future<void> _goNext() async {
    viewModel.setAvatarPath(_avatarPath);

    final ok = await viewModel.saveAvatar();
    if (!mounted || !ok) return;

    final nextData = widget.data.copyWith(avatarPath: _avatarPath);

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SignupOnboardingAiTonePage(data: nextData),
      ),
    );
  }

Future<void> _skip() async {
  final ok = await viewModel.skipToTimelineAndFillDefaults(
    nickname: widget.data.nickname,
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
  void dispose() {
    viewModel.removeListener(_onViewModelChanged);
    viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SignupOnboardingScaffold(
      step: 2,
      icon: Icons.image_outlined,
      title: 'Add a profile photo',
      subtitle: 'Upload a custom avatar or keep the default.',
      onBack: viewModel.isLoading ? null : () => Navigator.pop(context),
      onNext: viewModel.isLoading ? () {} : _goNext,
      onSkip: viewModel.isLoading ? null : _skip,
      nextEnabled: !viewModel.isLoading,
      child: Column(
        children: [
          Container(
            width: 170,
            height: 170,
            decoration: BoxDecoration(
              color: const Color(0xFFDCEAFE),
              shape: BoxShape.circle,
              boxShadow: const [
                BoxShadow(
                  color: Color(0x11000000),
                  blurRadius: 18,
                  offset: Offset(0, 8),
                ),
              ],
            ),
            child: ClipOval(
              child: _avatarPath != null && _avatarPath!.isNotEmpty
                  ? Image.file(
                      File(_avatarPath!),
                      fit: BoxFit.cover,
                    )
                  : const Icon(
                      Icons.person,
                      size: 90,
                      color: Color(0xFF2563EB),
                    ),
            ),
          ),
          const SizedBox(height: 22),
          SizedBox(
            width: 190,
            height: 56,
            child: OutlinedButton(
              onPressed: viewModel.isLoading ? null : _pickImage,
              style: OutlinedButton.styleFrom(
                backgroundColor: Colors.white,
                side: const BorderSide(color: Color(0xFFE2E8F0)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
              child: const Text(
                'Choose Photo',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF334155),
                ),
              ),
            ),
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