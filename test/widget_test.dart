// Basic widget test for Hiragana app

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:hiragana/main.dart';

void main() {
  testWidgets('App loads successfully', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(
      const ProviderScope(
        child: HiraganaApp(),
      ),
    );

    // Verify that the app loads with the home screen
    expect(find.text('Hiragana'), findsOneWidget);
  });
}
