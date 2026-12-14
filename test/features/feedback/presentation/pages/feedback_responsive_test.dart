import 'package:feedback_flow/features/feedback/domain/entities/feedback_attachment.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../support/fake_feedback_services.dart';
import '../../../../support/feedback_workflow_test_helpers.dart';

void main() {
  testWidgets('workflow screens fit a compact phone without overflow', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await openFeedbackWorkflow(tester);
    expect(tester.takeException(), isNull);

    await openDescriptionStep(tester);
    expect(find.text('Describe the issue'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await fillDescription(tester);
    await tapWorkflowButton(tester, const Key('description-continue'));
    expect(find.text('Add supporting media'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tapWorkflowButton(tester, const Key('media-submit-button'));
    expect(find.byKey(const Key('thank-you-page')), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tapWorkflowButton(tester, const Key('new-feedback-button'));
    expect(find.text('Tell us about yourself'), findsOneWidget);
  });

  testWidgets('media attachment limit fits a compact phone', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final FakeFeedbackMediaPicker picker = FakeFeedbackMediaPicker()
      ..images = List<FeedbackAttachment>.generate(
        5,
        (int index) => FeedbackAttachment(
          id: 'image:/tmp/$index.png',
          path: '/tmp/$index.png',
          name: 'screenshot-$index.png',
          type: FeedbackAttachmentType.image,
        ),
      );

    await openFeedbackWorkflow(tester, mediaPicker: picker);
    await openMediaStep(tester);
    await tester.ensureVisible(find.byKey(const Key('media-add-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('media-add-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('attachment-pick-images')));
    await tester.pumpAndSettle();

    expect(find.text('Attachment limit reached'), findsOneWidget);
    expect(find.text('5/5'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
