import 'dart:math';

import 'package:feedback_flow/core/errors/app_failure.dart';
import 'package:feedback_flow/core/services/media/media_storage_service.dart';
import 'package:feedback_flow/core/services/media/stored_media_file.dart';
import 'package:feedback_flow/features/auth/domain/entities/authenticated_user.dart';
import 'package:feedback_flow/features/feedback/domain/entities/feedback_attachment.dart';
import 'package:feedback_flow/features/feedback/domain/entities/feedback_draft.dart';
import 'package:feedback_flow/features/feedback/domain/entities/feedback_owner.dart';
import 'package:feedback_flow/features/feedback/domain/entities/saved_feedback.dart';
import 'package:feedback_flow/features/feedback/domain/repositories/feedback_repository.dart';

class SubmitFeedback {
  SubmitFeedback({
    required this.repository,
    required this.mediaStorage,
    DateTime Function()? clock,
    String Function()? idGenerator,
  }) : _clock = clock ?? DateTime.now,
       _idGenerator = idGenerator ?? _defaultId;

  final FeedbackRepository repository;
  final MediaStorageService mediaStorage;
  final DateTime Function() _clock;
  final String Function() _idGenerator;

  static final Random _random = Random.secure();

  Future<SavedFeedback> call({
    required AuthenticatedUser owner,
    required FeedbackDraft draft,
  }) async {
    final FeedbackDraft normalized = draft.normalized();
    _validate(owner, normalized);

    final DateTime now = _clock().toUtc();
    final String feedbackId = _idGenerator();
    final List<_StoredAttachment> storedAttachments = <_StoredAttachment>[];

    try {
      for (final FeedbackAttachment attachment in normalized.attachments) {
        final StoredMediaFile stored = await mediaStorage.storeAttachment(
          attachment,
        );
        storedAttachments.add(
          _StoredAttachment(attachment: attachment, stored: stored),
        );
      }
    } on Object catch (error, stackTrace) {
      final MediaCleanupReport cleanup = await _cleanup(storedAttachments);
      Error.throwWithStackTrace(
        SubmissionFailure(
          error is AppFailure
              ? error.message
              : 'The selected media could not be stored.',
          cause: error,
          orphanedMediaUris: cleanup.orphanedMediaUris,
          cleanupSucceeded: !cleanup.hasFailures,
        ),
        stackTrace,
      );
    }

    final List<SavedFeedbackMedia> storedMedia = storedAttachments
        .map(
          (_StoredAttachment item) => SavedFeedbackMedia(
            id: _idGenerator(),
            feedbackId: feedbackId,
            fileName: item.stored.fileName,
            type: item.attachment.type,
            mimeType: item.stored.mimeType,
            storageUri: item.stored.uri,
            createdAt: now,
          ),
        )
        .toList(growable: false);

    final SavedFeedback feedback = SavedFeedback(
      id: feedbackId,
      ownerUid: owner.id.trim(),
      userName: normalized.userName,
      userEmail: normalized.userEmail,
      contactNumber: _nullIfBlank(normalized.contactNumber),
      description: normalized.description,
      deviceDescription: _nullIfBlank(normalized.deviceDescription),
      createdAt: now,
      media: List<SavedFeedbackMedia>.unmodifiable(storedMedia),
    );

    final FeedbackOwner feedbackOwner = FeedbackOwner(
      uid: owner.id.trim(),
      email: owner.email.trim(),
      displayName: _ownerDisplayName(owner),
      lastSeenAt: now,
    );

    try {
      final SavedFeedback saved = await repository.save(
        owner: feedbackOwner,
        feedback: feedback,
      );
      return saved;
    } on Object catch (error, stackTrace) {
      final MediaCleanupReport cleanup = await _cleanup(storedAttachments);
      Error.throwWithStackTrace(
        SubmissionFailure(
          'The feedback could not be saved. Please try again.',
          cause: error,
          orphanedMediaUris: cleanup.orphanedMediaUris,
          cleanupSucceeded: !cleanup.hasFailures,
        ),
        stackTrace,
      );
    }
  }

  void _validate(AuthenticatedUser owner, FeedbackDraft draft) {
    if (owner.id.trim().isEmpty || owner.email.trim().isEmpty) {
      throw const ValidationFailure(
        'A signed-in account is required to submit feedback.',
      );
    }
    if (draft.userName.isEmpty) {
      throw const ValidationFailure('Please enter your full name.');
    }
    if (draft.userEmail.isEmpty || !draft.userEmail.contains('@')) {
      throw const ValidationFailure('Please enter a valid email address.');
    }
    if (draft.description.isEmpty) {
      throw const ValidationFailure('Please enter a short description.');
    }
    if (draft.attachments.length > FeedbackDraft.maxAttachments) {
      throw const ValidationFailure(
        'Attach no more than ${FeedbackDraft.maxAttachments} files.',
      );
    }
  }

  Future<MediaCleanupReport> _cleanup(
    List<_StoredAttachment> storedAttachments,
  ) async {
    final List<StoredMediaFile> files = storedAttachments
        .map((_StoredAttachment item) => item.stored)
        .toList(growable: false);
    try {
      return await mediaStorage.deleteFiles(files);
    } on Object catch (error) {
      return MediaCleanupReport(
        requestedCount: files.length,
        deletedCount: 0,
        orphanedMediaUris: files
            .map((StoredMediaFile file) => file.uri)
            .toList(growable: false),
        cause: error,
      );
    }
  }

  static String _ownerDisplayName(AuthenticatedUser owner) {
    final String name = owner.displayName?.trim() ?? '';
    return name.isEmpty ? owner.email.trim() : name;
  }

  static String? _nullIfBlank(String? value) {
    final String normalized = value?.trim() ?? '';
    return normalized.isEmpty ? null : normalized;
  }

  static String _defaultId() {
    final String timestamp = DateTime.now()
        .toUtc()
        .microsecondsSinceEpoch
        .toRadixString(36);
    final String random = _random.nextInt(1 << 32).toRadixString(36);
    return '$timestamp$random';
  }
}

class _StoredAttachment {
  const _StoredAttachment({required this.attachment, required this.stored});

  final FeedbackAttachment attachment;
  final StoredMediaFile stored;
}
