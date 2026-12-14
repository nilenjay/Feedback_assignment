import 'dart:math';

import 'package:feedback_flow/core/errors/app_failure.dart';
import 'package:feedback_flow/features/feedback/domain/entities/feedback_attachment.dart';

abstract final class MediaFileNaming {
  static final Random _random = Random.secure();

  static String create(
    FeedbackAttachment attachment, {
    required DateTime storedAt,
  }) {
    final String extension = extensionFor(attachment.name);
    final String timestamp = storedAt.toUtc().toIso8601String().replaceAll(
      RegExp('[^0-9]'),
      '',
    );
    final String suffix = _random
        .nextInt(0xFFFFFF)
        .toRadixString(16)
        .padLeft(6, '0');
    return 'feedback_${attachment.type.name}_${timestamp}_$suffix.$extension';
  }

  static String mimeTypeFor(FeedbackAttachment attachment) {
    final String extension = extensionFor(attachment.name);
    final String mimeType = _mimeTypes[extension]!;
    final String expectedPrefix = '${attachment.type.name}/';
    if (!mimeType.startsWith(expectedPrefix)) {
      throw MediaFailure(
        'The selected ${attachment.type.name} has an unsupported file type.',
      );
    }
    return mimeType;
  }

  static String extensionFor(String fileName) {
    final String sanitized = fileName.split(RegExp(r'[/\\]')).last.trim();
    final int dot = sanitized.lastIndexOf('.');
    if (dot <= 0 || dot == sanitized.length - 1) {
      throw const MediaFailure(
        'The selected media file has no file extension.',
      );
    }
    final String extension = sanitized.substring(dot + 1).toLowerCase();
    if (!_mimeTypes.containsKey(extension)) {
      throw MediaFailure(
        'The selected media file type ".$extension" is not supported.',
      );
    }
    return extension;
  }

  static const Map<String, String> _mimeTypes = <String, String>{
    'jpg': 'image/jpeg',
    'jpeg': 'image/jpeg',
    'png': 'image/png',
    'webp': 'image/webp',
    'gif': 'image/gif',
    'heic': 'image/heic',
    'heif': 'image/heif',
    'bmp': 'image/bmp',
    'mp4': 'video/mp4',
    'm4v': 'video/x-m4v',
    'mov': 'video/quicktime',
    '3gp': 'video/3gpp',
    'webm': 'video/webm',
    'mkv': 'video/x-matroska',
    'avi': 'video/x-msvideo',
  };
}
