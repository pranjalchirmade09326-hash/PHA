import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pha_flutter_app/main.dart';

void main() {
  group('Auth Workflow (Sign In & Sign Up)', () {
    testWidgets('Sign In validates input and navigates to Ask PHA shell', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(const PhaApp());
      await tester.pumpAndSettle();

      // Attempt empty submit -> validation errors.
      await tester.ensureVisible(find.byKey(const Key('auth_submit_button')));
      await tester.tap(find.byKey(const Key('auth_submit_button')));
      await tester.pumpAndSettle();

      expect(find.text('Enter a valid email address'), findsOneWidget);
      expect(
        find.text('Password must be at least 6 characters'),
        findsOneWidget,
      );

      // Enter valid credentials and sign in.
      await tester.enterText(
        find.byKey(const Key('auth_email_field')),
        'alex@pha.health',
      );
      await tester.enterText(
        find.byKey(const Key('auth_password_field')),
        'secret123',
      );
      await tester.ensureVisible(find.byKey(const Key('auth_submit_button')));
      await tester.tap(find.byKey(const Key('auth_submit_button')));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();

      expect(find.text('Ask PHA'), findsOneWidget);
    });

    testWidgets(
      'Sign Up validates password match, routes to Onboarding, and finishes into shell',
      (WidgetTester tester) async {
        await tester.pumpWidget(const PhaApp());
        await tester.pumpAndSettle();

        // Switch to Sign Up mode.
        await tester.tap(find.text('Sign Up'));
        await tester.pumpAndSettle();

        expect(find.text('Create Account & Continue'), findsOneWidget);

        await tester.enterText(
          find.byKey(const Key('auth_name_field')),
          'Priya Sharma',
        );
        await tester.enterText(
          find.byKey(const Key('auth_email_field')),
          'priya@pha.health',
        );
        await tester.enterText(
          find.byKey(const Key('auth_password_field')),
          'health2026',
        );
        await tester.enterText(
          find.byKey(const Key('auth_confirm_password_field')),
          'mismatch',
        );

        await tester.ensureVisible(find.byKey(const Key('auth_submit_button')));
        await tester.tap(find.byKey(const Key('auth_submit_button')));
        await tester.pumpAndSettle();

        expect(find.text('Passwords do not match'), findsOneWidget);

        // Fix confirm password and submit.
        await tester.enterText(
          find.byKey(const Key('auth_confirm_password_field')),
          'health2026',
        );
        await tester.ensureVisible(find.byKey(const Key('auth_submit_button')));
        await tester.tap(find.byKey(const Key('auth_submit_button')));
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pumpAndSettle();

        // Lands in Onboarding Step 1 -> Step 2 -> Step 3 -> Finish Setup.
        expect(find.text('Step 1 of 3'), findsOneWidget);
        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();

        expect(find.text('Step 2 of 3'), findsOneWidget);
        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();

        expect(find.text('Step 3 of 3'), findsOneWidget);
        expect(find.text('Upload Past Records'), findsOneWidget);
        await tester.tap(find.text('Finish Setup'));
        await tester.pumpAndSettle();

        expect(find.text('Ask PHA'), findsOneWidget);
      },
    );
  });
}
