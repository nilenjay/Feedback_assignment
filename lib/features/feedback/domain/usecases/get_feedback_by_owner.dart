import 'package:feedback_flow/features/feedback/domain/entities/saved_feedback.dart';
import 'package:feedback_flow/features/feedback/domain/repositories/feedback_repository.dart';

class GetFeedbackByOwner {
  const GetFeedbackByOwner(this._repository);

  final FeedbackRepository _repository;

  Future<List<SavedFeedback>> call(String ownerUid) {
    return _repository.getByOwner(ownerUid);
  }
}
