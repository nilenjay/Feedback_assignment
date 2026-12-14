sealed class AppFailure implements Exception {
  const AppFailure(this.message, {this.cause});

  final String message;
  final Object? cause;

  @override
  String toString() => '$runtimeType: $message';
}

final class AuthFailure extends AppFailure {
  const AuthFailure(super.message, {super.cause});
}

final class OperationCancelledFailure extends AppFailure {
  const OperationCancelledFailure(super.message, {super.cause});
}

final class FirebaseInitializationFailure extends AppFailure {
  const FirebaseInitializationFailure(super.message, {super.cause});
}

final class DatabaseFailure extends AppFailure {
  const DatabaseFailure(super.message, {super.cause});
}

final class MediaFailure extends AppFailure {
  const MediaFailure(
    super.message, {
    super.cause,
    this.orphanedMediaUris = const <String>[],
  });

  final List<String> orphanedMediaUris;
}

final class SubmissionFailure extends AppFailure {
  const SubmissionFailure(
    super.message, {
    super.cause,
    this.orphanedMediaUris = const <String>[],
    this.cleanupSucceeded = false,
  });

  final List<String> orphanedMediaUris;
  final bool cleanupSucceeded;
}

final class BiometricAuthFailure extends AppFailure {
  const BiometricAuthFailure(super.message, {required this.kind, super.cause});

  final BiometricAuthFailureKind kind;
}

enum BiometricAuthFailureKind { unavailable, notEnrolled, lockout, failed }

final class ExportFailure extends AppFailure {
  const ExportFailure(super.message, {super.cause});
}

final class NoFeedbackToExportFailure extends AppFailure {
  const NoFeedbackToExportFailure(super.message, {super.cause});
}

final class ValidationFailure extends AppFailure {
  const ValidationFailure(super.message, {super.cause});
}

final class UnknownFailure extends AppFailure {
  const UnknownFailure(super.message, {super.cause});
}
