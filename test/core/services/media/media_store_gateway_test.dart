import 'package:feedback_flow/core/services/media/media_store_gateway.dart';
import 'package:feedback_flow/core/services/media/stored_media_file.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const MethodChannel channel = MethodChannel('feedback_flow/media_store');
  final TestDefaultBinaryMessenger messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late MethodChannelMediaStoreGateway gateway;

  setUp(() {
    gateway = const MethodChannelMediaStoreGateway(channel: channel);
  });

  tearDown(() {
    messenger.setMockMethodCallHandler(channel, null);
  });

  test('sends store requests and parses the Android response', () async {
    MethodCall? receivedCall;
    messenger.setMockMethodCallHandler(channel, (MethodCall call) async {
      receivedCall = call;
      return <String, Object?>{
        'uri': 'content://media/external/downloads/42',
        'fileName': 'feedback_image_123.png',
        'mimeType': 'image/png',
        'location': 'mediaStoreDownloads',
      };
    });

    final StoredMediaFile file = await gateway.storeFile(
      sourcePath: '/cache/screenshot.png',
      fileName: 'feedback_image_123.png',
      mimeType: 'image/png',
    );

    expect(receivedCall?.method, 'storeFile');
    expect(receivedCall?.arguments, <String, Object?>{
      'sourcePath': '/cache/screenshot.png',
      'fileName': 'feedback_image_123.png',
      'mimeType': 'image/png',
    });
    expect(file.uri, 'content://media/external/downloads/42');
    expect(file.fileName, 'feedback_image_123.png');
    expect(file.mimeType, 'image/png');
    expect(file.location, MediaStorageLocation.mediaStoreDownloads);
  });

  test('parses the documented app-private fallback location', () async {
    messenger.setMockMethodCallHandler(channel, (MethodCall call) async {
      return <String, Object?>{
        'uri': 'file:///data/user/0/app/files/feedback_media/file.png',
        'fileName': 'file.png',
        'mimeType': 'image/png',
        'location': 'appPrivate',
      };
    });

    final StoredMediaFile file = await gateway.storeFile(
      sourcePath: '/cache/file.png',
      fileName: 'file.png',
      mimeType: 'image/png',
    );

    expect(file.location, MediaStorageLocation.appPrivate);
    expect(file.isPermanent, isTrue);
  });

  test('sends delete requests with the storage location', () async {
    MethodCall? receivedCall;
    messenger.setMockMethodCallHandler(channel, (MethodCall call) async {
      receivedCall = call;
      return null;
    });

    await gateway.deleteFile(
      const StoredMediaFile(
        uri: 'content://media/external/downloads/42',
        fileName: 'file.png',
        mimeType: 'image/png',
        location: MediaStorageLocation.mediaStoreDownloads,
      ),
    );

    expect(receivedCall?.method, 'deleteFile');
    expect(receivedCall?.arguments, <String, Object?>{
      'uri': 'content://media/external/downloads/42',
      'location': 'mediaStoreDownloads',
    });
  });

  test('rejects incomplete or unknown Android responses', () async {
    messenger.setMockMethodCallHandler(channel, (MethodCall call) async {
      return <String, Object?>{'uri': 'content://media/external/downloads/42'};
    });

    await expectLater(
      gateway.storeFile(
        sourcePath: '/cache/file.png',
        fileName: 'file.png',
        mimeType: 'image/png',
      ),
      throwsA(isA<PlatformException>()),
    );

    messenger.setMockMethodCallHandler(channel, (MethodCall call) async {
      return <String, Object?>{
        'uri': 'content://media/external/downloads/42',
        'fileName': 'file.png',
        'mimeType': 'image/png',
        'location': 'unexpected',
      };
    });

    await expectLater(
      gateway.storeFile(
        sourcePath: '/cache/file.png',
        fileName: 'file.png',
        mimeType: 'image/png',
      ),
      throwsA(isA<PlatformException>()),
    );
  });
}
