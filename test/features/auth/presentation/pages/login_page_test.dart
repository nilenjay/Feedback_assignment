import 'dart:async';

import 'package:feedback_flow/core/errors/app_failure.dart';
import 'package:feedback_flow/features/auth/domain/entities/authenticated_user.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../support/app_test_harness.dart';
import '../../../../support/fake_auth_repository.dart';

void main() {
  testWidgets('login screen renders correctly', (WidgetTester tester) async {
    await pumpFeedbackFlow(tester);

    expect(find.text('FeedbackFlow'), findsWidgets);
    expect(find.text('Welcome to FeedbackFlow'), findsOneWidget);
    expect(find.text('Continue with Google'), findsOneWidget);
    expect(
      find.text('Your workspace for collecting and managing user feedback.'),
      findsOneWidget,
    );
  });

  testWidgets('loading state disables the Google button', (
    WidgetTester tester,
  ) async {
    final FakeAuthRepository repository = await pumpFeedbackFlow(tester);
    final Completer<AuthenticatedUser> completer =
        Completer<AuthenticatedUser>();
    repository.onSignIn = () => completer.future;

    await tester.tap(find.byKey(const Key('google-sign-in-button')));
    await tester.pump();

    expect(find.text('Signing in...'), findsOneWidget);
    final FilledButton button = tester.widget<FilledButton>(
      find.byKey(const Key('google-sign-in-button')),
    );
    expect(button.onPressed, isNull);

    completer.complete(sampleUser);
    await tester.pumpAndSettle();

    expect(find.text('Tell us about yourself'), findsOneWidget);
  });

  testWidgets('error state displays friendly feedback', (
    WidgetTester tester,
  ) async {
    final FakeAuthRepository repository = await pumpFeedbackFlow(tester);
    repository.onSignIn = () async {
      throw const AuthFailure('Network unavailable. Check your connection.');
    };

    await tester.tap(find.byKey(const Key('google-sign-in-button')));
    await tester.pumpAndSettle();

    expect(
      find.text('Network unavailable. Check your connection.'),
      findsOneWidget,
    );
    expect(find.text('Continue with Google'), findsOneWidget);
  });

  testWidgets('authenticated users reach the feedback workflow', (
    WidgetTester tester,
  ) async {
    await pumpFeedbackFlow(tester, initialUser: sampleUser);

    expect(find.text('Tell us about yourself'), findsOneWidget);
    expect(find.text('Continue with Google'), findsNothing);
  });

  testWidgets('logout returns to the login screen', (
    WidgetTester tester,
  ) async {
    await pumpFeedbackFlow(tester, initialUser: sampleUser);

    await tester.tap(find.byKey(const Key('logout-button')));
    await tester.pumpAndSettle();

    expect(find.text('Welcome to FeedbackFlow'), findsOneWidget);
    expect(find.text('Continue with Google'), findsOneWidget);
  });

  testWidgets('cancelled sign-in keeps the login screen without an error', (
    WidgetTester tester,
  ) async {
    final FakeAuthRepository repository = await pumpFeedbackFlow(tester);
    repository.onSignIn = () async {
      throw const OperationCancelledFailure('cancelled');
    };

    await tester.tap(find.byKey(const Key('google-sign-in-button')));
    await tester.pumpAndSettle();

    expect(find.text('Welcome to FeedbackFlow'), findsOneWidget);
    expect(find.text('Continue with Google'), findsOneWidget);
    expect(find.text('Google sign-in was cancelled.'), findsNothing);
  });
}
