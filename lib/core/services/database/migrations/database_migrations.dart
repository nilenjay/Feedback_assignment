import 'package:feedback_flow/core/services/database/database_constants.dart';
import 'package:sqflite/sqflite.dart';

abstract final class DatabaseMigrations {
  static Future<void> onCreate(Database database, int version) async {
    if (version >= 1) {
      await _createVersion1(database);
    }
  }

  static Future<void> onUpgrade(
    Database database,
    int oldVersion,
    int newVersion,
  ) async {
    if (oldVersion < 1) {
      await _createVersion1(database);
    }
  }

  static Future<void> _createVersion1(Database database) async {
    await database.execute('''
      CREATE TABLE ${DatabaseConstants.deviceOwnersTable} (
        uid TEXT PRIMARY KEY NOT NULL,
        email TEXT NOT NULL,
        display_name TEXT NOT NULL,
        last_seen_at TEXT NOT NULL
      )
    ''');

    await database.execute('''
      CREATE TABLE ${DatabaseConstants.feedbackTable} (
        id TEXT PRIMARY KEY NOT NULL,
        owner_uid TEXT NOT NULL,
        user_name TEXT NOT NULL,
        user_email TEXT NOT NULL,
        contact TEXT,
        description TEXT NOT NULL,
        device_description TEXT,
        created_at TEXT NOT NULL,
        FOREIGN KEY (owner_uid)
          REFERENCES ${DatabaseConstants.deviceOwnersTable} (uid)
          ON UPDATE CASCADE
          ON DELETE RESTRICT
      )
    ''');

    await database.execute('''
      CREATE TABLE ${DatabaseConstants.feedbackMediaTable} (
        id TEXT PRIMARY KEY NOT NULL,
        feedback_id TEXT NOT NULL,
        file_name TEXT NOT NULL,
        media_type TEXT NOT NULL CHECK (media_type IN ('image', 'video')),
        mime_type TEXT,
        storage_uri TEXT NOT NULL,
        created_at TEXT NOT NULL,
        FOREIGN KEY (feedback_id)
          REFERENCES ${DatabaseConstants.feedbackTable} (id)
          ON DELETE CASCADE
      )
    ''');

    await database.execute('''
      CREATE INDEX ${DatabaseConstants.feedbackOwnerUidIndex}
      ON ${DatabaseConstants.feedbackTable} (owner_uid)
    ''');

    await database.execute('''
      CREATE INDEX ${DatabaseConstants.feedbackCreatedAtIndex}
      ON ${DatabaseConstants.feedbackTable} (created_at)
    ''');

    await database.execute('''
      CREATE INDEX ${DatabaseConstants.feedbackMediaFeedbackIdIndex}
      ON ${DatabaseConstants.feedbackMediaTable} (feedback_id)
    ''');
  }
}
