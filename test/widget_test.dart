// Echo ゲームの基本的なウィジェットテスト

import 'package:flutter_test/flutter_test.dart';

import 'package:echo/main.dart';

void main() {
  testWidgets('Echo app smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const EchoApp());

    // Verify that the game screen is created.
    expect(find.byType(GameScreen), findsOneWidget);
  });
}
