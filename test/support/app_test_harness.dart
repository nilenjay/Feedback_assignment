import 'package:feedback_flow/app/app.dart';
import 'package:feedback_flow/app/di/injection.dart';
import 'package:feedback_flow/features/auth/domain/entities/authenticated_user.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_auth_repository.dart';
import 'fake_export_services.dart';
import 'fake_feedback_services.dart';

class FeedbackFlowTestHarness {
  const FeedbackFlowTestHarness({
    required this.authRepository,
    required this.mediaPicker,
    required this.deviceInfoProvider,
    required this.feedbackRepository,
    required this.mediaStorage,
    required this.biometricAuthentication,
    required this.exportOwnerProvider,
    required this.exportRepository,
  });

  final FakeAuthRepository authRepository;
  final FakeFeedbackMediaPicker mediaPicker;
  final FakeFeedbackDeviceInfoProvider deviceInfoProvider;
  final FakeFeedbackRepository feedbackRepository;
  final FakeMediaStorageService mediaStorage;
  final FakeBiometricAuthenticationService biometricAuthentication;
  final FakeExportOwnerProvider exportOwnerProvider;
  final FakeExportRepository exportRepository;
}

Future<FeedbackFlowTestHarness> pumpFeedbackFlowWithFakes(
  WidgetTester tester, {
  AuthenticatedUser? initialUser,
  FakeFeedbackMediaPicker? mediaPicker,
  FakeFeedbackDeviceInfoProvider? deviceInfoProvider,
  FakeFeedbackRepository? feedbackRepository,
  FakeMediaStorageService? mediaStorage,
  FakeBiometricAuthenticationService? biometricAuthentication,
  FakeExportOwnerProvider? exportOwnerProvider,
  FakeExportRepository? exportRepository,
}) async {
  await sl.reset();
  final FakeAuthRepository repository = FakeAuthRepository(
    initialUser: initialUser,
  );
  final FakeFeedbackMediaPicker picker =
      mediaPicker ?? FakeFeedbackMediaPicker();
  final FakeFeedbackDeviceInfoProvider device =
      deviceInfoProvider ?? FakeFeedbackDeviceInfoProvider();
  final FakeFeedbackRepository feedback =
      feedbackRepository ?? FakeFeedbackRepository();
  final FakeMediaStorageService storage =
      mediaStorage ?? FakeMediaStorageService();
  final FakeBiometricAuthenticationService biometrics =
      biometricAuthentication ?? FakeBiometricAuthenticationService();
  final FakeExportOwnerProvider ownerProvider =
      exportOwnerProvider ??
      FakeExportOwnerProvider(user: initialUser ?? sampleUser);
  final FakeExportRepository exporter =
      exportRepository ?? FakeExportRepository();

  configureDependencies(
    authRepository: repository,
    mediaPicker: picker,
    deviceInfoProvider: device,
    feedbackRepository: feedback,
    mediaStorageService: storage,
    biometricAuthenticationService: biometrics,
    exportOwnerProvider: ownerProvider,
    exportRepository: exporter,
  );

  addTearDown(() async {
    await sl.reset();
    await repository.dispose();
  });

  await tester.pumpWidget(const FeedbackFlowApp());
  await tester.pumpAndSettle();

  return FeedbackFlowTestHarness(
    authRepository: repository,
    mediaPicker: picker,
    deviceInfoProvider: device,
    feedbackRepository: feedback,
    mediaStorage: storage,
    biometricAuthentication: biometrics,
    exportOwnerProvider: ownerProvider,
    exportRepository: exporter,
  );
}

Future<FakeAuthRepository> pumpFeedbackFlow(
  WidgetTester tester, {
  AuthenticatedUser? initialUser,
}) async {
  final FeedbackFlowTestHarness harness = await pumpFeedbackFlowWithFakes(
    tester,
    initialUser: initialUser,
  );
  return harness.authRepository;
}
