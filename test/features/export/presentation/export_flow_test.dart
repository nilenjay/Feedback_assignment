import 'dart:async';

import 'package:feedback_flow/core/errors/app_failure.dart';
import 'package:feedback_flow/features/feedback/domain/entities/feedback_owner.dart';
import 'package:feedback_flow/features/feedback/domain/entities/saved_feedback.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/app_test_harness.dart';
import '../../../support/fake_auth_repository.dart';
import '../../../support/fake_export_services.dart';
import '../../../support/fake_feedback_services.dart';
import '../../../support/feedback_workflow_test_helpers.dart';

void main() {
  testWidgets('shows a clear empty state without requesting authentication', (
    WidgetTester tester,
  ) async {
    final FeedbackFlowTestHarness harness = await openFeedbackWorkflow(tester);

    await tapWorkflowButton(tester, const Key('export-button'));

    expect(
      find.text('No saved feedback is available to export yet.'),
      findsOneWidget,
    );
    expect(harness.biometricAuthentication.authenticateCalls, 0);
    expect(harness.exportRepository.saveCalls, 0);
  });

  testWidgets('exports saved feedback after authentication', (
    WidgetTester tester,
  ) async {
    final FakeFeedbackRepository feedbackRepository =
        await _seededFeedbackRepository();
    final FakeExportRepository exportRepository = FakeExportRepository();
    final FakeBiometricAuthenticationService biometrics =
        FakeBiometricAuthenticationService();
    final FeedbackFlowTestHarness harness = await openFeedbackWorkflow(
      tester,
      feedbackRepository: feedbackRepository,
      exportRepository: exportRepository,
      biometricAuthentication: biometrics,
    );

    await tapWorkflowButton(tester, const Key('export-button'));

    expect(
      find.textContaining('Exported 1 feedback record to'),
      findsOneWidget,
    );
    expect(
      find.textContaining('Downloads/FeedbackFlow/Exports'),
      findsOneWidget,
    );
    expect(harness.biometricAuthentication.authenticateCalls, 1);
    expect(harness.exportRepository.saveCalls, 1);
    expect(
      harness.exportRepository.requests.single.csvContent,
      contains('Device Owner,User Details'),
    );
  });

  testWidgets('shows cancellation without creating a CSV', (
    WidgetTester tester,
  ) async {
    final FakeFeedbackRepository feedbackRepository =
        await _seededFeedbackRepository();
    final FakeBiometricAuthenticationService biometrics =
        FakeBiometricAuthenticationService()
          ..error = const OperationCancelledFailure(
            'Authentication was canceled. No export was created.',
          );
    final FakeExportRepository exportRepository = FakeExportRepository();
    final FeedbackFlowTestHarness harness = await openFeedbackWorkflow(
      tester,
      feedbackRepository: feedbackRepository,
      exportRepository: exportRepository,
      biometricAuthentication: biometrics,
    );

    await tapWorkflowButton(tester, const Key('export-button'));

    expect(
      find.text('Authentication was canceled. No export was created.'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('export-retry-button')), findsOneWidget);
    expect(harness.exportRepository.saveCalls, 0);
  });

  testWidgets('shows loading and prevents duplicate export requests', (
    WidgetTester tester,
  ) async {
    final FakeFeedbackRepository feedbackRepository =
        await _seededFeedbackRepository();
    final Completer<void> authentication = Completer<void>();
    final FakeBiometricAuthenticationService biometrics =
        FakeBiometricAuthenticationService()
          ..onAuthenticate = () => authentication.future;
    final FakeExportRepository exportRepository = FakeExportRepository();
    final FeedbackFlowTestHarness harness = await openFeedbackWorkflow(
      tester,
      feedbackRepository: feedbackRepository,
      exportRepository: exportRepository,
      biometricAuthentication: biometrics,
    );

    await tester.ensureVisible(find.byKey(const Key('export-button')));
    await tester.tap(find.byKey(const Key('export-button')));
    await tester.pump();

    expect(find.byKey(const Key('export-progress')), findsOneWidget);
    expect(find.text('Preparing a secure export...'), findsOneWidget);
    final ListTile exportButton = tester.widget<ListTile>(
      find.byKey(const Key('export-button')),
    );
    expect(exportButton.enabled, isFalse);

    await tester.tap(find.byKey(const Key('export-button')));
    await tester.pump();
    expect(harness.biometricAuthentication.authenticateCalls, 1);

    authentication.complete();
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Exported 1 feedback record to'),
      findsOneWidget,
    );
    expect(harness.exportRepository.saveCalls, 1);
  });

  testWidgets('retries after failure and preserves the draft', (
    WidgetTester tester,
  ) async {
    final FakeFeedbackRepository feedbackRepository =
        await _seededFeedbackRepository();
    final FakeExportRepository exportRepository = FakeExportRepository()
      ..error = const ExportFailure(
        'The export could not be saved to Downloads.',
      );
    final FakeBiometricAuthenticationService biometrics =
        FakeBiometricAuthenticationService();
    final FeedbackFlowTestHarness harness = await openFeedbackWorkflow(
      tester,
      feedbackRepository: feedbackRepository,
      exportRepository: exportRepository,
      biometricAuthentication: biometrics,
    );
    await fillUserDetails(tester);

    await tapWorkflowButton(tester, const Key('export-button'));

    expect(
      find.text('The export could not be saved to Downloads.'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('export-retry-button')), findsOneWidget);
    expect(_fieldText(tester, 'user-name-field'), validUserName);
    expect(_fieldText(tester, 'user-email-field'), validUserEmail);
    expect(_fieldText(tester, 'user-contact-field'), validContact);
    expect(harness.exportRepository.saveCalls, 1);

    exportRepository.error = null;
    await tapWorkflowButton(tester, const Key('export-retry-button'));

    expect(
      find.textContaining('Exported 1 feedback record to'),
      findsOneWidget,
    );
    expect(harness.biometricAuthentication.authenticateCalls, 2);
    expect(harness.exportRepository.saveCalls, 2);
  });
}

String? _fieldText(WidgetTester tester, String key) {
  final TextField field = tester.widget<TextField>(
    find.descendant(of: find.byKey(Key(key)), matching: find.byType(TextField)),
  );
  return field.controller?.text;
}

Future<FakeFeedbackRepository> _seededFeedbackRepository() async {
  final FakeFeedbackRepository repository = FakeFeedbackRepository();
  await repository.save(
    owner: FeedbackOwner(
      uid: sampleUser.id,
      email: sampleUser.email,
      displayName: sampleUser.displayName!,
      lastSeenAt: DateTime.utc(2026, 12, 14, 9),
    ),
    feedback: SavedFeedback(
      id: 'feedback-1',
      ownerUid: sampleUser.id,
      userName: 'Kai Rivera',
      userEmail: 'kai@example.com',
      contactNumber: '+1 555 0100',
      description: 'The export button fails.',
      deviceDescription: 'Google Pixel 8 - Android 15',
      createdAt: DateTime.utc(2026, 12, 14, 10),
    ),
  );
  return repository;
}
