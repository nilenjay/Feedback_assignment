import 'package:feedback_flow/core/errors/app_failure.dart';
import 'package:feedback_flow/features/auth/domain/entities/authenticated_user.dart';
import 'package:feedback_flow/features/feedback/domain/entities/feedback_attachment.dart';
import 'package:feedback_flow/features/feedback/domain/entities/feedback_draft.dart';
import 'package:feedback_flow/features/feedback/domain/entities/feedback_draft_validation.dart';
import 'package:feedback_flow/features/feedback/domain/entities/saved_feedback.dart';
import 'package:feedback_flow/features/feedback/domain/services/feedback_device_info_provider.dart';
import 'package:feedback_flow/features/feedback/domain/services/feedback_media_picker.dart';
import 'package:feedback_flow/features/feedback/domain/usecases/submit_feedback.dart';
import 'package:feedback_flow/features/feedback/presentation/bloc/feedback_draft_event.dart';
import 'package:feedback_flow/features/feedback/presentation/bloc/feedback_draft_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class FeedbackDraftBloc extends Bloc<FeedbackDraftEvent, FeedbackDraftState> {
  FeedbackDraftBloc(
    this._deviceInfoProvider,
    this._mediaPicker,
    this._submitFeedback, {
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now,
       super(
         FeedbackDraftState(
           draft: FeedbackDraft(createdAt: (clock ?? DateTime.now)()),
         ),
       ) {
    on<FeedbackDraftStarted>(_onStarted);
    on<FeedbackUserNameChanged>(_onUserNameChanged);
    on<FeedbackUserEmailChanged>(_onUserEmailChanged);
    on<FeedbackContactChanged>(_onContactChanged);
    on<FeedbackDescriptionChanged>(_onDescriptionChanged);
    on<FeedbackImagesPickRequested>(_onImagesPickRequested);
    on<FeedbackVideoPickRequested>(_onVideoPickRequested);
    on<FeedbackAttachmentAdded>(_onAttachmentAdded);
    on<FeedbackAttachmentRemoved>(_onAttachmentRemoved);
    on<FeedbackDeviceInfoLoaded>(_onDeviceInfoLoaded);
    on<FeedbackDeviceInfoLoadFailed>(_onDeviceInfoLoadFailed);
    on<FeedbackUserDetailsValidationRequested>(
      _onUserDetailsValidationRequested,
    );
    on<FeedbackDescriptionValidationRequested>(
      _onDescriptionValidationRequested,
    );
    on<FeedbackSubmissionRequested>(_onSubmissionRequested);
    on<FeedbackDraftReset>(_onDraftReset);
  }

  final FeedbackDeviceInfoProvider _deviceInfoProvider;
  final FeedbackMediaPicker _mediaPicker;
  final SubmitFeedback _submitFeedback;
  final DateTime Function() _clock;

  Future<void> _onStarted(
    FeedbackDraftStarted event,
    Emitter<FeedbackDraftState> emit,
  ) async {
    if (state.draft.deviceDescription != null ||
        state.status == FeedbackDraftStatus.deviceInfoLoading) {
      return;
    }

    emit(state.copyWith(status: FeedbackDraftStatus.deviceInfoLoading));

    try {
      final String description = await _deviceInfoProvider
          .loadDeviceDescription();
      if (isClosed) {
        return;
      }
      add(FeedbackDeviceInfoLoaded(description));
    } on Object catch (_) {
      if (isClosed) {
        return;
      }
      add(
        const FeedbackDeviceInfoLoadFailed(
          'Device details could not be loaded. You can still continue.',
        ),
      );
    }
  }

  void _onUserNameChanged(
    FeedbackUserNameChanged event,
    Emitter<FeedbackDraftState> emit,
  ) {
    if (state.isBusy) {
      return;
    }
    final FeedbackDraft draft = state.draft.copyWith(userName: event.value);
    if (draft == state.draft) {
      return;
    }
    emit(
      state.copyWith(
        draft: draft,
        status: FeedbackDraftStatus.updated,
        errors: state.errors.copyWith(clearName: true),
        clearValidatedStep: true,
        clearMessage: true,
      ),
    );
  }

  void _onUserEmailChanged(
    FeedbackUserEmailChanged event,
    Emitter<FeedbackDraftState> emit,
  ) {
    if (state.isBusy) {
      return;
    }
    final FeedbackDraft draft = state.draft.copyWith(userEmail: event.value);
    if (draft == state.draft) {
      return;
    }
    emit(
      state.copyWith(
        draft: draft,
        status: FeedbackDraftStatus.updated,
        errors: state.errors.copyWith(clearEmail: true),
        clearValidatedStep: true,
        clearMessage: true,
      ),
    );
  }

  void _onContactChanged(
    FeedbackContactChanged event,
    Emitter<FeedbackDraftState> emit,
  ) {
    if (state.isBusy) {
      return;
    }
    final FeedbackDraft draft = state.draft.copyWith(
      contactNumber: event.value,
    );
    if (draft == state.draft) {
      return;
    }
    emit(
      state.copyWith(
        draft: draft,
        status: FeedbackDraftStatus.updated,
        errors: state.errors.copyWith(clearContact: true),
        clearValidatedStep: true,
        clearMessage: true,
      ),
    );
  }

  void _onDescriptionChanged(
    FeedbackDescriptionChanged event,
    Emitter<FeedbackDraftState> emit,
  ) {
    if (state.isBusy) {
      return;
    }
    final FeedbackDraft draft = state.draft.copyWith(description: event.value);
    if (draft == state.draft) {
      return;
    }
    emit(
      state.copyWith(
        draft: draft,
        status: FeedbackDraftStatus.updated,
        errors: state.errors.copyWith(clearDescription: true),
        clearValidatedStep: true,
        clearMessage: true,
      ),
    );
  }

  Future<void> _onImagesPickRequested(
    FeedbackImagesPickRequested event,
    Emitter<FeedbackDraftState> emit,
  ) async {
    if (state.isBusy) {
      return;
    }

    final int remaining =
        FeedbackDraft.maxAttachments - state.draft.attachments.length;
    if (remaining <= 0) {
      emit(
        state.copyWith(
          message:
              'You can attach up to ${FeedbackDraft.maxAttachments} files.',
          messageIsError: true,
        ),
      );
      return;
    }

    emit(
      state.copyWith(
        status: FeedbackDraftStatus.pickingMedia,
        clearMessage: true,
      ),
    );

    try {
      final List<FeedbackAttachment> picked = await _mediaPicker.pickImages(
        limit: remaining,
      );
      if (isClosed) {
        return;
      }
      if (picked.isEmpty) {
        emit(state.copyWith(status: FeedbackDraftStatus.updated));
        return;
      }
      _mergeAndEmit(picked, emit);
    } on MediaFailure catch (failure) {
      if (isClosed) {
        return;
      }
      emit(
        state.copyWith(
          status: FeedbackDraftStatus.updated,
          message: failure.message,
          messageIsError: true,
        ),
      );
    } on Object catch (_) {
      if (isClosed) {
        return;
      }
      emit(
        state.copyWith(
          status: FeedbackDraftStatus.updated,
          message: 'Media could not be selected. Please try again.',
          messageIsError: true,
        ),
      );
    }
  }

  Future<void> _onVideoPickRequested(
    FeedbackVideoPickRequested event,
    Emitter<FeedbackDraftState> emit,
  ) async {
    if (state.isBusy) {
      return;
    }

    if (state.draft.attachments.length >= FeedbackDraft.maxAttachments) {
      emit(
        state.copyWith(
          message:
              'You can attach up to ${FeedbackDraft.maxAttachments} files.',
          messageIsError: true,
        ),
      );
      return;
    }

    emit(
      state.copyWith(
        status: FeedbackDraftStatus.pickingMedia,
        clearMessage: true,
      ),
    );

    try {
      final FeedbackAttachment? video = await _mediaPicker.pickVideo();
      if (isClosed) {
        return;
      }
      if (video == null) {
        emit(state.copyWith(status: FeedbackDraftStatus.updated));
        return;
      }
      _mergeAndEmit(<FeedbackAttachment>[video], emit);
    } on MediaFailure catch (failure) {
      if (isClosed) {
        return;
      }
      emit(
        state.copyWith(
          status: FeedbackDraftStatus.updated,
          message: failure.message,
          messageIsError: true,
        ),
      );
    } on Object catch (_) {
      if (isClosed) {
        return;
      }
      emit(
        state.copyWith(
          status: FeedbackDraftStatus.updated,
          message: 'The video could not be selected. Please try again.',
          messageIsError: true,
        ),
      );
    }
  }

  void _onAttachmentAdded(
    FeedbackAttachmentAdded event,
    Emitter<FeedbackDraftState> emit,
  ) {
    if (state.isBusy) {
      return;
    }
    _mergeAndEmit(<FeedbackAttachment>[event.attachment], emit);
  }

  void _onAttachmentRemoved(
    FeedbackAttachmentRemoved event,
    Emitter<FeedbackDraftState> emit,
  ) {
    if (state.isBusy) {
      return;
    }

    final List<FeedbackAttachment> remaining = state.draft.attachments
        .where(
          (FeedbackAttachment attachment) =>
              attachment.id != event.attachmentId,
        )
        .toList(growable: false);

    if (remaining.length == state.draft.attachments.length) {
      return;
    }

    emit(
      state.copyWith(
        draft: state.draft.copyWith(
          attachments: List<FeedbackAttachment>.unmodifiable(remaining),
        ),
        status: FeedbackDraftStatus.updated,
        clearValidatedStep: true,
        clearMessage: true,
      ),
    );
  }

  void _onDeviceInfoLoaded(
    FeedbackDeviceInfoLoaded event,
    Emitter<FeedbackDraftState> emit,
  ) {
    final bool isOnlyLoadingDeviceInfo =
        state.status == FeedbackDraftStatus.initial ||
        state.status == FeedbackDraftStatus.deviceInfoLoading;

    emit(
      state.copyWith(
        draft: state.draft.copyWith(deviceDescription: event.description),
        status: isOnlyLoadingDeviceInfo
            ? FeedbackDraftStatus.deviceInfoLoaded
            : state.status,
      ),
    );
  }

  void _onDeviceInfoLoadFailed(
    FeedbackDeviceInfoLoadFailed event,
    Emitter<FeedbackDraftState> emit,
  ) {
    emit(
      state.copyWith(
        status: state.status == FeedbackDraftStatus.deviceInfoLoading
            ? FeedbackDraftStatus.updated
            : state.status,
        message: event.message,
        messageIsError: false,
      ),
    );
  }

  void _onUserDetailsValidationRequested(
    FeedbackUserDetailsValidationRequested event,
    Emitter<FeedbackDraftState> emit,
  ) {
    if (state.isBusy) {
      return;
    }
    final FeedbackDraft draft = state.draft.copyWith(
      userName: state.draft.userName.trim(),
      userEmail: state.draft.userEmail.trim(),
      contactNumber: state.draft.contactNumber.trim(),
    );
    final FeedbackDraftErrors errors =
        FeedbackDraftValidator.validateUserDetails(draft);

    if (errors.hasErrors) {
      emit(
        state.copyWith(
          draft: draft,
          status: FeedbackDraftStatus.validationFailure,
          errors: errors,
          clearValidatedStep: true,
          clearMessage: true,
        ),
      );
      return;
    }

    emit(
      state.copyWith(
        draft: draft,
        status: FeedbackDraftStatus.updated,
        errors: FeedbackDraftErrors.empty,
        validatedStep: FeedbackStep.userDetails,
        clearMessage: true,
      ),
    );
  }

  void _onDescriptionValidationRequested(
    FeedbackDescriptionValidationRequested event,
    Emitter<FeedbackDraftState> emit,
  ) {
    if (state.isBusy) {
      return;
    }
    final FeedbackDraft draft = state.draft.copyWith(
      description: state.draft.description.trim(),
    );
    final FeedbackDraftErrors errors =
        FeedbackDraftValidator.validateDescription(draft);

    if (errors.hasErrors) {
      emit(
        state.copyWith(
          draft: draft,
          status: FeedbackDraftStatus.validationFailure,
          errors: errors,
          clearValidatedStep: true,
          clearMessage: true,
        ),
      );
      return;
    }

    emit(
      state.copyWith(
        draft: draft,
        status: FeedbackDraftStatus.updated,
        errors: FeedbackDraftErrors.empty,
        validatedStep: FeedbackStep.description,
        clearMessage: true,
      ),
    );
  }

  Future<void> _onSubmissionRequested(
    FeedbackSubmissionRequested event,
    Emitter<FeedbackDraftState> emit,
  ) async {
    if (state.isSubmitting || state.isSubmissionSuccess) {
      return;
    }

    final FeedbackDraft draft = state.draft.normalized();
    final FeedbackDraftErrors errors = FeedbackDraftValidator.validateAll(
      draft,
    );

    if (errors.hasErrors) {
      emit(
        state.copyWith(
          draft: draft,
          status: FeedbackDraftStatus.validationFailure,
          errors: errors,
          clearValidatedStep: true,
          message: 'Review the highlighted details before submitting.',
          messageIsError: true,
          clearSavedFeedback: true,
          orphanedMediaUris: const <String>[],
        ),
      );
      return;
    }

    final AuthenticatedUser owner = event.owner;
    if (owner.id.trim().isEmpty || owner.email.trim().isEmpty) {
      emit(
        state.copyWith(
          status: FeedbackDraftStatus.submissionFailure,
          errors: FeedbackDraftErrors.empty,
          message:
              'Your session could not be verified. Sign in again and retry.',
          messageIsError: true,
          clearSavedFeedback: true,
          orphanedMediaUris: const <String>[],
        ),
      );
      return;
    }

    emit(
      state.copyWith(
        draft: draft.copyWith(ownerUid: owner.id.trim()),
        status: FeedbackDraftStatus.submissionInProgress,
        errors: FeedbackDraftErrors.empty,
        clearValidatedStep: true,
        clearMessage: true,
        clearSavedFeedback: true,
        orphanedMediaUris: const <String>[],
      ),
    );

    try {
      final SavedFeedback saved = await _submitFeedback(
        owner: owner,
        draft: draft,
      );
      if (isClosed) {
        return;
      }

      emit(
        state.copyWith(
          draft: draft.copyWith(ownerUid: saved.ownerUid),
          status: FeedbackDraftStatus.submissionSuccess,
          errors: FeedbackDraftErrors.empty,
          savedFeedback: saved,
          message: 'Your feedback was saved on this device.',
          messageIsError: false,
          orphanedMediaUris: const <String>[],
        ),
      );
    } on SubmissionFailure catch (failure) {
      if (isClosed) {
        return;
      }
      emit(
        state.copyWith(
          status: FeedbackDraftStatus.submissionFailure,
          errors: FeedbackDraftErrors.empty,
          message: failure.message,
          messageIsError: true,
          clearSavedFeedback: true,
          orphanedMediaUris: failure.orphanedMediaUris,
        ),
      );
    } on AppFailure catch (failure) {
      if (isClosed) {
        return;
      }
      emit(
        state.copyWith(
          status: FeedbackDraftStatus.submissionFailure,
          errors: FeedbackDraftErrors.empty,
          message: failure.message,
          messageIsError: true,
          clearSavedFeedback: true,
          orphanedMediaUris: const <String>[],
        ),
      );
    } on Object catch (_) {
      if (isClosed) {
        return;
      }
      emit(
        state.copyWith(
          status: FeedbackDraftStatus.submissionFailure,
          errors: FeedbackDraftErrors.empty,
          message: 'Your feedback could not be saved. Please try again.',
          messageIsError: true,
          clearSavedFeedback: true,
          orphanedMediaUris: const <String>[],
        ),
      );
    }
  }

  void _onDraftReset(
    FeedbackDraftReset event,
    Emitter<FeedbackDraftState> emit,
  ) {
    if (state.isSubmitting) {
      return;
    }
    emit(FeedbackDraftState(draft: FeedbackDraft(createdAt: _clock())));
    add(const FeedbackDraftStarted());
  }

  void _mergeAndEmit(
    Iterable<FeedbackAttachment> incoming,
    Emitter<FeedbackDraftState> emit,
  ) {
    final _AttachmentMergeResult result = _mergeAttachments(
      state.draft,
      incoming,
    );
    final String? message = _mergeMessage(result);

    emit(
      state.copyWith(
        draft: result.draft,
        status: FeedbackDraftStatus.updated,
        clearValidatedStep: true,
        message: message,
        messageIsError: message != null,
        clearMessage: message == null,
      ),
    );
  }

  _AttachmentMergeResult _mergeAttachments(
    FeedbackDraft draft,
    Iterable<FeedbackAttachment> incoming,
  ) {
    final List<FeedbackAttachment> merged = List<FeedbackAttachment>.of(
      draft.attachments,
    );
    final Set<String> knownPaths = merged
        .map(
          (FeedbackAttachment attachment) =>
              attachment.path.trim().toLowerCase(),
        )
        .where((String path) => path.isNotEmpty)
        .toSet();

    int added = 0;
    int duplicates = 0;
    int overflow = 0;

    for (final FeedbackAttachment attachment in incoming) {
      final String path = attachment.path.trim();
      if (path.isEmpty) {
        continue;
      }

      final String key = path.toLowerCase();
      if (knownPaths.contains(key)) {
        duplicates++;
        continue;
      }
      if (merged.length >= FeedbackDraft.maxAttachments) {
        overflow++;
        continue;
      }

      knownPaths.add(key);
      merged.add(attachment);
      added++;
    }

    return _AttachmentMergeResult(
      draft: draft.copyWith(
        attachments: List<FeedbackAttachment>.unmodifiable(merged),
      ),
      added: added,
      duplicates: duplicates,
      overflow: overflow,
    );
  }

  String? _mergeMessage(_AttachmentMergeResult result) {
    if (result.overflow > 0) {
      return 'You can attach up to ${FeedbackDraft.maxAttachments} files.';
    }
    if (result.duplicates > 0 && result.added == 0) {
      return 'Those files are already attached.';
    }
    if (result.duplicates > 0) {
      return '${result.duplicates} duplicate '
          '${result.duplicates == 1 ? 'file was' : 'files were'} skipped.';
    }
    return null;
  }
}

class _AttachmentMergeResult {
  const _AttachmentMergeResult({
    required this.draft,
    required this.added,
    required this.duplicates,
    required this.overflow,
  });

  final FeedbackDraft draft;
  final int added;
  final int duplicates;
  final int overflow;
}
