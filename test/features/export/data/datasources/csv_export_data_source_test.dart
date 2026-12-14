import 'dart:convert';

import 'package:feedback_flow/core/errors/app_failure.dart';
import 'package:feedback_flow/features/export/data/datasources/csv_export_data_source.dart';
import 'package:feedback_flow/features/export/domain/entities/exported_csv_file.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const MethodChannel channel = MethodChannel('test/export_channel');
  const MethodChannelCsvExportDataSource dataSource =
      MethodChannelCsvExportDataSource(channel: channel);

  tearDown(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  test('sends the CSV and parses the Downloads destination', () async {
    MethodCall? captured;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (MethodCall call) async {
          captured = call;
          return <String, Object?>{
            'uri': 'content://media/external/downloads/42',
            'fileName': 'FeedbackFlow_Export_2026-12-14_143000_123.csv',
            'location': 'mediaStoreDownloads',
          };
        });

    final ExportedCsvFile file = await dataSource.saveCsv(
      fileName: 'FeedbackFlow_Export_2026-12-14_143000_123.csv',
      csvContent: '\uFEFFDevice Owner\r\n',
    );

    final Map<Object?, Object?> arguments =
        captured!.arguments as Map<Object?, Object?>;
    expect(captured?.method, 'storeCsv');
    expect(
      arguments['fileName'],
      'FeedbackFlow_Export_2026-12-14_143000_123.csv',
    );
    expect(arguments['content'], utf8.encode('\uFEFFDevice Owner\r\n'));
    expect(file.uri, 'content://media/external/downloads/42');
    expect(file.location, ExportStorageLocation.mediaStoreDownloads);
    expect(file.isPermanent, isTrue);
  });

  test('parses the documented app-private fallback destination', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (MethodCall call) async {
          return <String, Object?>{
            'uri': 'file:///data/user/0/app/files/feedback_exports/export.csv',
            'fileName': 'export.csv',
            'location': 'appPrivate',
          };
        });

    final ExportedCsvFile file = await dataSource.saveCsv(
      fileName: 'export.csv',
      csvContent: 'content',
    );

    expect(file.location, ExportStorageLocation.appPrivate);
    expect(file.uri, startsWith('file://'));
  });

  test('reports incomplete export cleanup failures', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (MethodCall call) async {
          throw PlatformException(
            code: 'media_store_error',
            message: 'write failed',
            details: <String, Object?>{'cleanupFailed': true},
          );
        });

    await expectLater(
      dataSource.saveCsv(fileName: 'export.csv', csvContent: 'content'),
      throwsA(
        isA<ExportFailure>().having(
          (ExportFailure failure) => failure.message,
          'message',
          contains('incomplete file'),
        ),
      ),
    );
  });

  test('rejects incomplete platform responses', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (MethodCall call) async {
          return <String, Object?>{'uri': 'content://media/1'};
        });

    await expectLater(
      dataSource.saveCsv(fileName: 'export.csv', csvContent: 'content'),
      throwsA(isA<ExportFailure>()),
    );
  });
}
