import 'package:feedback_flow/core/errors/app_failure.dart';
import 'package:feedback_flow/features/auth/data/models/authenticated_user_model.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

abstract interface class AuthRemoteDataSource {
  Stream<AuthenticatedUserModel?> watchAuthState();

  Future<AuthenticatedUserModel> signInWithGoogle();

  Future<void> signOut();
}

class FirebaseAuthRemoteDataSource implements AuthRemoteDataSource {
  FirebaseAuthRemoteDataSource(this._firebaseAuth, {GoogleSignIn? googleSignIn})
    : _googleSignIn = googleSignIn ?? GoogleSignIn.instance;

  final FirebaseAuth _firebaseAuth;
  final GoogleSignIn _googleSignIn;

  Future<void>? _googleSignInInitialization;

  @override
  Stream<AuthenticatedUserModel?> watchAuthState() {
    return _firebaseAuth.authStateChanges().map((User? user) {
      return user == null
          ? null
          : AuthenticatedUserModel.fromFirebaseUser(user);
    });
  }

  @override
  Future<AuthenticatedUserModel> signInWithGoogle() async {
    try {
      await _ensureGoogleSignInInitialized();

      final GoogleSignInAccount account = await _googleSignIn.authenticate();
      final String? idToken = account.authentication.idToken;
      if (idToken == null || idToken.isEmpty) {
        throw const AuthFailure(
          'Google did not return a valid sign-in token. Please try again.',
        );
      }

      final OAuthCredential credential = GoogleAuthProvider.credential(
        idToken: idToken,
      );
      final UserCredential userCredential = await _firebaseAuth
          .signInWithCredential(credential);
      final User? firebaseUser = userCredential.user;
      if (firebaseUser == null) {
        throw const AuthFailure(
          'Firebase could not complete the sign-in. Please try again.',
        );
      }

      return AuthenticatedUserModel.fromFirebaseUser(firebaseUser);
    } on GoogleSignInException catch (error) {
      throw _mapGoogleSignInException(error);
    } on FirebaseAuthException catch (error) {
      throw _mapFirebaseAuthException(error);
    } on AppFailure {
      rethrow;
    } catch (error) {
      throw UnknownFailure(
        'Something went wrong while signing in. Please try again.',
        cause: error,
      );
    }
  }

  @override
  Future<void> signOut() async {
    Object? firebaseFailure;

    try {
      await _firebaseAuth.signOut();
    } catch (error) {
      firebaseFailure = error;
    }

    await _signOutFromGoogleSafely();

    if (firebaseFailure is FirebaseAuthException) {
      throw _mapFirebaseAuthException(firebaseFailure);
    }
    if (firebaseFailure != null) {
      throw UnknownFailure(
        'Something went wrong while signing out. Please try again.',
        cause: firebaseFailure,
      );
    }
  }

  Future<void> _ensureGoogleSignInInitialized() {
    return _googleSignInInitialization ??= _googleSignIn.initialize();
  }

  Future<void> _signOutFromGoogleSafely() async {
    try {
      await _ensureGoogleSignInInitialized();
      await _googleSignIn.signOut();
    } on Object catch (_) {
      return;
    }
  }

  AppFailure _mapGoogleSignInException(GoogleSignInException error) {
    switch (error.code) {
      case GoogleSignInExceptionCode.canceled:
      case GoogleSignInExceptionCode.interrupted:
        return const OperationCancelledFailure('Google sign-in was cancelled.');
      case GoogleSignInExceptionCode.uiUnavailable:
        return const AuthFailure(
          'Google sign-in is unavailable right now. Please try again.',
        );
      case GoogleSignInExceptionCode.clientConfigurationError:
      case GoogleSignInExceptionCode.providerConfigurationError:
        return const AuthFailure(
          'Google Sign-In is not configured correctly. '
          'Please check the application setup.',
        );
      case GoogleSignInExceptionCode.userMismatch:
        return const AuthFailure(
          'Please sign in with the Google account that started this session.',
        );
      default:
        return UnknownFailure(
          'Google sign-in could not be completed. Please try again.',
          cause: error,
        );
    }
  }

  AppFailure _mapFirebaseAuthException(FirebaseAuthException error) {
    switch (error.code) {
      case 'network-request-failed':
        return const AuthFailure(
          'Network unavailable. Check your connection and try again.',
        );
      case 'too-many-requests':
        return const AuthFailure(
          'Too many sign-in attempts. Please wait a moment and try again.',
        );
      case 'user-disabled':
        return const AuthFailure(
          'This account has been disabled. Contact support for help.',
        );
      case 'operation-not-allowed':
        return const AuthFailure(
          'Google sign-in is not enabled for this project.',
        );
      case 'account-exists-with-different-credential':
        return const AuthFailure(
          'An account already exists with a different sign-in method.',
        );
      case 'invalid-credential':
        return const AuthFailure(
          'The sign-in credentials are invalid. Please try again.',
        );
      default:
        return UnknownFailure(
          'Authentication failed. Please try again.',
          cause: error,
        );
    }
  }
}
