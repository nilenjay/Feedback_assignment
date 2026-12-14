import 'package:feedback_flow/features/auth/domain/entities/authenticated_user.dart';

abstract interface class ExportOwnerProvider {
  Future<AuthenticatedUser> getCurrentOwner();
}
