import 'package:feedback_flow/core/errors/app_failure.dart';
import 'package:feedback_flow/core/services/authentication/biometric_authentication_service.dart';
import 'package:feedback_flow/features/auth/domain/entities/authenticated_user.dart';
import 'package:feedback_flow/features/export/domain/entities/exported_csv_file.dart';
import 'package:feedback_flow/features/export/domain/repositories/export_repository.dart';
import 'package:feedback_flow/features/export/domain/services/export_owner_provider.dart';
import 'package:feedback_flow/features/export/domain/services/feedback_csv_generator.dart';
import 'package:feedback_flow/features/feedback/domain/entities/saved_feedback.dart';
import 'package:feedback_flow/features/feedback/domain/usecases/get_feedback_by_owner.dart';

class ExportFeedbackCsv {
  ExportFeedbackCsv({
    required this.ownerProvider,
    required this.getFeedbackByOwner,
    required this.csvGenerator,
    required this.exportRepository,
    required this.biometricAuthentication,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final ExportOwnerProvider ownerProvider;
  final GetFeedbackByOwner getFeedbackByOwner;
  final FeedbackCsvGenerator csvGenerator;
  final ExportRepository exportRepository;
  final BiometricAuthenticationService biometricAuthentication;
  final DateTime Function() _clock;

  Future<CsvExportResult> call() async {
    final AuthenticatedUser owner = await ownerProvider.getCurrentOwner();
    final String ownerUid = owner.id.trim();
    if (ownerUid.isEmpty) {
      throw const AuthFailure(
        'Your session expired. Sign in again before exporting.',
      );
    }

    final List<SavedFeedback> records = await getFeedbackByOwner(ownerUid);
    if (records.isEmpty) {
      throw const NoFeedbackToExportFailure(
        'No saved feedback is available to export yet.',
      );
    }

    for (final SavedFeedback record in records) {
      if (record.ownerUid.trim() != ownerUid) {
        throw const ExportFailure(
          'The export was blocked because saved feedback ownership could not '
          'be verified.',
        );
      }
    }

    await biometricAuthentication.authenticate(
      reason: 'Authenticate to export your saved feedback as a CSV file.',
    );

    late final String csvContent;
    try {
      csvContent = csvGenerator.generate(owner: owner, feedback: records);
    } on Object catch (error) {
      throw ExportFailure(
        'The CSV file could not be generated. Please try again.',
        cause: error,
      );
    }

    final String fileName = _fileName(_clock());
    late final ExportedCsvFile file;
    try {
      file = await exportRepository.saveCsv(
        fileName: fileName,
        csvContent: csvContent,
      );
    } on AppFailure {
      rethrow;
    } on Object catch (error) {
      throw ExportFailure(
        'The export could not be saved. Please try again.',
        cause: error,
      );
    }

    return CsvExportResult(file: file, recordCount: records.length);
  }

  String _fileName(DateTime timestamp) {
    final DateTime local = timestamp.toLocal();
    final String date =
        '${local.year.toString().padLeft(4, '0')}-'
        '${local.month.toString().padLeft(2, '0')}-'
        '${local.day.toString().padLeft(2, '0')}';
    final String time =
        '${local.hour.toString().padLeft(2, '0')}'
        '${local.minute.toString().padLeft(2, '0')}'
        '${local.second.toString().padLeft(2, '0')}';
    final String milliseconds = local.millisecond.toString().padLeft(3, '0');
    return 'FeedbackFlow_Export_${date}_${time}_$milliseconds.csv';
  }
}
