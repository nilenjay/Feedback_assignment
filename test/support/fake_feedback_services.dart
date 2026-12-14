import 'package:feedback_flow/core/services/media/media_storage_service.dart';
import 'package:feedback_flow/core/services/media/stored_media_file.dart';
import 'package:feedback_flow/features/feedback/domain/entities/feedback_attachment.dart';
import 'package:feedback_flow/features/feedback/domain/entities/feedback_owner.dart';
import 'package:feedback_flow/features/feedback/domain/entities/saved_feedback.dart';
import 'package:feedback_flow/features/feedback/domain/repositories/feedback_repository.dart';
import 'package:feedback_flow/features/feedback/domain/services/feedback_device_info_provider.dart';
import 'package:feedback_flow/features/feedback/domain/services/feedback_media_picker.dart';

const String sampleDeviceDescription = 'Google Pixel 8 · Android 15 (SDK 35)';

const FeedbackAttachment sampleImageAttachment = FeedbackAttachment(
  id: 'image:/tmp/screenshot.png',
  path: '/tmp/screenshot.png',
  name: 'screenshot.png',
  type: FeedbackAttachmentType.image,
);

const FeedbackAttachment sampleSecondImageAttachment = FeedbackAttachment(
  id: 'image:/tmp/console.png',
  path: '/tmp/console.png',
  name: 'console.png',
  type: FeedbackAttachmentType.image,
);

const FeedbackAttachment sampleVideoAttachment = FeedbackAttachment(
  id: 'video:/tmp/repro.mp4',
  path: '/tmp/repro.mp4',
  name: 'repro.mp4',
  type: FeedbackAttachmentType.video,
);

class FakeFeedbackMediaPicker implements FeedbackMediaPicker {
  List<FeedbackAttachment> images = <FeedbackAttachment>[
    sampleImageAttachment,
    sampleSecondImageAttachment,
  ];
  FeedbackAttachment? video = sampleVideoAttachment;

  Future<List<FeedbackAttachment>> Function(int limit)? onPickImages;
  Future<FeedbackAttachment?> Function()? onPickVideo;

  int imagePickCalls = 0;
  int videoPickCalls = 0;
  int? lastImageLimit;

  @override
  Future<List<FeedbackAttachment>> pickImages({required int limit}) async {
    imagePickCalls++;
    lastImageLimit = limit;

    final Future<List<FeedbackAttachment>> Function(int limit)? handler =
        onPickImages;
    if (handler != null) {
      return handler(limit);
    }

    return images.take(limit).toList(growable: false);
  }

  @override
  Future<FeedbackAttachment?> pickVideo() async {
    videoPickCalls++;

    final Future<FeedbackAttachment?> Function()? handler = onPickVideo;
    if (handler != null) {
      return handler();
    }

    return video;
  }
}

class FakeFeedbackRepository implements FeedbackRepository {
  final Map<String, List<SavedFeedback>> _feedbackByOwner =
      <String, List<SavedFeedback>>{};
  final List<FeedbackOwner> savedOwners = <FeedbackOwner>[];

  Object? saveError;
  int saveCalls = 0;

  Future<SavedFeedback> Function(FeedbackOwner owner, SavedFeedback feedback)?
  onSave;

  SavedFeedback? get lastSavedFeedback {
    for (final List<SavedFeedback> feedback in _feedbackByOwner.values) {
      if (feedback.isNotEmpty) {
        return feedback.first;
      }
    }
    return null;
  }

  @override
  Future<SavedFeedback> save({
    required FeedbackOwner owner,
    required SavedFeedback feedback,
  }) async {
    saveCalls++;
    savedOwners.add(owner);

    final Future<SavedFeedback> Function(
      FeedbackOwner owner,
      SavedFeedback feedback,
    )?
    handler = onSave;
    if (handler != null) {
      return handler(owner, feedback);
    }

    final Object? error = saveError;
    if (error != null) {
      throw error;
    }

    _feedbackByOwner
        .putIfAbsent(feedback.ownerUid, () => <SavedFeedback>[])
        .insert(0, feedback);
    return feedback;
  }

  @override
  Future<List<SavedFeedback>> getByOwner(String ownerUid) async {
    return List<SavedFeedback>.unmodifiable(
      _feedbackByOwner[ownerUid.trim()] ?? const <SavedFeedback>[],
    );
  }

  @override
  Future<SavedFeedback?> getById({
    required String ownerUid,
    required String feedbackId,
  }) async {
    final List<SavedFeedback> feedback =
        _feedbackByOwner[ownerUid.trim()] ?? const <SavedFeedback>[];
    for (final SavedFeedback item in feedback) {
      if (item.id == feedbackId.trim()) {
        return item;
      }
    }
    return null;
  }

  void clear() {
    _feedbackByOwner.clear();
    savedOwners.clear();
    saveCalls = 0;
    saveError = null;
    onSave = null;
  }
}

class FakeMediaStorageService implements MediaStorageService {
  final List<StoredMediaFile> storedFiles = <StoredMediaFile>[];
  final List<StoredMediaFile> deletedFiles = <StoredMediaFile>[];
  final Set<String> orphanedMediaUris = <String>{};

  Object? storeError;
  int storeCalls = 0;
  int deleteCalls = 0;

  Future<StoredMediaFile> Function(FeedbackAttachment attachment)? onStore;

  @override
  Future<StoredMediaFile> storeAttachment(FeedbackAttachment attachment) async {
    storeCalls++;

    final Future<StoredMediaFile> Function(FeedbackAttachment attachment)?
    handler = onStore;
    if (handler != null) {
      final StoredMediaFile file = await handler(attachment);
      storedFiles.add(file);
      return file;
    }

    final Object? error = storeError;
    if (error != null) {
      throw error;
    }

    final StoredMediaFile stored = StoredMediaFile(
      uri: 'content://media/external/downloads/${storedFiles.length + 1}',
      fileName: attachment.name,
      mimeType: attachment.type == FeedbackAttachmentType.image
          ? 'image/png'
          : 'video/mp4',
      location: MediaStorageLocation.mediaStoreDownloads,
    );
    storedFiles.add(stored);
    return stored;
  }

  @override
  Future<MediaCleanupReport> deleteFiles(
    Iterable<StoredMediaFile> files,
  ) async {
    deleteCalls++;
    final List<StoredMediaFile> requested = files.toList(growable: false);
    final List<String> orphaned = <String>[];
    int deleted = 0;

    for (final StoredMediaFile file in requested) {
      if (orphanedMediaUris.contains(file.uri)) {
        orphaned.add(file.uri);
      } else {
        deletedFiles.add(file);
        deleted++;
      }
    }

    return MediaCleanupReport(
      requestedCount: requested.length,
      deletedCount: deleted,
      orphanedMediaUris: List<String>.unmodifiable(orphaned),
    );
  }
}

class FakeFeedbackDeviceInfoProvider implements FeedbackDeviceInfoProvider {
  String description = sampleDeviceDescription;
  Object? error;

  Future<String> Function()? onLoad;

  int loadCalls = 0;

  @override
  Future<String> loadDeviceDescription() async {
    loadCalls++;

    final Future<String> Function()? handler = onLoad;
    if (handler != null) {
      return handler();
    }

    final Object? loadError = error;
    if (loadError != null) {
      throw loadError;
    }

    return description;
  }
}
