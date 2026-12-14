import 'package:feedback_flow/core/errors/app_failure.dart';
import 'package:feedback_flow/core/services/media/media_file_naming.dart';
import 'package:feedback_flow/core/services/media/media_store_gateway.dart';
import 'package:feedback_flow/core/services/media/stored_media_file.dart';
import 'package:feedback_flow/features/feedback/domain/entities/feedback_attachment.dart';
import 'package:flutter/foundation.dart';

abstract interface class MediaStorageService {
  Future<StoredMediaFile> storeAttachment(FeedbackAttachment attachment);

  Future<MediaCleanupReport> deleteFiles(Iterable<StoredMediaFile> files);
}

@immutable
class MediaCleanupReport {
  const MediaCleanupReport({
    required this.requestedCount,
    required this.deletedCount,
    required this.orphanedMediaUris,
    this.cause,
  });

  final int requestedCount;
  final int deletedCount;
  final List<String> orphanedMediaUris;
  final Object? cause;

  bool get hasFailures => orphanedMediaUris.isNotEmpty;

  @override
  String toString() {
    return 'MediaCleanupReport('
        'requestedCount: $requestedCount, '
        'deletedCount: $deletedCount, '
        'orphanedMediaUris: $orphanedMediaUris'
        ')';
  }
}

class AndroidMediaStorageService implements MediaStorageService {
  const AndroidMediaStorageService({
    required this.gateway,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final MediaStoreGateway gateway;
  final DateTime Function() _clock;

  @override
  Future<StoredMediaFile> storeAttachment(FeedbackAttachment attachment) async {
    final String fileName = MediaFileNaming.create(
      attachment,
      storedAt: _clock(),
    );
    final String mimeType = MediaFileNaming.mimeTypeFor(attachment);

    try {
      final StoredMediaFile stored = await gateway.storeFile(
        sourcePath: attachment.path,
        fileName: fileName,
        mimeType: mimeType,
      );
      if (!stored.isPermanent) {
        await gateway.deleteFile(stored).catchError((Object _) {});
        throw const MediaFailure(
          'The selected media file was not stored at a permanent location.',
        );
      }
      return stored;
    } on MediaFailure {
      rethrow;
    } on Object catch (error) {
      throw MediaFailure(
        'The selected ${attachment.type.name} could not be stored.',
        cause: error,
      );
    }
  }

  @override
  Future<MediaCleanupReport> deleteFiles(
    Iterable<StoredMediaFile> files,
  ) async {
    final List<StoredMediaFile> uniqueFiles = <StoredMediaFile>[];
    final Set<String> seenUris = <String>{};
    for (final StoredMediaFile file in files) {
      if (seenUris.add(file.uri)) {
        uniqueFiles.add(file);
      }
    }

    int deletedCount = 0;
    Object? firstError;
    final List<String> orphanedMediaUris = <String>[];
    for (final StoredMediaFile file in uniqueFiles) {
      try {
        await gateway.deleteFile(file);
        deletedCount++;
      } on Object catch (error) {
        firstError ??= error;
        orphanedMediaUris.add(file.uri);
      }
    }

    return MediaCleanupReport(
      requestedCount: uniqueFiles.length,
      deletedCount: deletedCount,
      orphanedMediaUris: List<String>.unmodifiable(orphanedMediaUris),
      cause: firstError,
    );
  }
}
