import 'package:flutter/material.dart';
import '../view_models/profile_view_model.dart';

class SecuritySection extends StatelessWidget {
  final ProfileViewModel vm;
  const SecuritySection({super.key, required this.vm});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle("SECURITY"),
        const SizedBox(height: 12),
        _card(
          child: ListTile(
            title: const Text(
              "CHANGE PASSWORD",
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
            subtitle: const Text("Update your account password"),
            trailing: const Icon(Icons.lock_outline),
            onTap: vm.changePassword,
          ),
        ),
      ],
    );
  }

  Widget _sectionTitle(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontWeight: FontWeight.w800,
        letterSpacing: 1.2,
        color: Color(0xFF64748B),
      ),
    );
  }

  Widget _card({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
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
}