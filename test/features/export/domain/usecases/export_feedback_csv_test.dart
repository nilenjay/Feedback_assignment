import 'package:feedback_flow/core/errors/app_failure.dart';
import 'package:feedback_flow/features/auth/domain/entities/authenticated_user.dart';
import 'package:feedback_flow/features/export/domain/entities/exported_csv_file.dart';
import 'package:feedback_flow/features/export/domain/services/feedback_csv_generator.dart';
import 'package:feedback_flow/features/export/domain/usecases/export_feedback_csv.dart';
import 'package:feedback_flow/features/feedback/domain/entities/feedback_owner.dart';
import 'package:feedback_flow/features/feedback/domain/entities/saved_feedback.dart';
import 'package:feedback_flow/features/feedback/domain/repositories/feedback_repository.dart';
import 'package:feedback_flow/features/feedback/domain/usecases/get_feedback_by_owner.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../support/fake_export_services.dart';
import '../../../../support/fake_feedback_services.dart';

void main() {
  late FakeFeedbackRepository feedbackRepository;
  late FakeBiometricAuthenticationService biometrics;
  late FakeExportOwnerProvider ownerProvider;
  late FakeExportRepository exportRepository;

  setUp(() {
    feedbackRepository = FakeFeedbackRepository();
    biometrics = FakeBiometricAuthenticationService();
    ownerProvider = FakeExportOwnerProvider();
    exportRepository = FakeExportRepository();
  });

  ExportFeedbackCsv createUseCase({
    FeedbackRepository? repository,
    DateTime Function()? clock,
  }) {
    return ExportFeedbackCsv(
      ownerProvider: ownerProvider,
      getFeedbackByOwner: GetFeedbackByOwner(repository ?? feedbackRepository),
      csvGenerator: const FeedbackCsvGenerator(),
      exportRepository: exportRepository,
      biometricAuthentication: biometrics,
      clock: clock ?? () => DateTime(2026, 12, 14, 14, 30, 0, 123),
    );
  }

  test('authenticates and exports only the current owner records', () async {
    await feedbackRepository.save(
      owner: _owner(),
      feedback: _feedback(id: 'feedback-1'),
    );
    await feedbackRepository.save(
      owner: _owner(),
      feedback: _feedback(id: 'feedback-2'),
    );

    final CsvExportResult result = await createUseCase()();

    expect(result.recordCount, 2);
    expect(
      result.file.fileName,
      'FeedbackFlow_Export_2026-12-14_143000_123.csv',
    );
    expect(result.file.location, ExportStorageLocation.mediaStoreDownloads);
    expect(biometrics.authenticateCalls, 1);
    expect(exportRepository.saveCalls, 1);
    expect(
      exportRepository.requests.single.csvContent,
      contains('Device Owner,User Details'),
    );
  });

  test('reports empty feedback before requesting authentication', () async {
    await expectLater(
      createUseCase()(),
      throwsA(isA<NoFeedbackToExportFailure>()),
    );

    expect(biometrics.authenticateCalls, 0);
    expect(exportRepository.saveCalls, 0);
  });

  test('does not export when authentication is canceled', () async {
    await feedbackRepository.save(owner: _owner(), feedback: _feedback());
    biometrics.error = const OperationCancelledFailure(
      'Authentication was canceled. No export was created.',
    );

    await expectLater(
      createUseCase()(),
      throwsA(isA<OperationCancelledFailure>()),
    );

    expect(biometrics.authenticateCalls, 1);
    expect(exportRepository.saveCalls, 0);
  });

  test('does not export when authentication fails', () async {
    await feedbackRepository.save(owner: _owner(), feedback: _feedback());
    biometrics.error = const BiometricAuthFailure(
      'Biometric authentication is locked.',
      kind: BiometricAuthFailureKind.lockout,
    );

    await expectLater(createUseCase()(), throwsA(isA<BiometricAuthFailure>()));

    expect(exportRepository.saveCalls, 0);
  });

  test('blocks cross-owner records before authentication', () async {
    final _StubFeedbackRepository repository = _StubFeedbackRepository(
      records: <SavedFeedback>[_feedback(ownerUid: 'other-owner')],
    );

    await expectLater(
      createUseCase(repository: repository)(),
      throwsA(
        isA<ExportFailure>().having(
          (ExportFailure failure) => failure.message,
          'message',
          contains('ownership could not be verified'),
        ),
      ),
    );

    expect(repository.lastOwnerUid, 'user-1');
    expect(biometrics.authenticateCalls, 0);
    expect(exportRepository.saveCalls, 0);
  });

  test('requires an authenticated owner', () async {
    ownerProvider.error = const AuthFailure(
      'Your session expired. Sign in again before exporting.',
    );

    await expectLater(createUseCase()(), throwsA(isA<AuthFailure>()));

    expect(biometrics.authenticateCalls, 0);
    expect(exportRepository.saveCalls, 0);
  });

  test('requests fresh authentication for every export attempt', () async {
    await feedbackRepository.save(owner: _owner(), feedback: _feedback());
    final ExportFeedbackCsv useCase = createUseCase();

    await useCase();
    await useCase();

    expect(biometrics.authenticateCalls, 2);
    expect(exportRepository.saveCalls, 2);
  });

  test('reports storage failure without hiding it', () async {
    await feedbackRepository.save(owner: _owner(), feedback: _feedback());
    exportRepository.error = const ExportFailure(
      'The export could not be saved to Downloads.',
    );

    await expectLater(createUseCase()(), throwsA(isA<ExportFailure>()));

    expect(biometrics.authenticateCalls, 1);
    expect(exportRepository.saveCalls, 1);
  });

  test('preserves the app-private fallback destination', () async {
    await feedbackRepository.save(owner: _owner(), feedback: _feedback());
    exportRepository.result = const ExportedCsvFile(
      fileName: 'export.csv',
      uri: 'file:///data/user/0/app/files/feedback_exports/export.csv',
      location: ExportStorageLocation.appPrivate,
    );

    final CsvExportResult result = await createUseCase()();

    expect(result.file.location, ExportStorageLocation.appPrivate);
  });
}

const AuthenticatedUser _currentOwner = AuthenticatedUser(
  id: 'user-1',
  email: 'aria@example.com',
  displayName: 'Aria Stone',
);

FeedbackOwner _owner() {
  return FeedbackOwner(
    uid: _currentOwner.id,
    email: _currentOwner.email,
    displayName: _currentOwner.displayName!,
    lastSeenAt: DateTime.utc(2026, 12, 14, 10),
  );
}

SavedFeedback _feedback({
  String id = 'feedback-1',
  String ownerUid = 'user-1',
}) {
  return SavedFeedback(
    id: id,
    ownerUid: ownerUid,
    userName: 'Kai Rivera',
    userEmail: 'kai@example.com',
    contactNumber: '+1 555 0100',
    description: 'The export button fails.',
    deviceDescription: 'Google Pixel 8 - Android 15',
    createdAt: DateTime.utc(2026, 12, 14, 10, 30),
  );
}

class _StubFeedbackRepository implements FeedbackRepository {
  _StubFeedbackRepository({required this.records});

  final List<SavedFeedback> records;
  String? lastOwnerUid;

  @override
  Future<List<SavedFeedback>> getByOwner(String ownerUid) async {
    lastOwnerUid = ownerUid;
    return records;
  }

  @override
  Future<SavedFeedback> save({
    required FeedbackOwner owner,
    required SavedFeedback feedback,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<SavedFeedback?> getById({
    required String ownerUid,
    required String feedbackId,
  }) {
    throw UnimplementedError();
  }
}
