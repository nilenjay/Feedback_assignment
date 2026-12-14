import 'package:feedback_flow/core/services/media/stored_media_file.dart';
import 'package:flutter/services.dart';

abstract interface class MediaStoreGateway {
  Future<StoredMediaFile> storeFile({
    required String sourcePath,
    required String fileName,
    required String mimeType,
  });

  Future<void> deleteFile(StoredMediaFile file);
}

class MethodChannelMediaStoreGateway implements MediaStoreGateway {
  const MethodChannelMediaStoreGateway({
    this.channel = const MethodChannel('feedback_flow/media_store'),
  });

  final MethodChannel channel;

  @override
  Future<StoredMediaFile> storeFile({
    required String sourcePath,
    required String fileName,
    required String mimeType,
  }) async {
    final Map<String, Object?>? response = await channel
        .invokeMapMethod<String, Object?>('storeFile', <String, Object?>{
          'sourcePath': sourcePath,
          'fileName': fileName,
          'mimeType': mimeType,
        });
    if (response == null) {
      throw PlatformException(
        code: 'media_store_empty_response',
        message: 'The Android media store returned no file information.',
      );
    }

    final String? uri = response['uri'] as String?;
    final String? storedFileName = response['fileName'] as String?;
    final String? storedMimeType = response['mimeType'] as String?;
    final String? locationName = response['location'] as String?;
    if (uri == null ||
        uri.isEmpty ||
        storedFileName == null ||
        storedFileName.isEmpty ||
        storedMimeType == null ||
        storedMimeType.isEmpty ||
        locationName == null) {
      throw PlatformException(
        code: 'media_store_invalid_response',
        message:
            'The Android media store returned incomplete file information.',
      );
    }

    final MediaStorageLocation location = switch (locationName) {
      'mediaStoreDownloads' => MediaStorageLocation.mediaStoreDownloads,
      'appPrivate' => MediaStorageLocation.appPrivate,
      _ => throw PlatformException(
        code: 'media_store_invalid_location',
        message: 'The Android media store returned an unknown location.',
      ),
    };

    return StoredMediaFile(
      uri: uri,
      fileName: storedFileName,
      mimeType: storedMimeType,
      location: location,
    );
  }

  @override
  Future<void> deleteFile(StoredMediaFile file) async {
    await channel.invokeMethod<void>('deleteFile', <String, Object?>{
      'uri': file.uri,
      'location': file.location.name,
    });
  }
}
