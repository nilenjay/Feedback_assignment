import 'dart:io';

import 'package:feedback_flow/core/errors/app_failure.dart';
import 'package:feedback_flow/core/services/database/app_database.dart';
import 'package:feedback_flow/core/services/database/database_constants.dart';
import 'package:feedback_flow/features/feedback/data/datasources/feedback_local_data_source.dart';
import 'package:feedback_flow/features/feedback/domain/entities/feedback_attachment.dart';
import 'package:feedback_flow/features/feedback/domain/entities/feedback_owner.dart';
import 'package:feedback_flow/features/feedback/domain/entities/saved_feedback.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  final DateTime createdAt = DateTime.utc(2026, 5, 6, 12, 30);
  late Directory temporaryDirectory;
  late String databasePath;
  late AppDatabase database;
  late SqfliteFeedbackLocalDataSource dataSource;

  setUpAll(sqfliteFfiInit);

  setUp(() async {
    temporaryDirectory = await Directory.systemTemp.createTemp(
      'feedback_flow_db_test_',
    );
    databasePath = '${temporaryDirectory.path}/feedback_flow.db';
    database = AppDatabase(
      factory: databaseFactoryFfi,
      databasePath: databasePath,
    );
    await database.initialize();
    dataSource = SqfliteFeedbackLocalDataSource(database);
  });

  tearDown(() async {
    await database.close();
    await databaseFactoryFfi.deleteDatabase(databasePath);
    await temporaryDirectory.delete(recursive: true);
  });

  FeedbackOwner owner({
    String uid = 'owner-1',
    String email = 'aria@example.com',
    String name = 'Aria Stone',
  }) {
    return FeedbackOwner(
      uid: uid,
      email: email,
      displayName: name,
      lastSeenAt: createdAt,
    );
  }

  SavedFeedback feedback({
    String id = 'feedback-1',
    String ownerUid = 'owner-1',
    List<SavedFeedbackMedia> media = const <SavedFeedbackMedia>[],
  }) {
    return SavedFeedback(
      id: id,
      ownerUid: ownerUid,
      userName: 'Aria Stone',
      userEmail: 'aria@example.com',
      contactNumber: '+1 555 123 4567',
      description: 'The export button closed the application.',
      deviceDescription: 'Google Pixel 8 · Android 15 (SDK 35)',
      createdAt: createdAt,
      media: media,
    );
  }

  SavedFeedbackMedia media({
    String id = 'media-1',
    String feedbackId = 'feedback-1',
    String uri = 'content://media/external/downloads/1',
  }) {
    return SavedFeedbackMedia(
      id: id,
      feedbackId: feedbackId,
      fileName: 'screenshot.png',
      type: FeedbackAttachmentType.image,
      mimeType: 'image/png',
      storageUri: uri,
      createdAt: createdAt,
    );
  }

  test(
    'creates the versioned schema with required tables and indexes',
    () async {
      final List<Map<String, Object?>> versionRows = await database.read(
        (DatabaseExecutor executor) => executor.rawQuery('PRAGMA user_version'),
      );
      expect(
        versionRows.single['user_version'],
        DatabaseConstants.schemaVersion,
      );

      final List<Map<String, Object?>> tables = await database.read(
        (DatabaseExecutor executor) => executor.rawQuery(
          "SELECT name FROM sqlite_master WHERE type = 'table' "
          'AND name IN (?, ?, ?)',
          <Object?>[
            DatabaseConstants.deviceOwnersTable,
            DatabaseConstants.feedbackTable,
            DatabaseConstants.feedbackMediaTable,
          ],
        ),
      );
      expect(
        tables.map((Map<String, Object?> row) => row['name']),
        containsAll(<String>[
          DatabaseConstants.deviceOwnersTable,
          DatabaseConstants.feedbackTable,
          DatabaseConstants.feedbackMediaTable,
        ]),
      );

      final List<Map<String, Object?>> indexes = await database.read(
        (DatabaseExecutor executor) => executor.rawQuery(
          "SELECT name FROM sqlite_master WHERE type = 'index' "
          'AND name IN (?, ?, ?)',
          <Object?>[
            DatabaseConstants.feedbackOwnerUidIndex,
            DatabaseConstants.feedbackCreatedAtIndex,
            DatabaseConstants.feedbackMediaFeedbackIdIndex,
          ],
        ),
      );
      expect(indexes, hasLength(3));
    },
  );

  test(
    'saves owners, feedback, and media and verifies the transaction',
    () async {
      final SavedFeedbackMedia image = media();
      final SavedFeedback saved = await dataSource.save(
        owner: owner(),
        feedback: feedback(media: <SavedFeedbackMedia>[image]),
      );

      expect(saved.id, 'feedback-1');
      expect(saved.media.single, image);

      final List<Map<String, Object?>> owners = await database.read(
        (DatabaseExecutor executor) =>
            executor.query(DatabaseConstants.deviceOwnersTable),
      );
      expect(owners.single['uid'], 'owner-1');
      expect(owners.single['display_name'], 'Aria Stone');

      final List<SavedFeedback> loaded = await dataSource.getByOwner('owner-1');
      expect(loaded, hasLength(1));
      expect(loaded.single, saved);
      expect(loaded.single.media.single.storageUri, image.storageUri);
    },
  );

  test('returns feedback only to its owner', () async {
    await dataSource.save(
      owner: owner(),
      feedback: feedback(
        media: <SavedFeedbackMedia>[
          media(),
          media(id: 'media-2', uri: 'content://media/external/downloads/2'),
        ],
      ),
    );
    await dataSource.save(
      owner: owner(uid: 'owner-2', email: 'sam@example.com', name: 'Sam Lee'),
      feedback: feedback(
        id: 'feedback-2',
        ownerUid: 'owner-2',
        media: <SavedFeedbackMedia>[
          media(id: 'media-3', feedbackId: 'feedback-2'),
        ],
      ),
    );

    final List<SavedFeedback> ownerOne = await dataSource.getByOwner('owner-1');
    expect(ownerOne.map((SavedFeedback item) => item.id), <String>[
      'feedback-1',
    ]);
    expect(ownerOne.single.media, hasLength(2));

    final SavedFeedback? crossOwner = await dataSource.getById(
      ownerUid: 'owner-2',
      feedbackId: 'feedback-1',
    );
    expect(crossOwner, isNull);

    final SavedFeedback? own = await dataSource.getById(
      ownerUid: 'owner-1',
      feedbackId: 'feedback-1',
    );
    expect(own, isNotNull);
    expect(own!.media, hasLength(2));
  });

  test('updates the existing owner instead of inserting a duplicate', () async {
    await dataSource.save(owner: owner(), feedback: feedback());
    final DateTime later = createdAt.add(const Duration(hours: 2));
    await dataSource.save(
      owner: FeedbackOwner(
        uid: 'owner-1',
        email: 'new-email@example.com',
        displayName: 'Aria Updated',
        lastSeenAt: later,
      ),
      feedback: feedback(id: 'feedback-2'),
    );

    final List<Map<String, Object?>> owners = await database.read(
      (DatabaseExecutor executor) =>
          executor.query(DatabaseConstants.deviceOwnersTable),
    );
    expect(owners, hasLength(1));
    expect(owners.single['email'], 'new-email@example.com');
    expect(owners.single['display_name'], 'Aria Updated');
    expect(owners.single['last_seen_at'], later.toIso8601String());

    final List<Map<String, Object?>> feedbackRows = await database.read(
      (DatabaseExecutor executor) =>
          executor.query(DatabaseConstants.feedbackTable),
    );
    expect(feedbackRows, hasLength(2));
  });

  test('rolls back the feedback row when media insertion fails', () async {
    final SavedFeedback invalid = feedback(
      media: <SavedFeedbackMedia>[media(), media()],
    );

    await expectLater(
      dataSource.save(owner: owner(), feedback: invalid),
      throwsA(isA<DatabaseFailure>()),
    );

    final List<Map<String, Object?>> rows = await database.read(
      (DatabaseExecutor executor) =>
          executor.query(DatabaseConstants.feedbackTable),
    );
    expect(rows, isEmpty);
  });

  test('enforces foreign keys and cascades media deletion', () async {
    await expectLater(
      database.transaction<void>((Transaction transaction) async {
        await transaction
            .insert(DatabaseConstants.feedbackTable, <String, Object?>{
              'id': 'orphan-feedback',
              'owner_uid': 'missing-owner',
              'user_name': 'Aria Stone',
              'user_email': 'aria@example.com',
              'description': 'Missing owner.',
              'created_at': createdAt.toIso8601String(),
            });
      }),
      throwsA(isA<DatabaseException>()),
    );

    await dataSource.save(
      owner: owner(),
      feedback: feedback(media: <SavedFeedbackMedia>[media()]),
    );

    await database.read((DatabaseExecutor executor) async {
      await executor.delete(
        DatabaseConstants.feedbackTable,
        where: 'id = ?',
        whereArgs: <Object?>['feedback-1'],
      );
    });

    final int? mediaCount = await database.read(
      (DatabaseExecutor executor) async => Sqflite.firstIntValue(
        await executor.rawQuery(
          'SELECT COUNT(*) FROM ${DatabaseConstants.feedbackMediaTable}',
        ),
      ),
    );
    expect(mediaCount, 0);
  });
}
