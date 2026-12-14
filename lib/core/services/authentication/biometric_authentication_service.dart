import 'package:feedback_flow/core/errors/app_failure.dart';
import 'package:local_auth/local_auth.dart';

abstract interface class BiometricAuthenticationService {
  Future<void> authenticate({required String reason});
}

abstract interface class LocalAuthClient {
  Future<bool> isDeviceSupported();

  Future<bool> authenticate({
    required String localizedReason,
    required bool biometricOnly,
  });
}

class LocalAuthClientAdapter implements LocalAuthClient {
  LocalAuthClientAdapter([LocalAuthentication? authentication])
    : _authentication = authentication ?? LocalAuthentication();

  final LocalAuthentication _authentication;

  @override
  Future<bool> isDeviceSupported() => _authentication.isDeviceSupported();

  @override
  Future<bool> authenticate({
    required String localizedReason,
    required bool biometricOnly,
  }) {
    return _authentication.authenticate(
      localizedReason: localizedReason,
      biometricOnly: biometricOnly,
      persistAcrossBackgrounding: true,
    );
  }
}

class LocalAuthBiometricAuthenticationService
    implements BiometricAuthenticationService {
  LocalAuthBiometricAuthenticationService({LocalAuthClient? client})
    : _client = client ?? LocalAuthClientAdapter();

  final LocalAuthClient _client;

  @override
  Future<void> authenticate({required String reason}) async {
    final String normalizedReason = reason.trim();
    if (normalizedReason.isEmpty) {
      throw const BiometricAuthFailure(
        'Authentication could not be started. Please try again.',
        kind: BiometricAuthFailureKind.failed,
      );
    }

    late final bool isSupported;
    try {
      isSupported = await _client.isDeviceSupported();
    } on LocalAuthException catch (error) {
      throw _mapException(error);
    } on Object catch (error) {
      throw BiometricAuthFailure(
        'Device authentication could not be checked. Please try again.',
        kind: BiometricAuthFailureKind.unavailable,
        cause: error,
      );
    }

    if (!isSupported) {
      throw const BiometricAuthFailure(
        'Device authentication is unavailable because no screen lock or '
        'biometrics are configured.',
        kind: BiometricAuthFailureKind.unavailable,
      );
    }

    late final bool authenticated;
    try {
      authenticated = await _client.authenticate(
        localizedReason: normalizedReason,
        biometricOnly: false,
      );
    } on LocalAuthException catch (error) {
      throw _mapException(error);
    } on Object catch (error) {
      throw BiometricAuthFailure(
        'Authentication could not be completed. Please try again.',
        kind: BiometricAuthFailureKind.failed,
        cause: error,
      );
    }

    if (!authenticated) {
      throw const BiometricAuthFailure(
        'Authentication was not successful. No export was created.',
        kind: BiometricAuthFailureKind.failed,
      );
    }
  }

  AppFailure _mapException(LocalAuthException error) {
    switch (error.code) {
      case LocalAuthExceptionCode.userCanceled:
        return OperationCancelledFailure(
          'Authentication was canceled. No export was created.',
          cause: error,
        );
      case LocalAuthExceptionCode.systemCanceled:
        return OperationCancelledFailure(
          'Authentication was interrupted. No export was created.',
          cause: error,
        );
      case LocalAuthExceptionCode.timeout:
        return BiometricAuthFailure(
          'Authentication timed out. Please try again.',
          kind: BiometricAuthFailureKind.failed,
          cause: error,
        );
      case LocalAuthExceptionCode.noCredentialsSet:
        return BiometricAuthFailure(
          'No screen lock is set up on this device. Add a PIN, pattern, '
          'password, or biometric to export.',
          kind: BiometricAuthFailureKind.unavailable,
          cause: error,
        );
      case LocalAuthExceptionCode.noBiometricsEnrolled:
        return BiometricAuthFailure(
          'No biometrics are enrolled. Set up a fingerprint or face unlock, '
          'or use your device screen lock.',
          kind: BiometricAuthFailureKind.notEnrolled,
          cause: error,
        );
      case LocalAuthExceptionCode.noBiometricHardware:
        return BiometricAuthFailure(
          'Biometric authentication is unavailable on this device. Use your '
          'device screen lock or try another device.',
          kind: BiometricAuthFailureKind.unavailable,
          cause: error,
        );
      case LocalAuthExceptionCode.biometricHardwareTemporarilyUnavailable:
        return BiometricAuthFailure(
          'Biometrics are temporarily unavailable. Use your device screen '
          'lock or try again.',
          kind: BiometricAuthFailureKind.unavailable,
          cause: error,
        );
      case LocalAuthExceptionCode.temporaryLockout:
        return BiometricAuthFailure(
          'Authentication is temporarily locked after too many attempts. '
          'Wait a moment and try again.',
          kind: BiometricAuthFailureKind.lockout,
          cause: error,
        );
      case LocalAuthExceptionCode.biometricLockout:
        return BiometricAuthFailure(
          'Biometric authentication is locked. Unlock your device with its '
          'screen lock and try again.',
          kind: BiometricAuthFailureKind.lockout,
          cause: error,
        );
      case LocalAuthExceptionCode.userRequestedFallback:
        return BiometricAuthFailure(
          'Authentication was not completed. Use biometrics or your device '
          'screen lock, then try again.',
          kind: BiometricAuthFailureKind.failed,
          cause: error,
        );
      case LocalAuthExceptionCode.authInProgress:
        return BiometricAuthFailure(
          'Another authentication is already in progress. Please wait.',
          kind: BiometricAuthFailureKind.failed,
          cause: error,
        );
      case LocalAuthExceptionCode.uiUnavailable:
        return BiometricAuthFailure(
          'The authentication screen could not be opened. Please try again.',
          kind: BiometricAuthFailureKind.unavailable,
          cause: error,
        );
      case LocalAuthExceptionCode.deviceError:
      case LocalAuthExceptionCode.unknownError:
        return BiometricAuthFailure(
          'Authentication could not be completed. Please try again.',
          kind: BiometricAuthFailureKind.failed,
          cause: error,
        );
    }
  }
}
