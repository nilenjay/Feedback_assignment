import 'package:feedback_flow/features/feedback/domain/entities/feedback_attachment.dart';
import 'package:feedback_flow/features/feedback/domain/entities/saved_feedback.dart';

class FeedbackMediaModel {
  const FeedbackMediaModel({
    required this.id,
    required this.feedbackId,
    required this.fileName,
    required this.type,
    required this.storageUri,
    required this.createdAt,
    this.mimeType,
  });

  factory FeedbackMediaModel.fromDomain(SavedFeedbackMedia media) {
    return FeedbackMediaModel(
      id: media.id,
      feedbackId: media.feedbackId,
      fileName: media.fileName,
      type: media.type,
      mimeType: media.mimeType,
      storageUri: media.storageUri,
      createdAt: media.createdAt,
    );
  }

  factory FeedbackMediaModel.fromRow(Map<String, Object?> row) {
    return FeedbackMediaModel(
      id: row['id']! as String,
      feedbackId: row['feedback_id']! as String,
      fileName: row['file_name']! as String,
      type: _typeFromDatabase(row['media_type']! as String),
      mimeType: row['mime_type'] as String?,
      storageUri: row['storage_uri']! as String,
      createdAt: DateTime.parse(row['created_at']! as String).toUtc(),
    );
  }

  final String id;
  final String feedbackId;
  final String fileName;
  final FeedbackAttachmentType type;
  final String? mimeType;
  final String storageUri;
  final DateTime createdAt;

  Map<String, Object?> toDatabaseMap() {
    return <String, Object?>{
      'id': id,
      'feedback_id': feedbackId,
      'file_name': fileName,
      'media_type': type.name,
      'mime_type': mimeType,
      'storage_uri': storageUri,
      'created_at': createdAt.toUtc().toIso8601String(),
    };
  }

  SavedFeedbackMedia toDomain() {
    return SavedFeedbackMedia(
      id: id,
      feedbackId: feedbackId,
      fileName: fileName,
      type: type,
      mimeType: mimeType,
      storageUri: storageUri,
      createdAt: createdAt,
    );
  }

  static FeedbackAttachmentType _typeFromDatabase(String value) {
    return switch (value) {
      'image' => FeedbackAttachmentType.image,
      'video' => FeedbackAttachmentType.video,
      _ => throw FormatException('Unsupported feedback media type: $value'),
    };
  }
}
