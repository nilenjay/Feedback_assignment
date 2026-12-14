import 'package:feedback_flow/features/feedback/domain/entities/feedback_draft.dart';
import 'package:feedback_flow/features/feedback/domain/entities/feedback_draft_validation.dart';
import 'package:feedback_flow/features/feedback/domain/entities/saved_feedback.dart';
import 'package:flutter/foundation.dart';

enum FeedbackDraftStatus {
  initial,
  updated,
  validationFailure,
  deviceInfoLoading,
  deviceInfoLoaded,
  pickingMedia,
  submissionInProgress,
  submissionSuccess,
  submissionFailure,
}

enum FeedbackStep { userDetails, description, media }

@immutable
class FeedbackDraftState {
  const FeedbackDraftState({
    required this.draft,
    this.status = FeedbackDraftStatus.initial,
    this.errors = FeedbackDraftErrors.empty,
    this.validatedStep,
    this.message,
    this.messageIsError = false,
    this.savedFeedback,
    this.orphanedMediaUris = const <String>[],
  });

  final FeedbackDraft draft;
  final FeedbackDraftStatus status;
  final FeedbackDraftErrors errors;
  final FeedbackStep? validatedStep;
  final String? message;
  final bool messageIsError;
  final SavedFeedback? savedFeedback;
  final List<String> orphanedMediaUris;

  bool get isDeviceInfoLoading =>
      status == FeedbackDraftStatus.deviceInfoLoading;

  bool get isPickingMedia => status == FeedbackDraftStatus.pickingMedia;

  bool get isSubmitting => status == FeedbackDraftStatus.submissionInProgress;

  bool get isSubmissionSuccess =>
      status == FeedbackDraftStatus.submissionSuccess && savedFeedback != null;

  bool get hasSubmissionFailed =>
      status == FeedbackDraftStatus.submissionFailure;

  bool get isBusy => isPickingMedia || isSubmitting;

  FeedbackDraftState copyWith({
    FeedbackDraft? draft,
    FeedbackDraftStatus? status,
    FeedbackDraftErrors? errors,
    FeedbackStep? validatedStep,
    String? message,
    bool? messageIsError,
    SavedFeedback? savedFeedback,
    List<String>? orphanedMediaUris,
    bool clearValidatedStep = false,
    bool clearMessage = false,
    bool clearSavedFeedback = false,
  }) {
    return FeedbackDraftState(
      draft: draft ?? this.draft,
      status: status ?? this.status,
      errors: errors ?? this.errors,
      validatedStep: clearValidatedStep
          ? null
          : validatedStep ?? this.validatedStep,
      message: clearMessage ? null : message ?? this.message,
      messageIsError: clearMessage
          ? false
          : messageIsError ?? this.messageIsError,
      savedFeedback: clearSavedFeedback
          ? null
          : savedFeedback ?? this.savedFeedback,
      orphanedMediaUris: orphanedMediaUris ?? this.orphanedMediaUris,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is FeedbackDraftState &&
        other.draft == draft &&
        other.status == status &&
        other.errors == errors &&
        other.validatedStep == validatedStep &&
        other.message == message &&
        other.messageIsError == messageIsError &&
        other.savedFeedback == savedFeedback &&
        listEquals(other.orphanedMediaUris, orphanedMediaUris);
  }

  @override
  int get hashCode => Object.hash(
    draft,
    status,
    errors,
    validatedStep,
    message,
    messageIsError,
    savedFeedback,
    Object.hashAll(orphanedMediaUris),
  );
}
