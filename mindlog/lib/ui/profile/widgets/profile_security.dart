import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../data/repositories/auth_repository.dart';
import '../view_models/profile_view_model.dart';
import 'profile_section.dart';

class SecuritySection extends StatefulWidget {
  final ProfileViewModel vm;
  const SecuritySection({super.key, required this.vm});

  @override
  State<SecuritySection> createState() => _SecuritySectionState();
}

class _SecuritySectionState extends State<SecuritySection>
    with TickerProviderStateMixin {
  bool _expanded = false;

  final _currentCtrl = TextEditingController();
  final _newCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();

  bool _hideCurrent = true;
  bool _hideNew = true;
  bool _hideConfirm = true;

  bool _loading = false;
  String? _error;
  String? _success;

  @override
  void dispose() {
    _currentCtrl.dispose();
    _newCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  void _open() {
    setState(() {
      _expanded = true;
      _error = null;
      _success = null;
    });
  }

  void _close() {
    setState(() {
      _expanded = false;
      _error = null;
      _success = null;
      _loading = false;
    });
    _currentCtrl.clear();
    _newCtrl.clear();
    _confirmCtrl.clear();
    FocusScope.of(context).unfocus();
  }

  Future<void> _updatePassword() async {
    setState(() {
      _error = null;
      _success = null;
    });

    final current = _currentCtrl.text.trim();
    final next = _newCtrl.text.trim();
    final confirm = _confirmCtrl.text.trim();

    if (current.isEmpty) {
      setState(() => _error = 'Please enter current password.');
      return;
    }
    if (next.length < 7) {
      setState(() => _error = 'New password must be at least 7 characters.');
      return;
    }
    if (next != confirm) {
      setState(() => _error = 'Confirm password does not match.');
      return;
    }

    final authRepo = context.read<IAuthRepository>();
    final email = authRepo.currentUser?.email ?? '';

    if (email.isEmpty) {
      setState(() => _error = 'No user email found. Please login again.');
      return;
    }

    try {
      setState(() => _loading = true);

      await authRepo.updatePassword(
        email: email,
        currentPassword: current,
        newPassword: next,
      );

      if (!mounted) return;
      setState(() {
        _loading = false;
        _success = 'Password updated successfully.';
      });

      Future.delayed(const Duration(milliseconds: 800), _close);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Failed to update password. Please check your current password.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return ProfileSection(
      title: 'Security',
      child: AnimatedSize(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeInOut,
        alignment: Alignment.topCenter,
        child: _expanded ? _expandedView() : _collapsedView(),
      ),
    );
  }

  Widget _collapsedView() {
    return InkWell(
      onTap: _open,
      borderRadius: BorderRadius.circular(18),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'CHANGE PASSWORD',
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.2,
                    ),
                  ),
                  SizedBox(height: 6),
                  Text(
                    'Update your account password',
                    style: TextStyle(
                      color: Color(0xFF94A3B8),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(
                Icons.lock_outline,
                color: Color(0xFF334155),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _expandedView() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header row: "Change Password" + Cancel
        Row(
          children: [
            const Expanded(
              child: Text(
                'Change Password',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            TextButton(
              onPressed: _loading ? null : _close,
              style: TextButton.styleFrom(
              foregroundColor: Colors.red, 
            ),
            child: const Text('Cancel'),
            ),
          ],
        ),
        const SizedBox(height: 10),

        _label('CURRENT PASSWORD'),
        const SizedBox(height: 8),
        _passwordField(
          controller: _currentCtrl,
          hint: 'Enter current password',
          obscure: _hideCurrent,
          onToggle: () => setState(() => _hideCurrent = !_hideCurrent),
        ),

        const SizedBox(height: 16),
        _label('NEW PASSWORD'),
        const SizedBox(height: 8),
        _passwordField(
          controller: _newCtrl,
          hint: 'Enter new password (8+ characters)',
          obscure: _hideNew,
          onToggle: () => setState(() => _hideNew = !_hideNew),
        ),

        const SizedBox(height: 16),
        _label('CONFIRM NEW PASSWORD'),
        const SizedBox(height: 8),
        _passwordField(
          controller: _confirmCtrl,
          hint: 'Confirm new password',
          obscure: _hideConfirm,
          onToggle: () => setState(() => _hideConfirm = !_hideConfirm),
        ),

        const SizedBox(height: 14),
        if (_error != null)
          Text(
            _error!,
            style: const TextStyle(
              color: Color(0xFFEF4444),
              fontWeight: FontWeight.w600,
            ),
          ),
        if (_success != null)
          Text(
            _success!,
            style: const TextStyle(
              color: Color(0xFF16A34A),
              fontWeight: FontWeight.w600,
            ),
          ),

        const SizedBox(height: 16),

        SizedBox(
          width: double.infinity,
          height: 52,
          child: ElevatedButton(
            onPressed: _loading ? null : _updatePassword,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2563EB),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
              elevation: 0,
            ),
            child: _loading
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text(
                    'Update Password',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
                  ),
          ),
        ),
      ],
    );
  }

  Widget _label(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w900,
        color: Color(0xFF94A3B8),
        letterSpacing: 1.2,
      ),
    );
  }

  Widget _passwordField({
    required TextEditingController controller,
    required String hint,
    required bool obscure,
    required VoidCallback onToggle,
  }) {
    return TextField(
      controller: controller,
      obscureText: obscure,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: Color(0xFF90A1B9)),
        filled: true,
        fillColor: const Color(0xFFF1F5F9),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        suffixIcon: IconButton(
          onPressed: onToggle,
          icon: Icon(
            obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
            color: const Color(0xFF94A3B8),
          ),
        ),
      ),
    );
  }
}