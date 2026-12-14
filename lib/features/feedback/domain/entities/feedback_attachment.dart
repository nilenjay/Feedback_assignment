import 'package:flutter/foundation.dart';

enum FeedbackAttachmentType { image, video }

@immutable
class FeedbackAttachment {
  const FeedbackAttachment({
    required this.id,
    required this.path,
    required this.name,
    required this.type,
    this.sizeBytes,
  });

  final String id;
  final String path;
  final String name;
  final FeedbackAttachmentType type;
  final int? sizeBytes;

  bool get isImage => type == FeedbackAttachmentType.image;

  bool get isVideo => type == FeedbackAttachmentType.video;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is FeedbackAttachment &&
        other.id == id &&
        other.path == path &&
        other.name == name &&
        other.type == type &&
        other.sizeBytes == sizeBytes;
  }

  @override
  int get hashCode => Object.hash(id, path, name, type, sizeBytes);
}
