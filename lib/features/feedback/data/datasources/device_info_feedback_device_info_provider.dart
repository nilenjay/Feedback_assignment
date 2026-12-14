import 'package:device_info_plus/device_info_plus.dart';
import 'package:feedback_flow/features/feedback/domain/services/feedback_device_info_provider.dart';
import 'package:flutter/foundation.dart';

class DeviceInfoFeedbackDeviceInfoProvider
    implements FeedbackDeviceInfoProvider {
  DeviceInfoFeedbackDeviceInfoProvider({DeviceInfoPlugin? plugin})
    : _plugin = plugin ?? DeviceInfoPlugin();

  final DeviceInfoPlugin _plugin;

  @override
  Future<String> loadDeviceDescription() async {
    if (kIsWeb) {
      return 'Web browser session';
    }

    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        final AndroidDeviceInfo info = await _plugin.androidInfo;
        final String manufacturer = _titleCase(info.manufacturer.trim());
        final String model = info.model.trim();
        final String name = <String>[
          if (manufacturer.isNotEmpty) manufacturer,
          if (model.isNotEmpty) model,
        ].join(' ').trim();
        final String deviceName = name.isEmpty ? 'Android device' : name;
        return '$deviceName · Android ${info.version.release} '
            '(SDK ${info.version.sdkInt})';
      case TargetPlatform.iOS:
        return 'iPhone or iPad device';
      case TargetPlatform.macOS:
        return 'macOS device';
      case TargetPlatform.windows:
        return 'Windows device';
      case TargetPlatform.linux:
        return 'Linux device';
      case TargetPlatform.fuchsia:
        return 'Fuchsia device';
    }
  }

  String _titleCase(String value) {
    if (value.isEmpty) {
      return value;
    }
    return '${value[0].toUpperCase()}${value.substring(1)}';
  }
}
