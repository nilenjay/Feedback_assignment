import 'package:feedback_flow/features/feedback/domain/entities/saved_feedback.dart';

class FeedbackModel {
  const FeedbackModel({
    required this.id,
    required this.ownerUid,
    required this.userName,
    required this.userEmail,
    required this.description,
    required this.createdAt,
    this.contactNumber,
    this.deviceDescription,
  });

  factory FeedbackModel.fromDomain(SavedFeedback feedback) {
    return FeedbackModel(
      id: feedback.id,
      ownerUid: feedback.ownerUid,
      userName: feedback.userName,
      userEmail: feedback.userEmail,
      contactNumber: feedback.contactNumber,
      description: feedback.description,
      deviceDescription: feedback.deviceDescription,
      createdAt: feedback.createdAt,
    );
  }

  factory FeedbackModel.fromRow(Map<String, Object?> row) {
    return FeedbackModel(
      id: row['id']! as String,
      ownerUid: row['owner_uid']! as String,
      userName: row['user_name']! as String,
      userEmail: row['user_email']! as String,
      contactNumber: row['contact'] as String?,
      description: row['description']! as String,
      deviceDescription: row['device_description'] as String?,
      createdAt: DateTime.parse(row['created_at']! as String).toUtc(),
    );
  }

  final String id;
  final String ownerUid;
  final String userName;
  final String userEmail;
  final String? contactNumber;
  final String description;
  final String? deviceDescription;
  final DateTime createdAt;

  Map<String, Object?> toDatabaseMap() {
    return <String, Object?>{
      'id': id,
      'owner_uid': ownerUid,
      'user_name': userName,
      'user_email': userEmail,
      'contact': contactNumber,
      'description': description,
      'device_description': deviceDescription,
      'created_at': createdAt.toUtc().toIso8601String(),
    };
  }

  SavedFeedback toDomain({required List<SavedFeedbackMedia> media}) {
    return SavedFeedback(
      id: id,
      ownerUid: ownerUid,
      userName: userName,
      userEmail: userEmail,
      contactNumber: contactNumber,
      description: description,
      deviceDescription: deviceDescription,
      createdAt: createdAt,
      media: List<SavedFeedbackMedia>.unmodifiable(media),
    );
  }
}
