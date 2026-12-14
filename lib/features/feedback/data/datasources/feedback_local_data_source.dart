import 'package:feedback_flow/core/errors/app_failure.dart';
import 'package:feedback_flow/core/services/database/database_constants.dart';
import 'package:feedback_flow/core/services/database/database_service.dart';
import 'package:feedback_flow/features/feedback/data/models/feedback_media_model.dart';
import 'package:feedback_flow/features/feedback/data/models/feedback_model.dart';
import 'package:feedback_flow/features/feedback/domain/entities/feedback_owner.dart';
import 'package:feedback_flow/features/feedback/domain/entities/saved_feedback.dart';
import 'package:sqflite/sqflite.dart';

abstract interface class FeedbackLocalDataSource {
  Future<SavedFeedback> save({
    required FeedbackOwner owner,
    required SavedFeedback feedback,
  });

  Future<List<SavedFeedback>> getByOwner(String ownerUid);

  Future<SavedFeedback?> getById({
    required String ownerUid,
    required String feedbackId,
  });
}

class SqfliteFeedbackLocalDataSource implements FeedbackLocalDataSource {
  SqfliteFeedbackLocalDataSource(this._database);

  final DatabaseService _database;

  @override
  Future<SavedFeedback> save({
    required FeedbackOwner owner,
    required SavedFeedback feedback,
  }) async {
    try {
      return await _database.transaction<SavedFeedback>((
        Transaction transaction,
      ) async {
        await _upsertOwner(transaction, owner);

        final FeedbackModel feedbackModel = FeedbackModel.fromDomain(feedback);
        await transaction.insert(
          DatabaseConstants.feedbackTable,
          feedbackModel.toDatabaseMap(),
          conflictAlgorithm: ConflictAlgorithm.abort,
        );

        if (feedback.media.isNotEmpty) {
          final Batch batch = transaction.batch();
          for (final SavedFeedbackMedia media in feedback.media) {
            batch.insert(
              DatabaseConstants.feedbackMediaTable,
              FeedbackMediaModel.fromDomain(media).toDatabaseMap(),
              conflictAlgorithm: ConflictAlgorithm.abort,
            );
          }
          await batch.commit(noResult: true);
        }

        final int? storedFeedbackCount = Sqflite.firstIntValue(
          await transaction.rawQuery(
            'SELECT COUNT(*) FROM ${DatabaseConstants.feedbackTable} '
            'WHERE id = ? AND owner_uid = ?',
            <Object?>[feedback.id, feedback.ownerUid],
          ),
        );
        final int? storedMediaCount = Sqflite.firstIntValue(
          await transaction.rawQuery(
            'SELECT COUNT(*) FROM ${DatabaseConstants.feedbackMediaTable} '
            'WHERE feedback_id = ?',
            <Object?>[feedback.id],
          ),
        );

        if (storedFeedbackCount != 1 ||
            storedMediaCount != feedback.media.length) {
          throw const DatabaseFailure(
            'The saved feedback could not be verified.',
          );
        }

        return feedback;
      });
    } on DatabaseFailure {
      rethrow;
    } on DatabaseException catch (error) {
      throw DatabaseFailure(
        'The feedback could not be saved to the local database.',
        cause: error,
      );
    } on Object catch (error) {
      throw DatabaseFailure(
        'The feedback could not be saved to the local database.',
        cause: error,
      );
    }
  }

  @override
  Future<List<SavedFeedback>> getByOwner(String ownerUid) async {
    final String normalizedOwnerUid = ownerUid.trim();
    if (normalizedOwnerUid.isEmpty) {
      return const <SavedFeedback>[];
    }

    try {
      return await _database.read<List<SavedFeedback>>((
        DatabaseExecutor database,
      ) async {
        final List<Map<String, Object?>> feedbackRows = await database.query(
          DatabaseConstants.feedbackTable,
          where: 'owner_uid = ?',
          whereArgs: <Object?>[normalizedOwnerUid],
          orderBy: 'created_at DESC, id DESC',
        );

        final Map<String, List<SavedFeedbackMedia>> mediaByFeedback =
            await _readMedia(database, feedbackRows);

        return feedbackRows
            .map((Map<String, Object?> row) {
              final FeedbackModel model = FeedbackModel.fromRow(row);
              return model.toDomain(
                media:
                    mediaByFeedback[model.id] ?? const <SavedFeedbackMedia>[],
              );
            })
            .toList(growable: false);
      });
    } on DatabaseFailure {
      rethrow;
    } on Object catch (error) {
      throw DatabaseFailure(
        'Saved feedback could not be loaded.',
        cause: error,
      );
    }
  }

