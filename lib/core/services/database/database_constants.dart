abstract final class DatabaseConstants {
  static const String fileName = 'feedback_flow.db';
  static const int schemaVersion = 1;

  static const String deviceOwnersTable = 'device_owners';
  static const String feedbackTable = 'feedback';
  static const String feedbackMediaTable = 'feedback_media';

  static const String feedbackOwnerUidIndex = 'idx_feedback_owner_uid';
  static const String feedbackCreatedAtIndex = 'idx_feedback_created_at';
  static const String feedbackMediaFeedbackIdIndex =
      'idx_feedback_media_feedback_id';
}
