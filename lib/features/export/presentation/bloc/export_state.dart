import 'package:feedback_flow/features/export/domain/entities/exported_csv_file.dart';
import 'package:flutter/foundation.dart';

enum ExportStatus { idle, inProgress, success, empty, cancelled, failure }

@immutable
class ExportState {
  const ExportState({
    this.status = ExportStatus.idle,
    this.message,
    this.result,
  });

  final ExportStatus status;
  final String? message;
  final CsvExportResult? result;

  bool get isBusy => status == ExportStatus.inProgress;

  bool get isSuccess => status == ExportStatus.success && result != null;

  bool get isEmpty => status == ExportStatus.empty;

  bool get isCancelled => status == ExportStatus.cancelled;

  bool get hasFailed => status == ExportStatus.failure;

  bool get canRetry => isCancelled || hasFailed;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is ExportState &&
        other.status == status &&
        other.message == message &&
        other.result == result;
  }

  @override
  int get hashCode => Object.hash(status, message, result);
}
