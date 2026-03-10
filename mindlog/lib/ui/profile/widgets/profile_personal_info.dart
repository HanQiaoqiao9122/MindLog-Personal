import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../view_models/profile_view_model.dart';
import 'profile_section.dart';

class PersonalInfoSection extends StatelessWidget {
  final ProfileViewModel vm;
  const PersonalInfoSection({super.key, required this.vm});

  Future<void> _pickAvatar(BuildContext context) async {
  final picker = ImagePicker();
  final x = await picker.pickImage(
    source: ImageSource.gallery,
    imageQuality: 85,
  );
  if (x == null) return;

  final file = File(x.path);

  final confirm = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) {
      return SafeArea(
        child: Container(
          margin: const EdgeInsets.all(16),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Use this photo as your avatar?',
                style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: Image.file(
                  file,
                  width: 140,
                  height: 140,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context, false),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(context, true),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF2563EB),
                        foregroundColor: Colors.white,
                      ),
                      child: const Text('Use'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    },
  );

  if (confirm == true) {
    await vm.uploadAvatar(file);
    if (vm.errorMessage != null && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(vm.errorMessage!)),
      );
      vm.clearError();
    }
  }
}

  @override
  Widget build(BuildContext context) {
    final avatarProvider = _avatarProvider();

    return ProfileSection(
      child: Column(
        children: [
          GestureDetector(
            onTap: vm.isUploadingAvatar ? null : () => _pickAvatar(context),
            child: Stack(
              alignment: Alignment.bottomRight,
              children: [
                CircleAvatar(
                  radius: 48,
                  backgroundColor: const Color(0xFFDBEAFE),
                  foregroundImage: avatarProvider,
                  child: avatarProvider == null
                      ? const Icon(
                          Icons.person,
                          size: 48,
                          color: Color(0xFF2563EB),
                        )
                      : null,
                ),

                // 上传中：右下角显示 loading
                if (vm.isUploadingAvatar)
                  Container(
                    width: 30,
                    height: 30,
                    decoration: const BoxDecoration(
                      color: Color(0xFF2563EB),
                      shape: BoxShape.circle,
                    ),
                    padding: const EdgeInsets.all(7),
                    child: const CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                else
                  Container(
                    width: 30,
                    height: 30,
                    decoration: const BoxDecoration(
                      color: Color(0xFF2563EB),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.camera_alt,
                      size: 16,
                      color: Colors.white,
                    ),
                  ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          _label('NICKNAME'),
          const SizedBox(height: 8),
          _nicknameInput(),

          const SizedBox(height: 16),

          _label('EMAIL (READ ONLY)'),
          const SizedBox(height: 8),
          _input(hint: vm.email, readOnly: true),
        ],
      ),
    );
  }

  ImageProvider? _avatarProvider() {
    // ✅ 本地优先（离线也能显示）
    final local = vm.avatarLocalPath;
    if (local != null && local.isNotEmpty) {
      final f = File(local);
      if (f.existsSync()) return FileImage(f);
    }

    // ✅ 在线兜底
    final url = vm.avatarUrl;
    if (url != null && url.isNotEmpty) return NetworkImage(url);

    return null;
  }

  Widget _label(String text) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w900,
          color: Color(0xFF94A3B8),
          letterSpacing: 1.2,
        ),
      ),
    );
  }

  Widget _nicknameInput() {
    final enabled = vm.canChangeNickname;

    return TextField(
      controller: vm.nicknameController,
      readOnly: vm.isSavingNickname,
      style: const TextStyle(
        color: Color(0xFF1E293B),
        fontWeight: FontWeight.w600,
      ),
      decoration: InputDecoration(
        hintText: 'Enter your nickname',
        hintStyle: const TextStyle(
          color: Color(0xFF94A3B8),
          fontWeight: FontWeight.w600,
        ),
        filled: true,
        fillColor: const Color(0xFFF1F5F9),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),

        // ✅ 右侧 Change 按钮
        suffixIconConstraints: const BoxConstraints(minHeight: 0, minWidth: 0),
        suffixIcon: Padding(
          padding: const EdgeInsets.only(right: 8),
          child: TextButton(
            onPressed: enabled ? vm.submitNicknameChange : null,
            style: TextButton.styleFrom(
              backgroundColor:
                  enabled ? const Color(0xFF2563EB) : const Color(0xFFE2E8F0),
              foregroundColor:
                  enabled ? Colors.white : const Color(0xFF94A3B8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              textStyle: const TextStyle(
                fontWeight: FontWeight.w900,
                letterSpacing: 0.3,
              ),
            ),
            child: vm.isSavingNickname
                ? const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Text('Change'),
          ),
        ),
      ),
    );
  }

  Widget _input({
    TextEditingController? controller,
    String? hint,
    bool readOnly = false,
  }) {
    return TextField(
      controller: controller,
      readOnly: readOnly,
      style: TextStyle(
        color: readOnly ? const Color(0xFF90A1B9) : const Color(0xFF1E293B),
        fontWeight: FontWeight.w600,
      ),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(
          color: readOnly ? const Color(0xFF90A1B9) : const Color(0xFF94A3B8),
          fontWeight: FontWeight.w600,
        ),
        filled: true,
        fillColor: const Color(0xFFF1F5F9),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
    );
  }
}