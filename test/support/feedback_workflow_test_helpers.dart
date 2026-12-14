import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'app_test_harness.dart';
import 'fake_auth_repository.dart';
import 'fake_export_services.dart';
import 'fake_feedback_services.dart';

const String validUserName = 'Aria Stone';
const String validUserEmail = 'aria@example.com';
const String validContact = '+1 555 123 4567';
const String validDescription =
    'The export button closed the app before the file finished saving.';

Future<FeedbackFlowTestHarness> openFeedbackWorkflow(
  WidgetTester tester, {
  FakeFeedbackMediaPicker? mediaPicker,
  FakeFeedbackDeviceInfoProvider? deviceInfoProvider,
  FakeFeedbackRepository? feedbackRepository,
  FakeBiometricAuthenticationService? biometricAuthentication,
  FakeExportOwnerProvider? exportOwnerProvider,
  FakeExportRepository? exportRepository,
}) {
  return pumpFeedbackFlowWithFakes(
    tester,
    initialUser: sampleUser,
    mediaPicker: mediaPicker,
    deviceInfoProvider: deviceInfoProvider,
    feedbackRepository: feedbackRepository,
    biometricAuthentication: biometricAuthentication,
    exportOwnerProvider: exportOwnerProvider,
    exportRepository: exportRepository,
  );
}

Future<void> fillUserDetails(
  WidgetTester tester, {
  String name = validUserName,
  String email = validUserEmail,
  String contact = validContact,
}) async {
  await tester.enterText(find.byKey(const Key('user-name-field')), name);
  await tester.enterText(find.byKey(const Key('user-email-field')), email);
  await tester.enterText(find.byKey(const Key('user-contact-field')), contact);
  await tester.pump();
}

Future<void> tapWorkflowButton(WidgetTester tester, Key key) async {
  await tester.ensureVisible(find.byKey(key));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(key));
  await tester.pumpAndSettle();
}

Future<void> openDescriptionStep(WidgetTester tester) async {
  await fillUserDetails(tester);
  await tapWorkflowButton(tester, const Key('user-details-continue'));
}

Future<void> fillDescription(
  WidgetTester tester, {
  String description = validDescription,
}) async {
  await tester.enterText(
    find.byKey(const Key('description-field')),
    description,
  );
  await tester.pump();
}

Future<void> openMediaStep(WidgetTester tester) async {
  await openDescriptionStep(tester);
  await fillDescription(tester);
  await tapWorkflowButton(tester, const Key('description-continue'));
}
