import 'dart:async';

import 'package:feedback_flow/features/auth/domain/entities/authenticated_user.dart';
import 'package:feedback_flow/features/auth/domain/repositories/auth_repository.dart';

const AuthenticatedUser sampleUser = AuthenticatedUser(
  id: 'user-1',
  email: 'aria@example.com',
  displayName: 'Aria Stone',
);

class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({this.initialUser});

  AuthenticatedUser? initialUser;
  Future<AuthenticatedUser> Function()? onSignIn;
  Future<void> Function()? onSignOut;

  final StreamController<AuthenticatedUser?> _controller =
      StreamController<AuthenticatedUser?>.broadcast();

  AuthenticatedUser? _currentUser;

  @override
  Stream<AuthenticatedUser?> watchAuthState() async* {
    _currentUser = initialUser;
    yield _currentUser;
    yield* _controller.stream;
  }

  @override
  Future<AuthenticatedUser> signInWithGoogle() async {
    final Future<AuthenticatedUser> Function()? handler = onSignIn;
    final AuthenticatedUser user = handler == null
        ? sampleUser
        : await handler();

    _currentUser = user;
    _controller.add(user);
    return user;
  }

  @override
  Future<void> signOut() async {
    final Future<void> Function()? handler = onSignOut;
    if (handler != null) {
      await handler();
    }

    _currentUser = null;
    _controller.add(null);
  }

  void emit(AuthenticatedUser? user) {
    _currentUser = user;
    _controller.add(user);
  }

  Future<void> dispose() async {
    await _controller.close();
  }
}
