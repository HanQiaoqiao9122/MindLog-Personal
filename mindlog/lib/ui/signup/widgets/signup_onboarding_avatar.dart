import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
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
    _avatarPath = widget.data.avatarPath;
  }

  Future<void> _pickImage() async {
    final file = await _picker.pickImage(source: ImageSource.gallery);
    if (file == null) return;
    setState(() {
      _avatarPath = file.path;
    });
  }

  void _goNext() {
    final nextData = widget.data.copyWith(avatarPath: _avatarPath);

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SignupOnboardingAiTonePage(data: nextData),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SignupOnboardingScaffold(
      step: 2,
      icon: Icons.image_outlined,
      title: 'Add a profile photo',
      subtitle: 'Upload a custom avatar or keep the default.',
      onBack: () => Navigator.pop(context),
      onNext: _goNext,
      onSkip: _goNext,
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
              child: _avatarPath != null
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
              onPressed: _pickImage,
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
        ],
      ),
    );
  }
}