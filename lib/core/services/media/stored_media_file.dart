import 'package:flutter/foundation.dart';

enum MediaStorageLocation { mediaStoreDownloads, appPrivate }

@immutable
class StoredMediaFile {
  const StoredMediaFile({
    required this.uri,
    required this.fileName,
    required this.mimeType,
    required this.location,
  });

  final String uri;
  final String fileName;
  final String mimeType;
  final MediaStorageLocation location;

  bool get isPermanent =>
      uri.startsWith('content://') || uri.startsWith('file://');

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is StoredMediaFile &&
        other.uri == uri &&
        other.fileName == fileName &&
        other.mimeType == mimeType &&
        other.location == location;
  }

  @override
  int get hashCode => Object.hash(uri, fileName, mimeType, location);
}
