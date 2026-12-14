import 'package:feedback_flow/features/feedback/domain/entities/feedback_owner.dart';
import 'package:feedback_flow/features/feedback/domain/entities/saved_feedback.dart';

abstract interface class FeedbackRepository {
  Future<SavedFeedback> save({
    required FeedbackOwner owner,
    required SavedFeedback feedback,
  });

  Future<List<SavedFeedback>> getByOwner(String ownerUid);

  Future<SavedFeedback?> getById({
    required String ownerUid,
    required String feedbackId,
  });
}
