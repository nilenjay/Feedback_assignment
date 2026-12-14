import 'dart:async';

import 'package:feedback_flow/core/errors/app_failure.dart';
import 'package:feedback_flow/features/auth/domain/entities/authenticated_user.dart';
import 'package:feedback_flow/features/auth/domain/usecases/sign_in_with_google.dart';
import 'package:feedback_flow/features/auth/domain/usecases/sign_out.dart';
import 'package:feedback_flow/features/auth/domain/usecases/watch_auth_state.dart';
import 'package:feedback_flow/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:feedback_flow/features/auth/presentation/bloc/auth_event.dart';
import 'package:feedback_flow/features/auth/presentation/bloc/auth_state.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../support/fake_auth_repository.dart';

void main() {
  late FakeAuthRepository repository;
  late AuthBloc bloc;

  AuthBloc createBloc() {
    return AuthBloc(
      WatchAuthState(repository),
      SignInWithGoogle(repository),
      SignOut(repository),
    );
  }

  Future<void> waitForStatus(AuthStatus status) {
    if (bloc.state.status == status) {
      return Future<void>.value();
    }
    return bloc.stream
        .firstWhere((AuthState state) => state.status == status)
        .timeout(const Duration(seconds: 2));
  }

  setUp(() {
    repository = FakeAuthRepository();
    bloc = createBloc();
    addTearDown(() async {
      await bloc.close();
      await repository.dispose();
    });
  });

  test('restores an existing authenticated session', () async {
    repository.initialUser = sampleUser;
    final Future<void> expectation = expectLater(
      bloc.stream.map((AuthState state) => state.status),
      emitsInOrder(<AuthStatus>[
        AuthStatus.checkingSession,
        AuthStatus.authenticated,
      ]),
    );

    bloc.add(const AuthStarted());
    await expectation;

    expect(bloc.state.user, sampleUser);
  });

  test('starts unauthenticated when no session exists', () async {
    final Future<void> expectation = expectLater(
      bloc.stream.map((AuthState state) => state.status),
      emitsInOrder(<AuthStatus>[
        AuthStatus.checkingSession,
        AuthStatus.unauthenticated,
      ]),
    );

    bloc.add(const AuthStarted());
    await expectation;
  });

  test('signs in successfully with Google', () async {
    bloc.add(const AuthStarted());
    await waitForStatus(AuthStatus.unauthenticated);

    final Future<void> expectation = expectLater(
      bloc.stream.map((AuthState state) => state.status),
      emitsInOrder(<AuthStatus>[
        AuthStatus.signingIn,
        AuthStatus.authenticated,
      ]),
    );

    bloc.add(const AuthGoogleSignInRequested());
    await expectation;

    expect(bloc.state.user, sampleUser);
  });

  test('treats cancellation as unauthenticated without an error', () async {
    repository.onSignIn = () async {
      throw const OperationCancelledFailure('cancelled');
    };
    bloc.add(const AuthStarted());
    await waitForStatus(AuthStatus.unauthenticated);

    final Future<void> expectation = expectLater(
      bloc.stream.map((AuthState state) => state.status),
      emitsInOrder(<AuthStatus>[
        AuthStatus.signingIn,
        AuthStatus.unauthenticated,
      ]),
    );

    bloc.add(const AuthGoogleSignInRequested());
    await expectation;

    expect(bloc.state.errorMessage, isNull);
  });

  test('surfaces Firebase authentication failures', () async {
    repository.onSignIn = () async {
      throw const AuthFailure('Network unavailable.');
    };
    bloc.add(const AuthStarted());
    await waitForStatus(AuthStatus.unauthenticated);

    final Future<void> expectation = expectLater(
      bloc.stream.map((AuthState state) => state.status),
      emitsInOrder(<AuthStatus>[AuthStatus.signingIn, AuthStatus.failure]),
    );

    bloc.add(const AuthGoogleSignInRequested());
    await expectation;

    expect(bloc.state.errorMessage, 'Network unavailable.');
  });

  test(
    'prevents duplicate sign-in requests while one is in progress',
    () async {
      final Completer<AuthenticatedUser> completer =
          Completer<AuthenticatedUser>();
      int signInCalls = 0;
      repository.onSignIn = () {
        signInCalls++;
        return completer.future;
      };
      bloc.add(const AuthStarted());
      await waitForStatus(AuthStatus.unauthenticated);

      bloc
        ..add(const AuthGoogleSignInRequested())
        ..add(const AuthGoogleSignInRequested());
      await waitForStatus(AuthStatus.signingIn);
      await Future<void>.delayed(Duration.zero);

      expect(signInCalls, 1);

      completer.complete(sampleUser);
      await waitForStatus(AuthStatus.authenticated);

      expect(signInCalls, 1);
    },
  );

  test('signs out and clears the authenticated user', () async {
    repository.initialUser = sampleUser;
    bloc.add(const AuthStarted());
    await waitForStatus(AuthStatus.authenticated);

    final Future<void> expectation = expectLater(
      bloc.stream.map((AuthState state) => state.status),
      emitsInOrder(<AuthStatus>[
        AuthStatus.signingOut,
        AuthStatus.unauthenticated,
      ]),
    );

    bloc.add(const AuthSignOutRequested());
    await expectation;

    expect(bloc.state.user, isNull);
  });
}
