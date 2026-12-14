import 'package:feedback_flow/features/feedback/data/datasources/feedback_local_data_source.dart';
import 'package:feedback_flow/features/feedback/domain/entities/feedback_owner.dart';
import 'package:feedback_flow/features/feedback/domain/entities/saved_feedback.dart';
import 'package:feedback_flow/features/feedback/domain/repositories/feedback_repository.dart';

class FeedbackRepositoryImpl implements FeedbackRepository {
  const FeedbackRepositoryImpl(this._localDataSource);

  final FeedbackLocalDataSource _localDataSource;

  @override
  Future<SavedFeedback> save({
    required FeedbackOwner owner,
    required SavedFeedback feedback,
  }) {
    return _localDataSource.save(owner: owner, feedback: feedback);
  }

  @override
  Future<List<SavedFeedback>> getByOwner(String ownerUid) {
    return _localDataSource.getByOwner(ownerUid);
  }

  @override
  Future<SavedFeedback?> getById({
    required String ownerUid,
    required String feedbackId,
  }) {
    return _localDataSource.getById(ownerUid: ownerUid, feedbackId: feedbackId);
  }
}
