import 'package:feedback_flow/features/auth/domain/entities/authenticated_user.dart';
import 'package:feedback_flow/features/auth/domain/repositories/auth_repository.dart';

class WatchAuthState {
  const WatchAuthState(this._repository);

  final AuthRepository _repository;

  Stream<AuthenticatedUser?> call() => _repository.watchAuthState();
}
