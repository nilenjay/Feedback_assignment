import 'package:feedback_flow/core/errors/app_failure.dart';
import 'package:feedback_flow/features/export/domain/entities/exported_csv_file.dart';
import 'package:feedback_flow/features/export/domain/usecases/export_feedback_csv.dart';
import 'package:feedback_flow/features/export/presentation/bloc/export_event.dart';
import 'package:feedback_flow/features/export/presentation/bloc/export_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class ExportBloc extends Bloc<ExportEvent, ExportState> {
  ExportBloc(this._exportFeedbackCsv) : super(const ExportState()) {
    on<ExportCsvRequested>(_onExportRequested);
  }

  final ExportFeedbackCsv _exportFeedbackCsv;

  Future<void> _onExportRequested(
    ExportCsvRequested event,
    Emitter<ExportState> emit,
  ) async {
    if (state.isBusy) {
      return;
    }

    emit(const ExportState(status: ExportStatus.inProgress));

    try {
      final CsvExportResult result = await _exportFeedbackCsv();
      final String countLabel = result.recordCount == 1
          ? '1 feedback record'
          : '${result.recordCount} feedback records';
      emit(
        ExportState(
          status: ExportStatus.success,
          result: result,
          message:
              'Exported $countLabel to ${result.file.fileName} in '
              '${result.file.location.label}.',
        ),
      );
    } on NoFeedbackToExportFailure catch (failure) {
      emit(ExportState(status: ExportStatus.empty, message: failure.message));
    } on OperationCancelledFailure catch (failure) {
      emit(
        ExportState(status: ExportStatus.cancelled, message: failure.message),
      );
    } on AppFailure catch (failure) {
      emit(ExportState(status: ExportStatus.failure, message: failure.message));
    } on Object {
      emit(
        const ExportState(
          status: ExportStatus.failure,
          message: 'The export could not be completed. Please try again.',
        ),
      );
    }
  }
}
