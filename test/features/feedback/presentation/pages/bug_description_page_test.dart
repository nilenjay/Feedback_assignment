import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../support/feedback_workflow_test_helpers.dart';

void main() {
  testWidgets('requires a description of at least ten characters', (
    WidgetTester tester,
  ) async {
    await openFeedbackWorkflow(tester);
    await openDescriptionStep(tester);

    await tapWorkflowButton(tester, const Key('description-continue'));
    expect(find.text('Tell us what happened.'), findsOneWidget);

    await fillDescription(tester, description: 'Too short');
    await tapWorkflowButton(tester, const Key('description-continue'));
    expect(find.text('Add at least 10 characters.'), findsOneWidget);
  });

  testWidgets('continues to media with a valid description', (
    WidgetTester tester,
  ) async {
    await openFeedbackWorkflow(tester);
    await openMediaStep(tester);

    expect(find.text('Add supporting media'), findsOneWidget);
    expect(find.text('Step 3 of 3'), findsOneWidget);
  });
}
