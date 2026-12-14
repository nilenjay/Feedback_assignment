import 'package:feedback_flow/core/errors/app_failure.dart';
import 'package:feedback_flow/core/services/media/stored_media_file.dart';
import 'package:feedback_flow/features/auth/domain/entities/authenticated_user.dart';
import 'package:feedback_flow/features/feedback/domain/entities/feedback_attachment.dart';
import 'package:feedback_flow/features/feedback/domain/entities/feedback_draft.dart';
import 'package:feedback_flow/features/feedback/domain/entities/saved_feedback.dart';
import 'package:feedback_flow/features/feedback/domain/usecases/submit_feedback.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../support/fake_feedback_services.dart';

void main() {
  const AuthenticatedUser owner = AuthenticatedUser(
    id: 'owner-1',
    email: 'aria@example.com',
    displayName: 'Aria Stone',
  );
  const FeedbackAttachment image = FeedbackAttachment(
    id: 'image-1',
    path: '/tmp/screenshot.png',
    name: 'screenshot.png',
    type: FeedbackAttachmentType.image,
  );
  const FeedbackAttachment video = FeedbackAttachment(
    id: 'video-1',
    path: '/tmp/repro.mp4',
    name: 'repro.mp4',
    type: FeedbackAttachmentType.video,
  );
  final DateTime now = DateTime.utc(2026, 5, 6, 7, 8, 9);

  late FakeFeedbackRepository repository;
  late FakeMediaStorageService mediaStorage;
  late SubmitFeedback submitFeedback;

  setUp(() {
    repository = FakeFeedbackRepository();
    mediaStorage = FakeMediaStorageService();
    int id = 0;
    submitFeedback = SubmitFeedback(
      repository: repository,
      mediaStorage: mediaStorage,
      clock: () => now,
      idGenerator: () {
        id++;
        return 'generated-$id';
      },
    );
  });

  FeedbackDraft draft({
    String description = 'The export button closed the application.',
    String? ownerUid,
    List<FeedbackAttachment> attachments = const <FeedbackAttachment>[],
  }) {
    return FeedbackDraft(
      createdAt: now,
      userName: 'Aria Stone',
      userEmail: 'aria@example.com',
      contactNumber: '+1 555 123 4567',
      description: description,
      deviceDescription: 'Google Pixel 8 · Android 15 (SDK 35)',
      ownerUid: ownerUid,
      attachments: attachments,
    );
  }

  test(
    'persists feedback using the authenticated owner, not the draft',
    () async {
      final SavedFeedback saved = await submitFeedback(
        owner: owner,
        draft: draft(ownerUid: 'spoofed-owner'),
      );

      expect(saved.ownerUid, owner.id);
      expect(saved.description, 'The export button closed the application.');
      expect(saved.createdAt, now);
      expect(saved.contactNumber, '+1 555 123 4567');
      expect(saved.media, isEmpty);
      expect(repository.saveCalls, 1);
      expect(repository.savedOwners.single.uid, owner.id);
      expect(repository.savedOwners.single.displayName, 'Aria Stone');
      expect(repository.savedOwners.single.lastSeenAt, now);
    },
  );

  test('stores attachments before saving their permanent references', () async {
    final SavedFeedback saved = await submitFeedback(
      owner: owner,
      draft: draft(attachments: <FeedbackAttachment>[image, video]),
    );

    expect(mediaStorage.storeCalls, 2);
    expect(saved.media, hasLength(2));
    expect(saved.media.first.storageUri, startsWith('content://'));
    expect(saved.media.first.fileName, image.name);
    expect(saved.media.first.type, FeedbackAttachmentType.image);
    expect(saved.media.first.mimeType, 'image/png');
    expect(saved.media.last.type, FeedbackAttachmentType.video);
    expect(saved.media.last.mimeType, 'video/mp4');
    expect(repository.lastSavedFeedback, saved);
  });

  test('cleans up stored attachments when later media storage fails', () async {
    int calls = 0;
    const StoredMediaFile first = StoredMediaFile(
      uri: 'content://media/external/downloads/1',
      fileName: 'screenshot.png',
      mimeType: 'image/png',
      location: MediaStorageLocation.mediaStoreDownloads,
    );
    mediaStorage.onStore = (FeedbackAttachment attachment) async {
      calls++;
      if (calls == 1) {
        return first;
      }
      throw const MediaFailure('Video could not be stored.');
    };

    await expectLater(
      submitFeedback(
        owner: owner,
        draft: draft(attachments: <FeedbackAttachment>[image, video]),
      ),
      throwsA(
        isA<SubmissionFailure>()
            .having(
              (SubmissionFailure failure) => failure.cleanupSucceeded,
              'cleanupSucceeded',
              isTrue,
            )
            .having(
              (SubmissionFailure failure) => failure.orphanedMediaUris,
              'orphanedMediaUris',
              isEmpty,
            ),
      ),
    );

    expect(mediaStorage.deletedFiles.single, first);
    expect(repository.saveCalls, 0);
  });

  test('reports orphaned media when cleanup also fails', () async {
    int calls = 0;
    const StoredMediaFile first = StoredMediaFile(
      uri: 'content://media/external/downloads/1',
      fileName: 'screenshot.png',
      mimeType: 'image/png',
      location: MediaStorageLocation.mediaStoreDownloads,
    );
    mediaStorage.orphanedMediaUris.add(first.uri);
    mediaStorage.onStore = (FeedbackAttachment attachment) async {
      calls++;
      if (calls == 1) {
        return first;
      }
      throw const MediaFailure('Video could not be stored.');
    };

    await expectLater(
      submitFeedback(
        owner: owner,
        draft: draft(attachments: <FeedbackAttachment>[image, video]),
      ),
      throwsA(
        isA<SubmissionFailure>()
            .having(
              (SubmissionFailure failure) => failure.cleanupSucceeded,
              'cleanupSucceeded',
              isFalse,
            )
            .having(
              (SubmissionFailure failure) => failure.orphanedMediaUris,
              'orphanedMediaUris',
              <String>[first.uri],
            ),
      ),
    );
  });

  test('cleans up media when the database save fails', () async {
    repository.saveError = StateError('database full');

    await expectLater(
      submitFeedback(
        owner: owner,
        draft: draft(attachments: <FeedbackAttachment>[image]),
      ),
      throwsA(
        isA<SubmissionFailure>().having(
          (SubmissionFailure failure) => failure.cleanupSucceeded,
          'cleanupSucceeded',
          isTrue,
        ),
      ),
    );

    expect(repository.saveCalls, 1);
    expect(mediaStorage.storeCalls, 1);
    expect(mediaStorage.deletedFiles, hasLength(1));
  });

  test('rejects oversized attachment lists before storing media', () async {
    final List<FeedbackAttachment> attachments =
        List<FeedbackAttachment>.generate(
          FeedbackDraft.maxAttachments + 1,
          (int index) => FeedbackAttachment(
            id: 'image-$index',
            path: '/tmp/$index.png',
            name: '$index.png',
            type: FeedbackAttachmentType.image,
          ),
        );

    await expectLater(
      submitFeedback(
        owner: owner,
        draft: draft(attachments: attachments),
      ),
      throwsA(isA<ValidationFailure>()),
    );

    expect(mediaStorage.storeCalls, 0);
    expect(repository.saveCalls, 0);
  });
}
