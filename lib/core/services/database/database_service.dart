import 'package:sqflite/sqflite.dart';

abstract interface class DatabaseService {
  Future<void> initialize();

  Future<T> read<T>(Future<T> Function(DatabaseExecutor database) action);

  Future<T> transaction<T>(Future<T> Function(Transaction transaction) action);

  Future<void> close();
}
