import 'dart:async';

import 'package:feedback_flow/core/errors/app_failure.dart';
import 'package:feedback_flow/features/auth/domain/entities/authenticated_user.dart';
import 'package:feedback_flow/features/auth/domain/usecases/sign_in_with_google.dart';
import 'package:feedback_flow/features/auth/domain/usecases/sign_out.dart';
import 'package:feedback_flow/features/auth/domain/usecases/watch_auth_state.dart';
import 'package:feedback_flow/features/auth/presentation/bloc/auth_event.dart';
import 'package:feedback_flow/features/auth/presentation/bloc/auth_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc(this._watchAuthState, this._signInWithGoogle, this._signOut)
    : super(const AuthState.initial()) {
    on<AuthStarted>(_onStarted);
    on<AuthSessionChanged>(_onSessionChanged);
    on<AuthSessionFailed>(_onSessionFailed);
    on<AuthGoogleSignInRequested>(_onGoogleSignInRequested);
    on<AuthSignOutRequested>(_onSignOutRequested);
  }

  final WatchAuthState _watchAuthState;
  final SignInWithGoogle _signInWithGoogle;
  final SignOut _signOut;

  StreamSubscription<AuthenticatedUser?>? _authSubscription;

  void _onStarted(AuthStarted event, Emitter<AuthState> emit) {
    if (_authSubscription != null) {
      return;
    }

    emit(state.copyWith(status: AuthStatus.checkingSession, clearError: true));

    _authSubscription = _watchAuthState().listen(
      (AuthenticatedUser? user) => add(AuthSessionChanged(user)),
      onError: (Object error, StackTrace stackTrace) {
        add(AuthSessionFailed(_messageFor(error)));
      },
    );
  }

  void _onSessionChanged(AuthSessionChanged event, Emitter<AuthState> emit) {
    final AuthenticatedUser? user = event.user;

    if (user != null) {
      emit(AuthState(status: AuthStatus.authenticated, user: user));
      return;
    }

    if (state.status == AuthStatus.failure) {
      return;
    }

    emit(const AuthState(status: AuthStatus.unauthenticated));
  }

  void _onSessionFailed(AuthSessionFailed event, Emitter<AuthState> emit) {
    emit(AuthState(status: AuthStatus.failure, errorMessage: event.message));
  }

  Future<void> _onGoogleSignInRequested(
    AuthGoogleSignInRequested event,
    Emitter<AuthState> emit,
  ) async {
    if (state.isBusy) {
      return;
    }

    emit(AuthState(status: AuthStatus.signingIn, user: state.user));

    try {
      final AuthenticatedUser user = await _signInWithGoogle();
      emit(AuthState(status: AuthStatus.authenticated, user: user));
    } on OperationCancelledFailure {
      emit(const AuthState(status: AuthStatus.unauthenticated));
    } on AppFailure catch (failure) {
      emit(
        AuthState(status: AuthStatus.failure, errorMessage: failure.message),
      );
    } catch (_) {
      emit(
        const AuthState(
          status: AuthStatus.failure,
          errorMessage: 'Authentication failed. Please try again.',
        ),
      );
    }
  }

  Future<void> _onSignOutRequested(
    AuthSignOutRequested event,
    Emitter<AuthState> emit,
  ) async {
    if (state.isBusy) {
      return;
    }

    final AuthenticatedUser? user = state.user;
    emit(AuthState(status: AuthStatus.signingOut, user: user));

    try {
      await _signOut();
      emit(const AuthState(status: AuthStatus.unauthenticated));
    } on AppFailure catch (failure) {
      emit(
        AuthState(
          status: user == null ? AuthStatus.failure : AuthStatus.authenticated,
          user: user,
          errorMessage: failure.message,
        ),
      );
    } catch (_) {
      emit(
        AuthState(
          status: user == null ? AuthStatus.failure : AuthStatus.authenticated,
          user: user,
          errorMessage: 'Sign-out failed. Please try again.',
        ),
      );
    }
  }

  String _messageFor(Object error) {
    if (error is AppFailure) {
      return error.message;
    }
    return 'Your authentication session could not be restored.';
  }

  @override
  Future<void> close() async {
    await _authSubscription?.cancel();
    return super.close();
  }
}
