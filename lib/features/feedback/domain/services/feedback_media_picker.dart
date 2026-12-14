import 'package:feedback_flow/features/feedback/domain/entities/feedback_attachment.dart';

abstract interface class FeedbackMediaPicker {
  Future<List<FeedbackAttachment>> pickImages({required int limit});

  Future<FeedbackAttachment?> pickVideo();
}
