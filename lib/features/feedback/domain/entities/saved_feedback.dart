import 'package:feedback_flow/features/feedback/domain/entities/feedback_attachment.dart';
import 'package:flutter/foundation.dart';

@immutable
class SavedFeedbackMedia {
  const SavedFeedbackMedia({
    required this.id,
    required this.feedbackId,
    required this.fileName,
    required this.type,
    required this.storageUri,
    required this.createdAt,
    this.mimeType,
  });

  final String id;
  final String feedbackId;
  final String fileName;
  final FeedbackAttachmentType type;
  final String? mimeType;
  final String storageUri;
  final DateTime createdAt;

  bool get isImage => type == FeedbackAttachmentType.image;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is SavedFeedbackMedia &&
        other.id == id &&
        other.feedbackId == feedbackId &&
        other.fileName == fileName &&
        other.type == type &&
        other.mimeType == mimeType &&
        other.storageUri == storageUri &&
        other.createdAt == createdAt;
  }

  @override
  int get hashCode => Object.hash(
    id,
    feedbackId,
    fileName,
    type,
    mimeType,
    storageUri,
    createdAt,
  );
}

@immutable
class SavedFeedback {
  const SavedFeedback({
    required this.id,
    required this.ownerUid,
    required this.userName,
    required this.userEmail,
    required this.description,
    required this.createdAt,
    this.contactNumber,
    this.deviceDescription,
    this.media = const <SavedFeedbackMedia>[],
  });

  final String id;
  final String ownerUid;
  final String userName;
  final String userEmail;
  final String? contactNumber;
  final String description;
  final String? deviceDescription;
  final DateTime createdAt;
  final List<SavedFeedbackMedia> media;

  SavedFeedback copyWith({List<SavedFeedbackMedia>? media}) {
    return SavedFeedback(
      id: id,
      ownerUid: ownerUid,
      userName: userName,
      userEmail: userEmail,
      contactNumber: contactNumber,
      description: description,
      deviceDescription: deviceDescription,
      createdAt: createdAt,
      media: media ?? this.media,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is SavedFeedback &&
        other.id == id &&
        other.ownerUid == ownerUid &&
        other.userName == userName &&
        other.userEmail == userEmail &&
        other.contactNumber == contactNumber &&
        other.description == description &&
        other.deviceDescription == deviceDescription &&
        other.createdAt == createdAt &&
        listEquals(other.media, media);
  }

  @override
  int get hashCode => Object.hash(
    id,
    ownerUid,
    userName,
    userEmail,
    contactNumber,
    description,
    deviceDescription,
    createdAt,
    Object.hashAll(media),
  );
}
