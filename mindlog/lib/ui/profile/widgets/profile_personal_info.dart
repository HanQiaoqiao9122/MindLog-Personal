import 'package:flutter/material.dart';
import '../view_models/profile_view_model.dart';

class PersonalInfoSection extends StatelessWidget {
  final ProfileViewModel vm;
  const PersonalInfoSection({super.key, required this.vm});

  @override
  Widget build(BuildContext context) {
    return _card(
      child: Column(
        children: [
          Stack(
            alignment: Alignment.bottomRight,
            children: [
              CircleAvatar(
                radius: 48,
                backgroundColor: Colors.blue.shade100,
                child: const Icon(Icons.person,
                    size: 48, color: Colors.blue),
              ),
              Container(
                width: 28,
                height: 28,
                decoration: const BoxDecoration(
                  color: Color(0xFF2563EB),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.camera_alt,
                    size: 14, color: Colors.white),
              )
            ],
          ),
          const SizedBox(height: 24),

          _label("NICKNAME"),
          const SizedBox(height: 8),
          _input(vm.nicknameController),

          const SizedBox(height: 16),

          _label("EMAIL (READ ONLY)"),
          const SizedBox(height: 8),
          _input(null, hint: vm.email, readOnly: true),
        ],
      ),
    );
  }

  Widget _card({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(24),

      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04), 
                blurRadius: 12, 
                offset: const Offset(0, 4), 
              ),
              ],
      ),
      child: child,
    );
  }

  Widget _label(String text) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.2,
          color: Color(0xFF94A3B8),
        ),
      ),
    );
  }

  Widget _input(TextEditingController? controller,
      {String? hint, bool readOnly = false}) {
    return TextField(
      controller: controller,
      readOnly: readOnly,
      decoration: InputDecoration(
        hintText: hint,
        filled: true,
        fillColor: const Color(0xFFF1F5F9),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}