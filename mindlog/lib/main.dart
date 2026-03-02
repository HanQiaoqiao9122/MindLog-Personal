import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'routing/app_router.dart';
import 'data/repositories/diary_repository.dart';
import 'data/repositories/auth_repository.dart';
import 'data/services/supabase_service.dart';
import 'data/repositories/fake_diary_repository.dart';
import 'data/repositories/user_profile_repository.dart';
import 'data/repositories/user_preferences_repository.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SupabaseService.initialize();

  // Set this to true to use fake data for development/testing
  const bool useFakeData = true;

  runApp(
    MultiProvider(
      providers: [
        Provider<IAuthRepository>(create: (_) => AuthRepository()),
        Provider<IDiaryRepository>(
          create: (_) =>
              useFakeData ? FakeDiaryRepository() : DiaryRepository(),
        ),
        Provider<IUserProfileRepository>(create: (_) => UserProfileRepository()),
        Provider<IUserPreferencesRepository>(create: (_) => UserPreferencesRepository()),
      ],
      child: const MindLogApp(),
    ),
  );
}

class MindLogApp extends StatelessWidget {
  const MindLogApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      title: 'MindLog',
      routerConfig: AppRouter.router,
    );
  }
}
