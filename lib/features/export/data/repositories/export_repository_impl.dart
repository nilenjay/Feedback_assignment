import 'package:feedback_flow/features/export/data/datasources/csv_export_data_source.dart';
import 'package:feedback_flow/features/export/domain/entities/exported_csv_file.dart';
import 'package:feedback_flow/features/export/domain/repositories/export_repository.dart';

class ExportRepositoryImpl implements ExportRepository {
  const ExportRepositoryImpl(this._dataSource);

  final CsvExportDataSource _dataSource;

  @override
  Future<ExportedCsvFile> saveCsv({
    required String fileName,
    required String csvContent,
  }) {
    return _dataSource.saveCsv(fileName: fileName, csvContent: csvContent);
  }
}
