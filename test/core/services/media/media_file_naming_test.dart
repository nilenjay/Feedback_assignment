import 'package:feedback_flow/core/errors/app_failure.dart';
import 'package:feedback_flow/core/services/media/media_file_naming.dart';
import 'package:feedback_flow/features/feedback/domain/entities/feedback_attachment.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const FeedbackAttachment image = FeedbackAttachment(
    id: 'image-1',
    path: '/cache/screenshot.JPG',
    name: 'screenshot.JPG',
    type: FeedbackAttachmentType.image,
  );
  const FeedbackAttachment video = FeedbackAttachment(
    id: 'video-1',
    path: '/cache/repro.mov',
    name: 'repro.mov',
    type: FeedbackAttachmentType.video,
  );
  final DateTime storedAt = DateTime.utc(2026, 5, 6, 7, 8, 9, 123, 456);

  test(
    'creates unique, type-prefixed file names with the original extension',
    () {
      final String firstName = MediaFileNaming.create(
        image,
        storedAt: storedAt,
      );
      final String secondName = MediaFileNaming.create(
        image,
        storedAt: storedAt,
      );

      expect(
        firstName,
        matches(RegExp(r'^feedback_image_[0-9]{20}_[0-9a-f]{6}\.jpg$')),
      );
      expect(firstName, contains('20260506070809123456'));
      expect(secondName, isNot(firstName));
      expect(
        MediaFileNaming.create(video, storedAt: storedAt),
        matches(RegExp(r'^feedback_video_[0-9]{20}_[0-9a-f]{6}\.mov$')),
      );
    },
  );

  test('maps supported extensions to image and video MIME types', () {
    expect(MediaFileNaming.mimeTypeFor(image), 'image/jpeg');
    expect(MediaFileNaming.mimeTypeFor(video), 'video/quicktime');
    expect(MediaFileNaming.extensionFor('clip.MP4'), 'mp4');
    expect(MediaFileNaming.extensionFor('C:\\cache\\photo.webp'), 'webp');
  });

  test('rejects files without a supported extension', () {
    const FeedbackAttachment noExtension = FeedbackAttachment(
      id: 'image-2',
      path: '/cache/screenshot',
      name: 'screenshot',
      type: FeedbackAttachmentType.image,
    );
    const FeedbackAttachment unsupported = FeedbackAttachment(
      id: 'image-3',
      path: '/cache/diagram.svg',
      name: 'diagram.svg',
      type: FeedbackAttachmentType.image,
    );

    expect(
      () => MediaFileNaming.create(noExtension, storedAt: storedAt),
      throwsA(isA<MediaFailure>()),
    );
    expect(
      () => MediaFileNaming.create(unsupported, storedAt: storedAt),
      throwsA(isA<MediaFailure>()),
    );
  });
}
