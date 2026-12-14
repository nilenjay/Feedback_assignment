import 'package:feedback_flow/core/errors/app_failure.dart';
import 'package:feedback_flow/features/auth/data/models/authenticated_user_model.dart';
import 'package:feedback_flow/features/auth/domain/entities/authenticated_user.dart';
import 'package:feedback_flow/features/export/domain/services/export_owner_provider.dart';
import 'package:firebase_auth/firebase_auth.dart';

class FirebaseExportOwnerProvider implements ExportOwnerProvider {
  const FirebaseExportOwnerProvider(this._firebaseAuth);

  final FirebaseAuth _firebaseAuth;

  @override
  Future<AuthenticatedUser> getCurrentOwner() async {
    final User? user = _firebaseAuth.currentUser;
    if (user == null) {
      throw const AuthFailure(
        'Your session expired. Sign in again before exporting.',
      );
    }
    return AuthenticatedUserModel.fromFirebaseUser(user);
  }
}
