import 'package:feedback_flow/core/errors/app_failure.dart';
import 'package:feedback_flow/core/services/authentication/biometric_authentication_service.dart';
import 'package:feedback_flow/features/auth/domain/entities/authenticated_user.dart';
import 'package:feedback_flow/features/export/domain/entities/exported_csv_file.dart';
import 'package:feedback_flow/features/export/domain/repositories/export_repository.dart';
import 'package:feedback_flow/features/export/domain/services/export_owner_provider.dart';

import 'fake_auth_repository.dart';

class FakeBiometricAuthenticationService
    implements BiometricAuthenticationService {
  Object? error;
  Future<void> Function()? onAuthenticate;
  int authenticateCalls = 0;
  String? lastReason;

  @override
  Future<void> authenticate({required String reason}) async {
    authenticateCalls++;
    lastReason = reason;

    final Future<void> Function()? handler = onAuthenticate;
    if (handler != null) {
      await handler();
      return;
    }

    final Object? authError = error;
    if (authError != null) {
      throw authError;
    }
  }
}

class FakeExportOwnerProvider implements ExportOwnerProvider {
  FakeExportOwnerProvider({AuthenticatedUser? user})
    : user = user ?? sampleUser;

  AuthenticatedUser? user;
  Object? error;
  int getCurrentOwnerCalls = 0;

  @override
  Future<AuthenticatedUser> getCurrentOwner() async {
    getCurrentOwnerCalls++;

    final Object? ownerError = error;
    if (ownerError != null) {
      throw ownerError;
    }

    final AuthenticatedUser? currentUser = user;
    if (currentUser == null) {
      throw const AuthFailure(
        'Your session expired. Sign in again before exporting.',
      );
    }
    return currentUser;
  }
}

class CsvExportSaveRequest {
  const CsvExportSaveRequest({
    required this.fileName,
    required this.csvContent,
  });

  final String fileName;
  final String csvContent;
}

class FakeExportRepository implements ExportRepository {
  Object? error;
  ExportedCsvFile? result;
  Future<ExportedCsvFile> Function(String fileName, String csvContent)? onSave;
  int saveCalls = 0;
  final List<CsvExportSaveRequest> requests = <CsvExportSaveRequest>[];

  @override
  Future<ExportedCsvFile> saveCsv({
    required String fileName,
    required String csvContent,
  }) async {
    saveCalls++;
    requests.add(
      CsvExportSaveRequest(fileName: fileName, csvContent: csvContent),
    );

    final Future<ExportedCsvFile> Function(String, String)? handler = onSave;
    if (handler != null) {
      return handler(fileName, csvContent);
    }

    final Object? saveError = error;
    if (saveError != null) {
      throw saveError;
    }

    return result ??
        ExportedCsvFile(
          fileName: fileName,
          uri: 'content://media/external/downloads/${900 + saveCalls}',
          location: ExportStorageLocation.mediaStoreDownloads,
        );
  }

  void clear() {
    error = null;
    result = null;
    onSave = null;
    saveCalls = 0;
    requests.clear();
  }
}
