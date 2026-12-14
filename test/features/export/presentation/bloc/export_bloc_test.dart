import 'dart:async';

import 'package:feedback_flow/core/errors/app_failure.dart';
import 'package:feedback_flow/features/export/domain/services/feedback_csv_generator.dart';
import 'package:feedback_flow/features/export/domain/usecases/export_feedback_csv.dart';
import 'package:feedback_flow/features/export/presentation/bloc/export_bloc.dart';
import 'package:feedback_flow/features/export/presentation/bloc/export_event.dart';
import 'package:feedback_flow/features/export/presentation/bloc/export_state.dart';
import 'package:feedback_flow/features/feedback/domain/entities/feedback_owner.dart';
import 'package:feedback_flow/features/feedback/domain/entities/saved_feedback.dart';
import 'package:feedback_flow/features/feedback/domain/usecases/get_feedback_by_owner.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../support/fake_export_services.dart';
import '../../../../support/fake_feedback_services.dart';

void main() {
  late FakeFeedbackRepository feedbackRepository;
  late FakeBiometricAuthenticationService biometrics;
  late FakeExportRepository exportRepository;
  late ExportBloc bloc;

  setUp(() async {
    feedbackRepository = FakeFeedbackRepository();
    biometrics = FakeBiometricAuthenticationService();
    exportRepository = FakeExportRepository();
    bloc = ExportBloc(
      ExportFeedbackCsv(
        ownerProvider: FakeExportOwnerProvider(),
        getFeedbackByOwner: GetFeedbackByOwner(feedbackRepository),
        csvGenerator: const FeedbackCsvGenerator(),
        exportRepository: exportRepository,
        biometricAuthentication: biometrics,
        clock: () => DateTime(2026, 12, 14, 14, 30),
      ),
    );
  });

  tearDown(() async {
    await bloc.close();
  });

  test('emits success with filename and destination', () async {
    await _seedFeedback(feedbackRepository);

    bloc.add(const ExportCsvRequested());
    final ExportState state = await _nextTerminalState(bloc);

    expect(state.status, ExportStatus.success);
    expect(state.result?.recordCount, 1);
    expect(
      state.message,
      contains('FeedbackFlow_Export_2026-12-14_143000_000.csv'),
    );
    expect(state.message, contains('Downloads/FeedbackFlow/Exports'));
  });

  test(
    'emits empty without authentication when there is no feedback',
    () async {
      bloc.add(const ExportCsvRequested());
      final ExportState state = await _nextTerminalState(bloc);

      expect(state.status, ExportStatus.empty);
      expect(state.message, contains('No saved feedback'));
      expect(biometrics.authenticateCalls, 0);
      expect(exportRepository.saveCalls, 0);
    },
  );

  test('emits cancellation and exposes retry', () async {
    await _seedFeedback(feedbackRepository);
    biometrics.error = const OperationCancelledFailure(
      'Authentication was canceled. No export was created.',
    );

    bloc.add(const ExportCsvRequested());
    final ExportState state = await _nextTerminalState(bloc);

    expect(state.status, ExportStatus.cancelled);
    expect(state.canRetry, isTrue);
    expect(exportRepository.saveCalls, 0);
  });

  test('emits authentication failure and retries with fresh auth', () async {
    await _seedFeedback(feedbackRepository);
    biometrics.error = const BiometricAuthFailure(
      'No biometrics are enrolled.',
      kind: BiometricAuthFailureKind.notEnrolled,
    );

    bloc.add(const ExportCsvRequested());
    final ExportState failed = await _nextTerminalState(bloc);
    expect(failed.status, ExportStatus.failure);

    biometrics.error = null;
    bloc.add(const ExportCsvRequested());
    final ExportState succeeded = await _nextTerminalState(bloc);

    expect(succeeded.status, ExportStatus.success);
    expect(biometrics.authenticateCalls, 2);
    expect(exportRepository.saveCalls, 1);
  });

  test('ignores duplicate requests while authentication is pending', () async {
    await _seedFeedback(feedbackRepository);
    final Completer<void> authentication = Completer<void>();
    biometrics.onAuthenticate = () => authentication.future;

    bloc.add(const ExportCsvRequested());
    await Future<void>.delayed(Duration.zero);
    bloc.add(const ExportCsvRequested());
    await Future<void>.delayed(Duration.zero);

    expect(bloc.state.status, ExportStatus.inProgress);
    expect(biometrics.authenticateCalls, 1);

    authentication.complete();
    final ExportState state = await _nextTerminalState(bloc);

    expect(state.status, ExportStatus.success);
    expect(exportRepository.saveCalls, 1);
  });
}

Future<ExportState> _nextTerminalState(ExportBloc bloc) async {
  return bloc.stream.firstWhere((ExportState state) => !state.isBusy);
}

Future<void> _seedFeedback(FakeFeedbackRepository repository) {
  return repository.save(
    owner: FeedbackOwner(
      uid: 'user-1',
      email: 'aria@example.com',
      displayName: 'Aria Stone',
      lastSeenAt: DateTime.utc(2026, 12, 14, 9),
    ),
    feedback: SavedFeedback(
      id: 'feedback-1',
      ownerUid: 'user-1',
      userName: 'Kai Rivera',
      userEmail: 'kai@example.com',
      description: 'The export button fails.',
      createdAt: DateTime.utc(2026, 12, 14, 10),
    ),
  );
}
