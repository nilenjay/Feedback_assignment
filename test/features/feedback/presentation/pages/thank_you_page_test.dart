import 'package:feedback_flow/app/router/app_routes.dart';
import 'package:feedback_flow/features/feedback/presentation/bloc/feedback_draft_bloc.dart';
import 'package:feedback_flow/features/feedback/presentation/pages/user_details_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../../../support/feedback_workflow_test_helpers.dart';

void main() {
  testWidgets('shows saved confirmation and resets on start new feedback', (
    WidgetTester tester,
  ) async {
    await openFeedbackWorkflow(tester);
    await openMediaStep(tester);
    await tapWorkflowButton(tester, const Key('media-submit-button'));

    expect(find.byKey(const Key('thank-you-page')), findsOneWidget);
    expect(find.text('Thank you!'), findsOneWidget);
    expect(
      find.text('Your feedback was saved on this device.'),
      findsOneWidget,
    );
    expect(find.text('Saved locally'), findsOneWidget);
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);
    expect(find.byKey(const Key('new-feedback-button')), findsOneWidget);

    await tester.tap(find.byKey(const Key('new-feedback-button')));
    await tester.pumpAndSettle();

    expect(find.text('Tell us about yourself'), findsOneWidget);
    final FeedbackDraftBloc bloc = tester
        .element(find.text('Tell us about yourself'))
        .read<FeedbackDraftBloc>();
    expect(bloc.state.draft.userName, isEmpty);
  });

  testWidgets('redirects direct access back to the feedback workflow', (
    WidgetTester tester,
  ) async {
    await openFeedbackWorkflow(tester);

    tester.element(find.byType(UserDetailsPage)).go(AppRoutes.feedbackThankYou);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('thank-you-page')), findsNothing);
    expect(find.text('Tell us about yourself'), findsOneWidget);

    final FeedbackDraftBloc bloc = tester
        .element(find.text('Tell us about yourself'))
        .read<FeedbackDraftBloc>();
    expect(bloc.state.isSubmissionSuccess, isFalse);
  });

  testWidgets('returns to the feedback form automatically after success', (
    WidgetTester tester,
  ) async {
    await openFeedbackWorkflow(tester);
    await openMediaStep(tester);
    await tapWorkflowButton(tester, const Key('media-submit-button'));

    expect(find.byKey(const Key('thank-you-page')), findsOneWidget);

    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('thank-you-page')), findsNothing);
    expect(find.text('Tell us about yourself'), findsOneWidget);

    final FeedbackDraftBloc bloc = tester
        .element(find.text('Tell us about yourself'))
        .read<FeedbackDraftBloc>();
    expect(bloc.state.draft.userName, isEmpty);
  });
}
