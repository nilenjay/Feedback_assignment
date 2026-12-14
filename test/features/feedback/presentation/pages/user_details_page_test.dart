import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../support/feedback_workflow_test_helpers.dart';

void main() {
  testWidgets('shows the first step, fields, and enabled export entry', (
    WidgetTester tester,
  ) async {
    await openFeedbackWorkflow(tester);

    expect(find.text('Step 1 of 3'), findsOneWidget);
    expect(find.text('Tell us about yourself'), findsOneWidget);
    expect(find.byKey(const Key('user-name-field')), findsOneWidget);
    expect(find.byKey(const Key('user-email-field')), findsOneWidget);
    expect(find.byKey(const Key('user-contact-field')), findsOneWidget);
    expect(find.text('Export CSV'), findsOneWidget);

    final ListTile export = tester.widget<ListTile>(
      find.byKey(const Key('export-button')),
    );
    expect(export.enabled, isTrue);
    expect(find.text('Coming soon'), findsNothing);
  });

  testWidgets('shows inline validation errors for missing user details', (
    WidgetTester tester,
  ) async {
    await openFeedbackWorkflow(tester);

    await tapWorkflowButton(tester, const Key('user-details-continue'));

    expect(find.text('Enter your full name.'), findsOneWidget);
    expect(find.text('Enter your email address.'), findsOneWidget);
  });

  testWidgets('validates email and optional contact formats', (
    WidgetTester tester,
  ) async {
    await openFeedbackWorkflow(tester);
    await fillUserDetails(tester, email: 'not-an-email', contact: 'call me');

    await tapWorkflowButton(tester, const Key('user-details-continue'));

    expect(find.text('Enter a valid email address.'), findsOneWidget);
    expect(
      find.text('Use digits, spaces, +, -, or parentheses.'),
      findsOneWidget,
    );
  });

  testWidgets('continues to the issue step with valid user details', (
    WidgetTester tester,
  ) async {
    await openFeedbackWorkflow(tester);
    await openDescriptionStep(tester);

    expect(find.text('Describe the issue'), findsOneWidget);
    expect(find.text('Step 2 of 3'), findsOneWidget);
  });
}