  @override
  Future<SavedFeedback?> getById({
    required String ownerUid,
    required String feedbackId,
  }) async {
    final String normalizedOwnerUid = ownerUid.trim();
    final String normalizedFeedbackId = feedbackId.trim();
    if (normalizedOwnerUid.isEmpty || normalizedFeedbackId.isEmpty) {
      return null;
    }

    try {
      return await _database.read<SavedFeedback?>((
        DatabaseExecutor database,
      ) async {
        final List<Map<String, Object?>> rows = await database.query(
          DatabaseConstants.feedbackTable,
          where: 'id = ? AND owner_uid = ?',
          whereArgs: <Object?>[normalizedFeedbackId, normalizedOwnerUid],
          limit: 1,
        );
        if (rows.isEmpty) {
          return null;
        }

        final Map<String, List<SavedFeedbackMedia>> mediaByFeedback =
            await _readMedia(database, rows);
        final FeedbackModel model = FeedbackModel.fromRow(rows.single);
        return model.toDomain(
          media: mediaByFeedback[model.id] ?? const <SavedFeedbackMedia>[],
        );
      });
    } on DatabaseFailure {
      rethrow;
    } on Object catch (error) {
      throw DatabaseFailure(
        'Saved feedback could not be loaded.',
        cause: error,
      );
    }
  }

  Future<void> _upsertOwner(
    Transaction transaction,
    FeedbackOwner owner,
  ) async {
    final Map<String, Object?> values = <String, Object?>{
      'uid': owner.uid.trim(),
      'email': owner.email.trim(),
      'display_name': owner.displayName.trim(),
      'last_seen_at': owner.lastSeenAt.toUtc().toIso8601String(),
    };
    final int updated = await transaction.update(
      DatabaseConstants.deviceOwnersTable,
      values,
      where: 'uid = ?',
      whereArgs: <Object?>[values['uid']],
    );
    if (updated == 0) {
      await transaction.insert(
        DatabaseConstants.deviceOwnersTable,
        values,
        conflictAlgorithm: ConflictAlgorithm.abort,
      );
    }
  }

  Future<Map<String, List<SavedFeedbackMedia>>> _readMedia(
    DatabaseExecutor database,
    List<Map<String, Object?>> feedbackRows,
  ) async {
    if (feedbackRows.isEmpty) {
      return <String, List<SavedFeedbackMedia>>{};
    }

    final List<String> feedbackIds = feedbackRows
        .map((Map<String, Object?> row) => row['id']! as String)
        .toList(growable: false);
    final String placeholders = List<String>.filled(
      feedbackIds.length,
      '?',
    ).join(', ');
    final List<Map<String, Object?>> mediaRows = await database.rawQuery(
      'SELECT * FROM ${DatabaseConstants.feedbackMediaTable} '
      'WHERE feedback_id IN ($placeholders) '
      'ORDER BY created_at ASC, id ASC',
      feedbackIds,
    );

    final Map<String, List<SavedFeedbackMedia>> result =
        <String, List<SavedFeedbackMedia>>{};
    for (final Map<String, Object?> row in mediaRows) {
      final FeedbackMediaModel model = FeedbackMediaModel.fromRow(row);
      result
          .putIfAbsent(model.feedbackId, () => <SavedFeedbackMedia>[])
          .add(model.toDomain());
    }
    for (final String feedbackId in result.keys.toList(growable: false)) {
      result[feedbackId] = List<SavedFeedbackMedia>.unmodifiable(
        result[feedbackId]!,
      );
    }
    return result;
  }
}
