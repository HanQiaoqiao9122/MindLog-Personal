import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindlog/main.dart';
import 'package:provider/provider.dart';
import 'package:mindlog/data/repositories/auth_repository.dart';
import 'package:mindlog/data/repositories/diary_repository.dart';
import 'package:mindlog/data/model/diary_entry.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class MockAuthRepository implements IAuthRepository {
  @override
  Stream<AuthState> get authStateChanges => const Stream.empty();
  @override
  User? get currentUser => null;
  @override
  Future<AuthResponse> signIn(String email, String password) async =>
      AuthResponse();
  @override
  Future<void> signOut() async {}
}

class MockDiaryRepository implements IDiaryRepository {
  final ValueNotifier<List<DiaryEntry>> _notifier = ValueNotifier([]);
  @override
  ValueNotifier<List<DiaryEntry>> get entriesNotifier => _notifier;
  @override
  Future<List<DiaryEntry>> fetchEntries() async => [];
  @override
  Future<DiaryEntry> saveEntry(String content) async =>
      DiaryEntry(id: '1', content: content, createdAt: DateTime.now());
  @override
  Future<void> syncData() async {}
}

void main() {
  testWidgets('App smoke test', (WidgetTester tester) async {
    // build our app and trigger a frame.
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<IAuthRepository>(create: (_) => MockAuthRepository()),
          Provider<IDiaryRepository>(create: (_) => MockDiaryRepository()),
        ],
        child: const MindLogApp(),
      ),
    );

    // basic check to see if it builds without crashing
    expect(find.byType(MindLogApp), findsOneWidget);
  });
}
