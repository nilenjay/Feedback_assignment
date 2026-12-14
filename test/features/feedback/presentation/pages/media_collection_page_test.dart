import 'dart:async';

import 'package:feedback_flow/core/errors/app_failure.dart';
import 'package:feedback_flow/features/feedback/domain/entities/feedback_attachment.dart';
import 'package:feedback_flow/features/feedback/domain/entities/feedback_owner.dart';
import 'package:feedback_flow/features/feedback/domain/entities/saved_feedback.dart';
import 'package:feedback_flow/features/feedback/presentation/bloc/feedback_draft_bloc.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../support/app_test_harness.dart';
import '../../../../support/fake_auth_repository.dart';
import '../../../../support/fake_feedback_services.dart';
import '../../../../support/feedback_workflow_test_helpers.dart';

void main() {
  testWidgets('shows an empty state and device information', (
    WidgetTester tester,
  ) async {
    await openFeedbackWorkflow(tester);
    await openMediaStep(tester);

    expect(find.text('No attachments yet'), findsOneWidget);
    expect(find.text(sampleDeviceDescription), findsOneWidget);
    expect(find.text('0/5'), findsOneWidget);
  });

  testWidgets('adds photos, shows previews, and removes attachments', (
    WidgetTester tester,
  ) async {
    await openFeedbackWorkflow(tester);
    await openMediaStep(tester);

    await tester.ensureVisible(find.byKey(const Key('media-add-button')));
    await tester.tap(find.byKey(const Key('media-add-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('attachment-pick-images')));
    await tester.pumpAndSettle();

    expect(find.text('screenshot.png'), findsOneWidget);
    expect(find.text('console.png'), findsOneWidget);
    expect(find.text('2/5'), findsOneWidget);

    await tester.tap(
      find.byKey(Key('attachment-remove-${sampleImageAttachment.id}')),
    );
    await tester.pumpAndSettle();

    expect(find.text('screenshot.png'), findsNothing);
    expect(find.text('console.png'), findsOneWidget);
    expect(find.text('1/5'), findsOneWidget);
  });

  testWidgets('prevents duplicate attachment selections', (
    WidgetTester tester,
  ) async {
    final FakeFeedbackMediaPicker picker = FakeFeedbackMediaPicker()
      ..images = <FeedbackAttachment>[
        sampleImageAttachment,
        sampleImageAttachment,
      ];
    await openFeedbackWorkflow(tester, mediaPicker: picker);
    await openMediaStep(tester);

    await tester.ensureVisible(find.byKey(const Key('media-add-button')));
    await tester.tap(find.byKey(const Key('media-add-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('attachment-pick-images')));
    await tester.pumpAndSettle();

    expect(find.text('screenshot.png'), findsOneWidget);
    expect(find.text('1 duplicate file was skipped.'), findsOneWidget);
    expect(find.text('1/5'), findsOneWidget);
  });

  testWidgets('adds a video attachment', (WidgetTester tester) async {
    await openFeedbackWorkflow(tester);
    await openMediaStep(tester);

    await tester.ensureVisible(find.byKey(const Key('media-add-button')));
    await tester.tap(find.byKey(const Key('media-add-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('attachment-pick-video')));
    await tester.pumpAndSettle();

    expect(find.text('repro.mp4'), findsOneWidget);
    expect(find.text('Video'), findsOneWidget);
  });

  testWidgets('enforces the attachment limit in the interface', (
    WidgetTester tester,
  ) async {
    final FakeFeedbackMediaPicker picker = FakeFeedbackMediaPicker()
      ..images = List<FeedbackAttachment>.generate(
        5,
        (int index) => FeedbackAttachment(
          id: 'image:$index',
          path: '/tmp/$index.png',
          name: '$index.png',
          type: FeedbackAttachmentType.image,
        ),
      );
    await openFeedbackWorkflow(tester, mediaPicker: picker);
    await openMediaStep(tester);

    await tester.ensureVisible(find.byKey(const Key('media-add-button')));
    await tester.tap(find.byKey(const Key('media-add-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('attachment-pick-images')));
    await tester.pumpAndSettle();

    final OutlinedButton addButton = tester.widget<OutlinedButton>(
      find.byKey(const Key('media-add-button')),
    );
    expect(addButton.onPressed, isNull);
    expect(find.text('Attachment limit reached'), findsOneWidget);
    expect(find.text('5/5'), findsOneWidget);
  });

  testWidgets('surfaces media picker failures inline', (
    WidgetTester tester,
  ) async {
    final FakeFeedbackMediaPicker picker = FakeFeedbackMediaPicker()
      ..onPickImages = (int limit) async {
        throw const MediaFailure('Photo access was denied.');
      };
    await openFeedbackWorkflow(tester, mediaPicker: picker);
    await openMediaStep(tester);

    await tester.ensureVisible(find.byKey(const Key('media-add-button')));
    await tester.tap(find.byKey(const Key('media-add-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('attachment-pick-images')));
    await tester.pumpAndSettle();

    expect(find.text('Photo access was denied.'), findsOneWidget);
  });

  testWidgets('saves the feedback and navigates to the thank you page', (
    WidgetTester tester,
  ) async {
    final FeedbackFlowTestHarness harness = await openFeedbackWorkflow(tester);
    await openMediaStep(tester);

    await tester.ensureVisible(find.byKey(const Key('media-submit-button')));
    await tester.tap(find.byKey(const Key('media-submit-button')));
    await tester.pumpAndSettle();

    expect(find.text('Thank you!'), findsOneWidget);
    expect(
      find.text('Your feedback was saved on this device.'),
      findsOneWidget,
    );
    expect(harness.feedbackRepository.saveCalls, 1);
    expect(harness.feedbackRepository.lastSavedFeedback, isNotNull);
    expect(
      harness.feedbackRepository.lastSavedFeedback!.ownerUid,
      sampleUser.id,
    );
    expect(
      harness.feedbackRepository.lastSavedFeedback!.description,
      validDescription,
    );

    await tester.tap(find.byKey(const Key('new-feedback-button')));
    await tester.pumpAndSettle();
  });

  testWidgets('shows a save failure and allows retrying', (
    WidgetTester tester,
  ) async {
    final FeedbackFlowTestHarness harness = await openFeedbackWorkflow(tester);
    harness.feedbackRepository.saveError = StateError('database full');
    await openMediaStep(tester);

    await tester.ensureVisible(find.byKey(const Key('media-submit-button')));
    await tester.tap(find.byKey(const Key('media-submit-button')));
    await tester.pumpAndSettle();

    expect(find.text('Thank you!'), findsNothing);
    expect(find.textContaining('could not be saved'), findsOneWidget);

    final FilledButton submitButton = tester.widget<FilledButton>(
      find.descendant(
        of: find.byKey(const Key('media-submit-button')),
        matching: find.byType(FilledButton),
      ),
    );
    expect(submitButton.onPressed, isNotNull);

    harness.feedbackRepository.saveError = null;
    await tester.tap(find.byKey(const Key('media-submit-button')));
    await tester.pumpAndSettle();

    expect(find.text('Thank you!'), findsOneWidget);
    expect(harness.feedbackRepository.saveCalls, 2);

    await tester.tap(find.byKey(const Key('new-feedback-button')));
    await tester.pumpAndSettle();
  });

  testWidgets('opens the thank you page when saving finishes after back', (
    WidgetTester tester,
  ) async {
    final FeedbackFlowTestHarness harness = await openFeedbackWorkflow(tester);
    await openMediaStep(tester);

    final Completer<SavedFeedback> saveCompleter = Completer<SavedFeedback>();
    late SavedFeedback pendingFeedback;
    harness.feedbackRepository.onSave =
        (FeedbackOwner owner, SavedFeedback feedback) {
          pendingFeedback = feedback;
          return saveCompleter.future;
        };

    await tester.ensureVisible(find.byKey(const Key('media-submit-button')));
    await tester.tap(find.byKey(const Key('media-submit-button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    await tester.tap(find.byKey(const Key('feedback-back-button')));
    await tester.pumpAndSettle();
    expect(find.text('Describe the issue'), findsOneWidget);

    saveCompleter.complete(pendingFeedback);
    await tester.pumpAndSettle();

    expect(find.text('Thank you!'), findsOneWidget);
    await tester.tap(find.byKey(const Key('new-feedback-button')));
    await tester.pumpAndSettle();
  });

  testWidgets('preserves the draft when navigating backwards', (
    WidgetTester tester,
  ) async {
    await openFeedbackWorkflow(tester);
    await openMediaStep(tester);

    await tester.tap(find.byKey(const Key('feedback-back-button')));
    await tester.pumpAndSettle();

    expect(find.text('Describe the issue'), findsOneWidget);
    expect(find.text(validDescription), findsOneWidget);

    await tester.tap(find.byKey(const Key('feedback-back-button')));
    await tester.pumpAndSettle();

    expect(find.text('Tell us about yourself'), findsOneWidget);

    final FeedbackDraftBloc bloc = tester
        .element(find.text('Tell us about yourself'))
        .read<FeedbackDraftBloc>();
    expect(bloc.state.draft.userName, validUserName);
    expect(bloc.state.draft.userEmail, validUserEmail);
    expect(bloc.state.draft.description, validDescription);
  });
}
