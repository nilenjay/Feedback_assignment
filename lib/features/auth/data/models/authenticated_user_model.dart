import 'package:feedback_flow/core/errors/app_failure.dart';
import 'package:feedback_flow/features/auth/domain/entities/authenticated_user.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AuthenticatedUserModel extends AuthenticatedUser {
  const AuthenticatedUserModel({
    required super.id,
    required super.email,
    super.displayName,
    super.photoUrl,
  });

  factory AuthenticatedUserModel.fromFirebaseUser(User user) {
    final String? email = user.email;
    if (email == null || email.trim().isEmpty) {
      throw const AuthFailure(
        'The signed-in Google account did not provide an email address.',
      );
    }

    return AuthenticatedUserModel(
      id: user.uid,
      email: email,
      displayName: user.displayName,
      photoUrl: user.photoURL,
    );
  }
}
