import 'package:feedback_flow/core/errors/app_failure.dart';
import 'package:feedback_flow/core/services/media/media_storage_service.dart';
import 'package:feedback_flow/core/services/media/media_store_gateway.dart';
import 'package:feedback_flow/core/services/media/stored_media_file.dart';
import 'package:feedback_flow/features/feedback/domain/entities/feedback_attachment.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const FeedbackAttachment image = FeedbackAttachment(
    id: 'image-1',
    path: '/cache/screenshot.png',
    name: 'screenshot.png',
    type: FeedbackAttachmentType.image,
  );
  final DateTime storedAt = DateTime.utc(2026, 5, 6, 7, 8, 9);
  late _FakeMediaStoreGateway gateway;
  late AndroidMediaStorageService service;

  setUp(() {
    gateway = _FakeMediaStoreGateway();
    service = AndroidMediaStorageService(
      gateway: gateway,
      clock: () => storedAt,
    );
  });

  test('stores a media file through the Android bridge', () async {
    final StoredMediaFile stored = await service.storeAttachment(image);

    expect(gateway.lastSourcePath, image.path);
    expect(gateway.lastMimeType, 'image/png');
    expect(gateway.lastFileName, endsWith('.png'));
    expect(gateway.lastFileName, startsWith('feedback_image_'));
    expect(stored.location, MediaStorageLocation.mediaStoreDownloads);
    expect(stored.uri, startsWith('content://'));
    expect(stored.isPermanent, isTrue);
  });

  test('wraps bridge failures as media failures', () async {
    gateway.storeError = StateError('bridge unavailable');

    await expectLater(
      service.storeAttachment(image),
      throwsA(
        isA<MediaFailure>().having(
          (MediaFailure failure) => failure.message,
          'message',
          contains('could not be stored'),
        ),
      ),
    );
  });

  test('deletes a file stored at an invalid location before failing', () async {
    gateway.storeResult = const StoredMediaFile(
      uri: '/cache/screenshot.png',
      fileName: 'screenshot.png',
      mimeType: 'image/png',
      location: MediaStorageLocation.appPrivate,
    );

    await expectLater(
      service.storeAttachment(image),
      throwsA(
        isA<MediaFailure>().having(
          (MediaFailure failure) => failure.message,
          'message',
          contains('permanent location'),
        ),
      ),
    );
    expect(gateway.deleted, hasLength(1));
  });

  test('reports partial cleanup without throwing', () async {
    const StoredMediaFile first = StoredMediaFile(
      uri: 'content://media/external/downloads/1',
      fileName: 'one.png',
      mimeType: 'image/png',
      location: MediaStorageLocation.mediaStoreDownloads,
    );
    const StoredMediaFile second = StoredMediaFile(
      uri: 'file:///data/feedback_media/two.png',
      fileName: 'two.png',
      mimeType: 'image/png',
      location: MediaStorageLocation.appPrivate,
    );
    gateway.failDeleteUris.add(first.uri);

    final MediaCleanupReport report = await service.deleteFiles(
      <StoredMediaFile>[first, first, second],
    );

    expect(report.requestedCount, 2);
    expect(report.deletedCount, 1);
    expect(report.orphanedMediaUris, <String>[first.uri]);
    expect(report.hasFailures, isTrue);
    expect(gateway.deleted, hasLength(2));
  });
}

class _FakeMediaStoreGateway implements MediaStoreGateway {
  Future<StoredMediaFile> Function({
    required String sourcePath,
    required String fileName,
    required String mimeType,
  })?
  onStore;

  StoredMediaFile storeResult = const StoredMediaFile(
    uri: 'content://media/external/downloads/1',
    fileName: 'stored.png',
    mimeType: 'image/png',
    location: MediaStorageLocation.mediaStoreDownloads,
  );
  Object? storeError;
  String? lastSourcePath;
  String? lastFileName;
  String? lastMimeType;
  List<StoredMediaFile> deleted = <StoredMediaFile>[];
  Set<String> failDeleteUris = <String>{};

  @override
  Future<StoredMediaFile> storeFile({
    required String sourcePath,
    required String fileName,
    required String mimeType,
  }) async {
    lastSourcePath = sourcePath;
    lastFileName = fileName;
    lastMimeType = mimeType;

    final Future<StoredMediaFile> Function({
      required String sourcePath,
      required String fileName,
      required String mimeType,
    })?
    handler = onStore;
    if (handler != null) {
      return handler(
        sourcePath: sourcePath,
        fileName: fileName,
        mimeType: mimeType,
      );
    }

    final Object? error = storeError;
    if (error != null) {
      throw error;
    }

    return StoredMediaFile(
      uri: storeResult.uri,
      fileName: fileName,
      mimeType: mimeType,
      location: storeResult.location,
    );
  }

  @override
  Future<void> deleteFile(StoredMediaFile file) async {
    deleted.add(file);
    if (failDeleteUris.contains(file.uri)) {
      throw StateError('delete failed');
    }
  }
}
