import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'routing/app_router.dart';
import 'data/services/supabase_service.dart';

import 'data/repositories/auth_repository.dart';
import 'data/repositories/diary_repository.dart';
import 'data/repositories/diary_local_data_source.dart';
import 'data/repositories/diary_remote_data_source.dart';
import 'data/repositories/diary_image_local_data_source.dart';
import 'data/repositories/diary_image_remote_data_source.dart';
import 'data/repositories/user_profile_repository.dart';
import 'data/repositories/user_preferences_repository.dart';
import 'data/repositories/insights_repository.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SupabaseService.initialize();

  runApp(
    MultiProvider(
      providers: [
        // auth repository
        Provider<IAuthRepository>(
          create: (_) => AuthRepository(),
        ),

        // diary data sources
        Provider<IDiaryLocalDataSource>(
          create: (context) => SqliteDiaryDataSource(
            context.read<IAuthRepository>(),
          ),
        ),
        Provider<IDiaryRemoteDataSource>(
          create: (_) => SupabaseDiaryDataSource(),
        ),
        Provider<IDiaryImageLocalDataSource>(
          create: (_) => SqfliteDiaryImageLocalDataSource(),
        ),

        // diary repository
        Provider<IDiaryRepository>(
          create: (context) => DiaryRepository(
            local: context.read<IDiaryLocalDataSource>(),
            remote: context.read<IDiaryRemoteDataSource>(),
            imageLocal: context.read<IDiaryImageLocalDataSource>(),
            uploader: SupabaseDiaryImageRemoteDataSource(),
          ),
        ),

        // profile repositories
        Provider<IUserProfileRepository>(
          create: (_) => UserProfileRepository(),
        ),
        Provider<IUserPreferencesRepository>(
          create: (_) => UserPreferencesRepository(),
        ),

        // insights repository
        Provider<InsightsRepository>(
          create: (_) => InsightsRepository(),
        ),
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