import 'package:feedback_flow/core/errors/app_failure.dart';
import 'package:feedback_flow/core/services/database/database_constants.dart';
import 'package:feedback_flow/core/services/database/database_service.dart';
import 'package:feedback_flow/core/services/database/migrations/database_migrations.dart';
import 'package:sqflite/sqflite.dart';

class AppDatabase implements DatabaseService {
  AppDatabase({
    DatabaseFactory? factory,
    this.databasePath,
    this.schemaVersion = DatabaseConstants.schemaVersion,
  }) : _factory = factory ?? databaseFactory;

  final DatabaseFactory _factory;
  final String? databasePath;
  final int schemaVersion;

  Future<Database>? _opening;

  @override
  Future<void> initialize() async {
    await _database;
  }

  @override
  Future<T> read<T>(
    Future<T> Function(DatabaseExecutor database) action,
  ) async {
    final Database database = await _database;
    return action(database);
  }

  @override
  Future<T> transaction<T>(
    Future<T> Function(Transaction transaction) action,
  ) async {
    final Database database = await _database;
    return database.transaction<T>(action);
  }

  @override
  Future<void> close() async {
    final Future<Database>? opening = _opening;
    _opening = null;
    if (opening == null) {
      return;
    }

    try {
      final Database database = await opening;
      await database.close();
    } on Object {
      return;
    }
  }

  Future<Database> get _database {
    final Future<Database>? existing = _opening;
    if (existing != null) {
      return existing;
    }

    final Future<Database> opening = _open();
    _opening = opening;
    return opening.catchError((Object error, StackTrace stackTrace) {
      if (identical(_opening, opening)) {
        _opening = null;
      }
      Error.throwWithStackTrace(error, stackTrace);
    });
  }

  Future<Database> _open() async {
    try {
      final String path = databasePath ?? await _defaultDatabasePath();
      return await _factory.openDatabase(
        path,
        options: OpenDatabaseOptions(
          version: schemaVersion,
          onConfigure: (Database database) async {
            await database.execute('PRAGMA foreign_keys = ON');
          },
          onCreate: DatabaseMigrations.onCreate,
          onUpgrade: DatabaseMigrations.onUpgrade,
        ),
      );
    } on DatabaseFailure {
      rethrow;
    } on Object catch (error) {
      throw DatabaseFailure(
        'The local feedback database could not be opened.',
        cause: error,
      );
    }
  }

  Future<String> _defaultDatabasePath() async {
    final String directory = await _factory.getDatabasesPath();
    return '$directory/${DatabaseConstants.fileName}';
  }
}
