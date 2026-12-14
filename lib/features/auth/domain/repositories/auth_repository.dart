import 'package:feedback_flow/features/auth/domain/entities/authenticated_user.dart';

abstract interface class AuthRepository {
  Stream<AuthenticatedUser?> watchAuthState();

  Future<AuthenticatedUser> signInWithGoogle();

  Future<void> signOut();
}
