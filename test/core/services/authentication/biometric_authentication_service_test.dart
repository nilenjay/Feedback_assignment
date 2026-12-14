import 'package:feedback_flow/core/errors/app_failure.dart';
import 'package:feedback_flow/core/services/authentication/biometric_authentication_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:local_auth/local_auth.dart';

void main() {
  group('LocalAuthBiometricAuthenticationService', () {
    late _FakeLocalAuthClient client;
    late LocalAuthBiometricAuthenticationService service;

    setUp(() {
      client = _FakeLocalAuthClient();
      service = LocalAuthBiometricAuthenticationService(client: client);
    });

    test(
      'requires a fresh device authentication with credentials allowed',
      () async {
        await service.authenticate(reason: 'Export feedback');
        await service.authenticate(reason: 'Export feedback');

        expect(client.isDeviceSupportedCalls, 2);
        expect(client.authenticateCalls, 2);
        expect(client.lastReason, 'Export feedback');
        expect(client.lastBiometricOnly, isFalse);
      },
    );

    test('fails when device authentication is unavailable', () async {
      client.isSupported = false;

      await expectLater(
        service.authenticate(reason: 'Export feedback'),
        throwsA(
          isA<BiometricAuthFailure>().having(
            (BiometricAuthFailure failure) => failure.kind,
            'kind',
            BiometricAuthFailureKind.unavailable,
          ),
        ),
      );
      expect(client.authenticateCalls, 0);
    });

    test('maps user cancellation to cancellation failure', () async {
      client.error = const LocalAuthException(
        code: LocalAuthExceptionCode.userCanceled,
      );

      await expectLater(
        service.authenticate(reason: 'Export feedback'),
        throwsA(isA<OperationCancelledFailure>()),
      );
    });

    test('maps system interruption to cancellation failure', () async {
      client.error = const LocalAuthException(
        code: LocalAuthExceptionCode.systemCanceled,
      );

      await expectLater(
        service.authenticate(reason: 'Export feedback'),
        throwsA(isA<OperationCancelledFailure>()),
      );
    });

    test('reports missing enrolled biometrics distinctly', () async {
      client.error = const LocalAuthException(
        code: LocalAuthExceptionCode.noBiometricsEnrolled,
      );

      await expectLater(
        service.authenticate(reason: 'Export feedback'),
        throwsA(
          isA<BiometricAuthFailure>().having(
            (BiometricAuthFailure failure) => failure.kind,
            'kind',
            BiometricAuthFailureKind.notEnrolled,
          ),
        ),
      );
    });

    test('reports authentication lockout', () async {
      client.error = const LocalAuthException(
        code: LocalAuthExceptionCode.temporaryLockout,
      );

      await expectLater(
        service.authenticate(reason: 'Export feedback'),
        throwsA(
          isA<BiometricAuthFailure>().having(
            (BiometricAuthFailure failure) => failure.kind,
            'kind',
            BiometricAuthFailureKind.lockout,
          ),
        ),
      );
    });

    test('fails when authentication is not successful', () async {
      client.result = false;

      await expectLater(
        service.authenticate(reason: 'Export feedback'),
        throwsA(
          isA<BiometricAuthFailure>().having(
            (BiometricAuthFailure failure) => failure.kind,
            'kind',
            BiometricAuthFailureKind.failed,
          ),
        ),
      );
    });

    test('wraps unexpected capability check errors', () async {
      client.isDeviceSupportedError = StateError('platform failure');

      await expectLater(
        service.authenticate(reason: 'Export feedback'),
        throwsA(
          isA<BiometricAuthFailure>().having(
            (BiometricAuthFailure failure) => failure.kind,
            'kind',
            BiometricAuthFailureKind.unavailable,
          ),
        ),
      );
    });
  });
}

class _FakeLocalAuthClient implements LocalAuthClient {
  bool isSupported = true;
  bool result = true;
  Object? error;
  Object? isDeviceSupportedError;
  int isDeviceSupportedCalls = 0;
  int authenticateCalls = 0;
  String? lastReason;
  bool? lastBiometricOnly;

  @override
  Future<bool> isDeviceSupported() async {
    isDeviceSupportedCalls++;
    final Object? supportError = isDeviceSupportedError;
    if (supportError != null) {
      throw supportError;
    }
    return isSupported;
  }

  @override
  Future<bool> authenticate({
    required String localizedReason,
    required bool biometricOnly,
  }) async {
    authenticateCalls++;
    lastReason = localizedReason;
    lastBiometricOnly = biometricOnly;

    final Object? authError = error;
    if (authError != null) {
      throw authError;
    }
    return result;
  }
}
