import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../data/repositories/auth_repository.dart';
import '../view_models/profile_view_model.dart';

import 'profile_personal_info.dart';
import 'profile_security.dart';
import 'profile_ai_preference.dart';
import 'profile_insights_settings.dart';
import '../../../data/repositories/user_profile_repository.dart';
import '../../../data/repositories/user_preferences_repository.dart';
class ProfilePage extends StatelessWidget {
  final VoidCallback onBack;

  const ProfilePage({super.key, required this.onBack});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => ProfileViewModel(
        authRepository: context.read<IAuthRepository>(),
        userProfileRepository: context.read<IUserProfileRepository>(),
        userPreferencesRepository: context.read<IUserPreferencesRepository>(),
      ),
      child: _ProfileView(onBack: onBack),
    );
  }
}

class _ProfileView extends StatelessWidget {
  final VoidCallback onBack;

  const _ProfileView({required this.onBack});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ProfileViewModel>();

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        leading: BackButton(onPressed: onBack),
        title: const Text(
          'Profile',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 20,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            /// PERSONAL INFO
            PersonalInfoSection(vm: vm),
            const SizedBox(height: 28),

            /// SECURITY
            SecuritySection(vm: vm),
            const SizedBox(height: 28),

            /// AI JOURNAL PREFERENCES
            AIPreferenceSection(vm: vm),
            const SizedBox(height: 28),

            /// INSIGHTS SETTINGS
            InsightsSettingsSection(vm: vm),
            const SizedBox(height: 40),

            /// LOG OUT BUTTON
            _LogoutButton(),
          ],
        ),
      ),
    );
  }
}

class _LogoutButton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () async {
        final authRepo = context.read<IAuthRepository>();
        await authRepo.signOut();

        if (!context.mounted) return;
        context.go('/login');
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 18),
        decoration: BoxDecoration(
          color: Colors.red.withOpacity(0.08),
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.logout,
              color: Colors.red,
            ),
            SizedBox(width: 8),
            Text(
              "Log Out",
              style: TextStyle(
                color: Colors.red,
                fontWeight: FontWeight.w800,
                fontSize: 16,
              ),
            ),
          ],
        ),
      ),
    );
  }
}