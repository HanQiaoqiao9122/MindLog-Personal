import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:provider/provider.dart';
import 'routing/app_router.dart';
import 'data/providers/diary_provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: 'https://dcqxyjhfghzqxgzdqvip.supabase.co',
    anonKey: 'sb_publishable_-ASvUJnGF5-6Tz8Uc86XiA_8fZFYYoM',
  );

  runApp(
    MultiProvider(
      providers: [ChangeNotifierProvider(create: (_) => DiaryProvider())],
      child: const MindLogApp(),
    ),
  );
}

class MindLogApp extends StatelessWidget {
  const MindLogApp({super.key});

  // instead of using app_state.dart, we use router
  // which is clearer and more maintainable
  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      title: 'MindLog',
      routerConfig: AppRouter.router,
    );
  }
}
