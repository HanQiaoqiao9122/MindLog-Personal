import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'routing/app_router.dart';
import 'data/services/supabase_service.dart';
import 'data/repositories/auth_repository.dart';
import 'data/repositories/diary_repository.dart';
import 'data/repositories/diary_local_data_source.dart';
import 'data/repositories/diary_remote_data_source.dart';
import 'data/repositories/fake_diary_repository.dart';
import 'data/repositories/user_profile_repository.dart';
import 'data/repositories/user_preferences_repository.dart';
import 'data/repositories/insights_repository.dart';
import 'data/repositories/diary_image_remote_data_source.dart';
import 'data/repositories/diary_image_local_data_source.dart';


void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SupabaseService.initialize();

  // Set this to true to use fake data for development/testing
  const bool useFakeData = false;

  runApp(
    MultiProvider(
      providers: [
        //user repository
        Provider<IAuthRepository>(create: (_) => AuthRepository()),

        // diary repository
        Provider<IDiaryLocalDataSource>(create: (_) => SqliteDiaryDataSource(),),
        Provider<IDiaryRemoteDataSource>(create: (_) => SupabaseDiaryDataSource(),),
        Provider<IDiaryImageLocalDataSource>(create: (_) => SqfliteDiaryImageLocalDataSource(),),
        Provider<IDiaryRepository>(
          create: (context) =>
              useFakeData ? FakeDiaryRepository() : DiaryRepository(
                local: context.read<IDiaryLocalDataSource>(),
                remote: context.read<IDiaryRemoteDataSource>(),
                imageLocal: context.read<IDiaryImageLocalDataSource>(),
                uploader: SupabaseDiaryImageRemoteDataSource(),
              ),
        ),

        
        // profile repository
        Provider<IUserProfileRepository>(create: (_) => UserProfileRepository()),
        Provider<IUserPreferencesRepository>(create: (_) => UserPreferencesRepository()),
        
        //insight repository
        Provider<InsightsRepository>(create: (_) => InsightsRepository(),)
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
