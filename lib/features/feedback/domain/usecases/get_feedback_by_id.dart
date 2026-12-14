import 'package:feedback_flow/features/feedback/domain/entities/saved_feedback.dart';
import 'package:feedback_flow/features/feedback/domain/repositories/feedback_repository.dart';

class GetFeedbackById {
  const GetFeedbackById(this._repository);

  final FeedbackRepository _repository;

  Future<SavedFeedback?> call({
    required String ownerUid,
    required String feedbackId,
  }) {
    return _repository.getById(ownerUid: ownerUid, feedbackId: feedbackId);
  }
}
