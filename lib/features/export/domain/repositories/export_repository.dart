import 'package:feedback_flow/features/export/domain/entities/exported_csv_file.dart';

abstract interface class ExportRepository {
  Future<ExportedCsvFile> saveCsv({
    required String fileName,
    required String csvContent,
  });
}
