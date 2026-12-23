import 'package:flutter/foundation.dart';
import 'package:sing_box/sing_box.dart';

/// App-owned boundary around the native sing-box tunnel engine.
class TunnelEngine {
  TunnelEngine._();

  static final TunnelEngine instance = TunnelEngine._();

  bool _initialized = false;
  String? _initializationError;

  bool get isInitialized => _initialized;
  String? get initializationError => _initializationError;

  SingBoxConnectionStatus get status => SingBox.instance.status;

  Stream<SingBoxConnectionStatus> watchStatus() =>
      SingBox.instance.watchConnectionStatus();

  Future<void> initialize() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      _initializationError = 'نسخهٔ فعلی موتور فقط برای اندروید آماده شده است.';
      return;
    }

    try {
      await SingBox.instance.initialize(
        const SingBoxOptions(
          android: SingBoxAndroidOptions(
            notificationTitle: 'شِکَر VPN',
          ),
        ),
      );
      final savedSettings = await SingBox.instance.getSettings();
      await SingBox.instance.saveSettings(
        savedSettings.copyWith(
          autoConnectOnStart: false,
          autoReconnectOnDisconnect: false,
          startOnBoot: false,
          allowBypass: false,
        ),
      );
      _initialized = true;
      _initializationError = null;
    } catch (_) {
      // Do not surface native logs or configuration data to the UI.
      _initializationError = 'راه‌اندازی موتور VPN ناموفق بود.';
    }
  }

  Future<void> connect(String shareLink) async {
    if (!_initialized) {
      throw StateError('موتور VPN آماده نیست.');
    }
    final notificationAllowed =
        await SingBox.instance.requestNotificationPermission();
    if (!notificationAllowed) {
      throw StateError('اجازهٔ نمایش اعلان VPN داده نشد.');
    }

    // The plugin validates the share link and waits for native tunnel state.
    // This wrapper never logs the link or any credential-bearing configuration.
    await SingBox.instance.connect(shareLink);
  }

  Future<void> disconnect() async {
    if (!_initialized) {
      throw StateError('موتور VPN آماده نیست.');
    }
    await SingBox.instance.disconnect();
  }
}
