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
          quickSettingsTile: true,
        ),
      );
      _initialized = true;
      _initializationError = null;
    } catch (_) {
      // Do not surface native logs or configuration data to the UI.
      _initializationError = 'راه‌اندازی موتور VPN ناموفق بود.';
    }
  }


  /// Enables the Android Quick Settings VPN tile and asks Android 13+
  /// to add it to the user's panel. The tile uses the last selected config.
  Future<String> requestQuickSettingsTile() async {
    if (!_initialized) throw StateError('موتور VPN آماده نیست.');
    // Enable the tile service on all supported Android versions.
    await SingBox.instance.updateSetting(
      SingBoxSettings.keyQuickSettingsTile,
      true,
    );
    // Android 13+ can show an add prompt; Android 12 uses manual tile editing.
    final result = await SingBox.instance.requestAddQuickSettingsTile(
      label: 'شِکَر VPN',
    );
    return result.toString();
  }

  Future<List<SingBoxServerConfig>> importSubscriptionContent(
    String content, {
    required String subscriptionId,
  }) async {
    if (!_initialized) throw StateError('موتور VPN آماده نیست.');
    return SingBox.instance.importServerConfigs(
      content,
      subscriptionId: subscriptionId,
    );
  }

  Future<List<SingBoxServerConfig>> getServerConfigs() async {
    if (!_initialized) return const [];
    return SingBox.instance.getServerConfigs();
  }

  /// Persists the user's selected profile even when the tunnel is disconnected.
  /// The Quick Settings tile uses this active profile after app restarts.
  Future<void> selectServerConfig(SingBoxServerConfig server) async {
    if (!_initialized) throw StateError('موتور VPN آماده نیست.');

    // A server can be visible in a stale in-memory list while its native
    // profile record is missing. Re-create it before marking it active.
    var stored = await SingBox.instance.getServerConfig(server.id);
    if (stored == null) {
      await SingBox.instance.addServerConfig(server);
      stored = await SingBox.instance.getServerConfig(server.id);
    }
    if (stored == null) {
      throw StateError('پروفایل سرور در حافظهٔ اصلی برنامه ثبت نشد.');
    }

    var saved = await SingBox.instance.setActiveServerConfig(stored.id);
    if (!saved) {
      // Re-read once to handle a profile-store update racing with selection.
      stored = await SingBox.instance.getServerConfig(server.id);
      if (stored == null) {
        await SingBox.instance.addServerConfig(server);
      }
      saved = await SingBox.instance.setActiveServerConfig(server.id);
    }
    if (!saved) {
      throw StateError('موتور VPN نتوانست این پروفایل را به‌عنوان سرور فعال ثبت کند.');
    }

    final active = await SingBox.instance.getActiveServerConfig();
    if (active?.id != server.id) {
      throw StateError('ذخیرهٔ سرور تأیید نشد؛ سرور فعال با انتخاب شما یکسان نیست.');
    }
  }

  /// The native sing-box profile store persists the last active profile
  /// across disconnects and app restarts; Quick Settings uses this profile.
  Future<SingBoxServerConfig?> getActiveServerConfig() async {
    if (!_initialized) return null;
    return SingBox.instance.getActiveServerConfig();
  }

  Stream<SingBoxPingResult> testServers(
    Iterable<SingBoxServerConfig> servers, {
    int concurrency = 8,
    Duration timeout = const Duration(seconds: 3),
  }) {
    if (!_initialized) {
      return Stream.error(StateError('موتور VPN آماده نیست.'));
    }
    return SingBox.instance.pingServers(
      servers,
      method: SingBoxPingMethod.proxyHead,
      concurrency: concurrency.clamp(1, 12).toInt(),
      timeout: timeout,
    );
  }

  Future<void> connectServer(SingBoxServerConfig server) async {
    if (!_initialized) throw StateError('موتور VPN آماده نیست.');
    final notificationAllowed =
        await SingBox.instance.requestNotificationPermission();
    if (!notificationAllowed) {
      throw StateError('اجازهٔ نمایش اعلان VPN داده نشد.');
    }
    final previousActive = await SingBox.instance.getActiveServerConfig();
    try {
      // The plugin persists this profile as active for the Quick Settings tile.
      await SingBox.instance.connectToServer(server);
    } catch (_) {
      // A failed attempt must not replace the last successfully connected server.
      await SingBox.instance.setActiveServerConfig(previousActive?.id);
      rethrow;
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
