import 'package:injectable/injectable.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// Information about the installed app, injected so the UI does not call the plugin directly.
@lazySingleton
class AppInfo {
  const AppInfo();

  /// Version shown to the user (e.g. "1.0.0"), without the build number.
  Future<String> version() async {
    final info = await PackageInfo.fromPlatform();
    return info.version;
  }
}
