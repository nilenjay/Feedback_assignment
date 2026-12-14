import 'package:feedback_flow/features/feedback/domain/entities/feedback_attachment.dart';
import 'package:flutter/foundation.dart';

@immutable
class FeedbackDraft {
  const FeedbackDraft({
    required this.createdAt,
    this.userName = '',
    this.userEmail = '',
    this.contactNumber = '',
    this.description = '',
    this.attachments = const <FeedbackAttachment>[],
    this.deviceDescription,
    this.ownerUid,
  });

  static const int maxAttachments = 5;

  final String userName;
  final String userEmail;
  final String contactNumber;
  final String description;
  final List<FeedbackAttachment> attachments;
  final String? deviceDescription;
  final DateTime createdAt;
  final String? ownerUid;

  FeedbackDraft copyWith({
    String? userName,
    String? userEmail,
    String? contactNumber,
    String? description,
    List<FeedbackAttachment>? attachments,
    String? deviceDescription,
    DateTime? createdAt,
    String? ownerUid,
  }) {
    return FeedbackDraft(
      userName: userName ?? this.userName,
      userEmail: userEmail ?? this.userEmail,
      contactNumber: contactNumber ?? this.contactNumber,
      description: description ?? this.description,
      attachments: attachments ?? this.attachments,
      deviceDescription: deviceDescription ?? this.deviceDescription,
      createdAt: createdAt ?? this.createdAt,
      ownerUid: ownerUid ?? this.ownerUid,
    );
  }

  FeedbackDraft normalized() {
    return copyWith(
      userName: userName.trim(),
      userEmail: userEmail.trim(),
      contactNumber: contactNumber.trim(),
      description: description.trim(),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is FeedbackDraft &&
        other.userName == userName &&
        other.userEmail == userEmail &&
        other.contactNumber == contactNumber &&
        other.description == description &&
        listEquals(other.attachments, attachments) &&
        other.deviceDescription == deviceDescription &&
        other.createdAt == createdAt &&
        other.ownerUid == ownerUid;
  }

  @override
  int get hashCode => Object.hash(
    userName,
    userEmail,
    contactNumber,
    description,
    Object.hashAll(attachments),
    deviceDescription,
    createdAt,
    ownerUid,
  );
}
