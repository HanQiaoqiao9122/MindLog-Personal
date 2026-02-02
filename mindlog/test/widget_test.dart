import 'package:flutter_test/flutter_test.dart';
import 'package:mindlog/main.dart';
import 'package:provider/provider.dart';
import 'package:mindlog/data/providers/diary_provider.dart';

void main() {
  testWidgets('App smoke test', (WidgetTester tester) async {
    // build our app and trigger a frame.
    // wrap with provider since main() does it
    await tester.pumpWidget(
      MultiProvider(
        providers: [ChangeNotifierProvider(create: (_) => DiaryProvider())],
        child: const MindLogApp(),
      ),
    );

    // basic check to see if it builds without crashing
    expect(find.byType(MindLogApp), findsOneWidget);
  });
}
