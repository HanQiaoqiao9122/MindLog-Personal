import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../view_models/signup_onboarding_view_model.dart';
import 'signup_onboarding_ai_tone.dart';
import 'signup_onboarding_scaffold.dart';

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
  String? _avatarPath;

  @override
  void initState() {
    super.initState();

    final vm = context.read<SignupOnboardingViewModel>();
    _avatarPath = widget.data.avatarPath ?? vm.avatarPath;
  }

  Future<void> _pickImage() async {
    final vm = context.read<SignupOnboardingViewModel>();
    if (vm.isLoading) return;

    final file = await _picker.pickImage(source: ImageSource.gallery);
    if (file == null) return;

    setState(() {
      _avatarPath = file.path;
    });

    vm.setAvatarPath(file.path);
  }

  Future<void> _goNext() async {
    final vm = context.read<SignupOnboardingViewModel>();

    vm.setAvatarPath(_avatarPath);

    final ok = await vm.saveAvatar();
    if (!mounted) return;

    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(vm.errorMessage ?? 'Failed to save avatar.'),
        ),
      );
      return;
    }

    final nextData = widget.data.copyWith(avatarPath: _avatarPath);

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SignupOnboardingAiTonePage(data: nextData),
      ),
    );
  }

  void _skip() {
    final vm = context.read<SignupOnboardingViewModel>();
    vm.setAvatarPath(null);

    final nextData = widget.data.copyWith(avatarPath: null);

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SignupOnboardingAiTonePage(data: nextData),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<SignupOnboardingViewModel>();

    return SignupOnboardingScaffold(
      step: 2,
      icon: Icons.image_outlined,
      title: 'Add a profile photo',
      subtitle: 'Upload a custom avatar or keep the default.',
      onBack: vm.isLoading ? null : () => Navigator.pop(context),
      onNext: vm.isLoading ? () {} : _goNext,
      onSkip: vm.isLoading ? null : _skip,
      nextEnabled: !vm.isLoading,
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
              onPressed: vm.isLoading ? null : _pickImage,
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
          if (vm.isLoading) ...[
            const SizedBox(height: 20),
            const CircularProgressIndicator(),
          ],
        ],
      ),
    );
  }
}