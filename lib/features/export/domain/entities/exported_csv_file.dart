import 'package:flutter/foundation.dart';

enum ExportStorageLocation {
  mediaStoreDownloads('Downloads/FeedbackFlow/Exports'),
  appPrivate('app-private storage');

  const ExportStorageLocation(this.label);

  final String label;
}

@immutable
class ExportedCsvFile {
  const ExportedCsvFile({
    required this.fileName,
    required this.uri,
    required this.location,
  });

  final String fileName;
  final String uri;
  final ExportStorageLocation location;

  bool get isPermanent =>
      uri.startsWith('content://') || uri.startsWith('file://');

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is ExportedCsvFile &&
        other.fileName == fileName &&
        other.uri == uri &&
        other.location == location;
  }

  @override
  int get hashCode => Object.hash(fileName, uri, location);
}

@immutable
class CsvExportResult {
  const CsvExportResult({required this.file, required this.recordCount});

  final ExportedCsvFile file;
  final int recordCount;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is CsvExportResult &&
        other.file == file &&
        other.recordCount == recordCount;
  }

  @override
  int get hashCode => Object.hash(file, recordCount);
}
