import 'package:feedback_flow/features/auth/domain/entities/authenticated_user.dart';

sealed class AuthEvent {
  const AuthEvent();
}

final class AuthStarted extends AuthEvent {
  const AuthStarted();
}

final class AuthSessionChanged extends AuthEvent {
  const AuthSessionChanged(this.user);

  final AuthenticatedUser? user;
}

final class AuthSessionFailed extends AuthEvent {
  const AuthSessionFailed(this.message);

  final String message;
}

final class AuthGoogleSignInRequested extends AuthEvent {
  const AuthGoogleSignInRequested();
}

final class AuthSignOutRequested extends AuthEvent {
  const AuthSignOutRequested();
}
