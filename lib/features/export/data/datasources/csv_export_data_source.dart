import 'dart:convert';

import 'package:feedback_flow/core/errors/app_failure.dart';
import 'package:feedback_flow/features/export/domain/entities/exported_csv_file.dart';
import 'package:flutter/services.dart';

abstract interface class CsvExportDataSource {
  Future<ExportedCsvFile> saveCsv({
    required String fileName,
    required String csvContent,
  });
}

class MethodChannelCsvExportDataSource implements CsvExportDataSource {
  const MethodChannelCsvExportDataSource({
    this.channel = const MethodChannel('feedback_flow/media_store'),
  });

  final MethodChannel channel;

  @override
  Future<ExportedCsvFile> saveCsv({
    required String fileName,
    required String csvContent,
  }) async {
    try {
      final Map<String, Object?>? response = await channel
          .invokeMapMethod<String, Object?>('storeCsv', <String, Object?>{
            'fileName': fileName,
            'content': Uint8List.fromList(utf8.encode(csvContent)),
          });
      if (response == null) {
        throw const ExportFailure(
          'The export file information was incomplete.',
        );
      }

      final String? uri = response['uri'] as String?;
      final String? storedFileName = response['fileName'] as String?;
      final String? locationName = response['location'] as String?;
      if (uri == null ||
          uri.isEmpty ||
          storedFileName == null ||
          storedFileName.isEmpty ||
          locationName == null) {
        throw const ExportFailure(
          'The export file information was incomplete.',
        );
      }

      final ExportStorageLocation location = switch (locationName) {
        'mediaStoreDownloads' => ExportStorageLocation.mediaStoreDownloads,
        'appPrivate' => ExportStorageLocation.appPrivate,
        _ => throw const ExportFailure(
          'The export was saved to an unknown storage location.',
        ),
      };

      return ExportedCsvFile(
        fileName: storedFileName,
        uri: uri,
        location: location,
      );
    } on ExportFailure {
      rethrow;
    } on PlatformException catch (error) {
      final bool cleanupFailed =
          error.details is Map<Object?, Object?> &&
          (error.details! as Map<Object?, Object?>)['cleanupFailed'] == true;
      throw ExportFailure(
        cleanupFailed
            ? 'The export could not be saved, and an incomplete file may '
                  'remain on this device.'
            : 'The export could not be saved to Downloads.',
        cause: error,
      );
    } on Object catch (error) {
      throw ExportFailure(
        'The export could not be saved to Downloads.',
        cause: error,
      );
    }
  }
}
