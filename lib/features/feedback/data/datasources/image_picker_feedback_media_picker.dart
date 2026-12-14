import 'package:feedback_flow/core/errors/app_failure.dart';
import 'package:feedback_flow/features/feedback/domain/entities/feedback_attachment.dart';
import 'package:feedback_flow/features/feedback/domain/services/feedback_media_picker.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

class ImagePickerFeedbackMediaPicker implements FeedbackMediaPicker {
  ImagePickerFeedbackMediaPicker({ImagePicker? picker})
    : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  @override
  Future<List<FeedbackAttachment>> pickImages({required int limit}) async {
    if (limit < 1) {
      return const <FeedbackAttachment>[];
    }

    try {
      final List<XFile> files = await _picker.pickMultiImage(
        imageQuality: 92,
        limit: limit,
      );
      return files
          .where((XFile file) => file.path.trim().isNotEmpty)
          .map(
            (XFile file) => _toAttachment(file, FeedbackAttachmentType.image),
          )
          .toList(growable: false);
    } on PlatformException catch (error) {
      throw _mapPlatformException(error);
    } on MediaFailure {
      rethrow;
    } on Object catch (error) {
      throw MediaFailure(
        'Media could not be selected. Please try again.',
        cause: error,
      );
    }
  }

  @override
  Future<FeedbackAttachment?> pickVideo() async {
    try {
      final XFile? file = await _picker.pickVideo(source: ImageSource.gallery);
      if (file == null || file.path.trim().isEmpty) {
        return null;
      }
      return _toAttachment(file, FeedbackAttachmentType.video);
    } on PlatformException catch (error) {
      throw _mapPlatformException(error);
    } on MediaFailure {
      rethrow;
    } on Object catch (error) {
      throw MediaFailure(
        'The video could not be selected. Please try again.',
        cause: error,
      );
    }
  }

  FeedbackAttachment _toAttachment(XFile file, FeedbackAttachmentType type) {
    final String path = file.path.trim();
    final String name = _fileName(file, path);

    return FeedbackAttachment(
      id: '$type:$path',
      path: path,
      name: name,
      type: type,
    );
  }

  String _fileName(XFile file, String path) {
    final String pickedName = file.name.trim();
    if (pickedName.isNotEmpty) {
      return pickedName;
    }

    final List<String> segments = path.split(RegExp(r'[/\\]'));
    final String fallback = segments.isEmpty ? '' : segments.last;
    return fallback.trim().isEmpty ? 'Attachment' : fallback;
  }

  MediaFailure _mapPlatformException(PlatformException error) {
    switch (error.code) {
      case 'photo_access_denied':
        return MediaFailure(
          'Photo access was denied. Allow access and try again.',
          cause: error,
        );
      case 'camera_access_denied':
        return MediaFailure(
          'Camera access was denied. Allow access and try again.',
          cause: error,
        );
      case 'already_active':
        return MediaFailure(
          'The media picker is already open. Finish that selection first.',
          cause: error,
        );
      default:
        return MediaFailure(
          'Media is unavailable right now. Please try again.',
          cause: error,
        );
    }
  }
}
