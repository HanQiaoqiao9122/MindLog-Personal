import 'package:flutter/material.dart';
import '../view_models/profile_view_model.dart';
import 'profile_section.dart';

class PersonalInfoSection extends StatelessWidget {
  final ProfileViewModel vm;
  const PersonalInfoSection({super.key, required this.vm});

  @override
  Widget build(BuildContext context) {
    return ProfileSection(
      child: Column(
        children: [
          Stack(
            alignment: Alignment.bottomRight,
            children: [
              CircleAvatar(
                radius: 48,
                backgroundColor: const Color(0xFFDBEAFE),

                // 有 url => 显示网络头像
                foregroundImage: (vm.avatarUrl != null && vm.avatarUrl!.isNotEmpty)
                    ? NetworkImage(vm.avatarUrl!)
                    : null,

                // 没 url => 显示你原来的 icon
                child: (vm.avatarUrl == null || vm.avatarUrl!.isEmpty)
                    ? const Icon(
                        Icons.person,
                        size: 48,
                        color: Color(0xFF2563EB),
                      )
                    : null,
              ),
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
          const SizedBox(height: 24),

          _label('NICKNAME'),
          const SizedBox(height: 8),
          _input(controller: vm.nicknameController),

          const SizedBox(height: 16),

          _label('EMAIL (READ ONLY)'),
          const SizedBox(height: 8),
          _input(hint: vm.email, readOnly: true),
        ],
      ),
    );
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