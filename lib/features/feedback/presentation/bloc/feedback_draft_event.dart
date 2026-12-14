import 'package:feedback_flow/features/auth/domain/entities/authenticated_user.dart';
import 'package:feedback_flow/features/feedback/domain/entities/feedback_attachment.dart';

sealed class FeedbackDraftEvent {
  const FeedbackDraftEvent();
}

final class FeedbackDraftStarted extends FeedbackDraftEvent {
  const FeedbackDraftStarted();
}

final class FeedbackUserNameChanged extends FeedbackDraftEvent {
  const FeedbackUserNameChanged(this.value);

  final String value;
}

final class FeedbackUserEmailChanged extends FeedbackDraftEvent {
  const FeedbackUserEmailChanged(this.value);

  final String value;
}

final class FeedbackContactChanged extends FeedbackDraftEvent {
  const FeedbackContactChanged(this.value);

  final String value;
}

final class FeedbackDescriptionChanged extends FeedbackDraftEvent {
  const FeedbackDescriptionChanged(this.value);

  final String value;
}

final class FeedbackImagesPickRequested extends FeedbackDraftEvent {
  const FeedbackImagesPickRequested();
}

final class FeedbackVideoPickRequested extends FeedbackDraftEvent {
  const FeedbackVideoPickRequested();
}

final class FeedbackAttachmentAdded extends FeedbackDraftEvent {
  const FeedbackAttachmentAdded(this.attachment);

  final FeedbackAttachment attachment;
}

final class FeedbackAttachmentRemoved extends FeedbackDraftEvent {
  const FeedbackAttachmentRemoved(this.attachmentId);

  final String attachmentId;
}

final class FeedbackDeviceInfoLoaded extends FeedbackDraftEvent {
  const FeedbackDeviceInfoLoaded(this.description);

  final String description;
}

final class FeedbackDeviceInfoLoadFailed extends FeedbackDraftEvent {
  const FeedbackDeviceInfoLoadFailed(this.message);

  final String message;
}

final class FeedbackUserDetailsValidationRequested extends FeedbackDraftEvent {
  const FeedbackUserDetailsValidationRequested();
}

final class FeedbackDescriptionValidationRequested extends FeedbackDraftEvent {
  const FeedbackDescriptionValidationRequested();
}

final class FeedbackSubmissionRequested extends FeedbackDraftEvent {
  const FeedbackSubmissionRequested(this.owner);

  final AuthenticatedUser owner;
}

final class FeedbackDraftReset extends FeedbackDraftEvent {
  const FeedbackDraftReset();
}
