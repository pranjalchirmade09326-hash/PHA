import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pha_flutter_app/main.dart';

void main() {
  testWidgets('PHA app renders AuthScreen and enters Ask PHA shell as Guest',
      (WidgetTester tester) async {
    await tester.pumpWidget(const PhaApp());
    await tester.pumpAndSettle();

    expect(find.text('PHA Health'), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('auth_guest_button')));
    await tester.tap(find.byKey(const Key('auth_guest_button')));
    await tester.pumpAndSettle();

    expect(find.text('PHA'), findsOneWidget);
    expect(find.text('Ask PHA'), findsOneWidget);
  });
}
