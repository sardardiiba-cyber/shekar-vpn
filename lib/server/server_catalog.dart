import 'dart:async';

import 'package:sing_box/sing_box.dart';

import 'subscription_source.dart';
import '../tunnel/tunnel_engine.dart';

/// One coordinated source refresh shared by all app sections.
/// It never connects to a downloaded profile.
class ServerCatalog {
  ServerCatalog._();

  static Future<void>? _activeRefresh;
  static bool _loaded = false;
  static final Map<String, int> sourceCounts = {};
  static final Map<String, String> sourceErrors = {};
  static final SubscriptionSourceFetcher _fetcher = SubscriptionSourceFetcher(
    maxBytes: 5 *  1024 * 1024,
  );

  static Future<void> refresh({bool force = false}) {
    if (_activeRefresh != null) return _activeRefresh!;
    if (_loaded && !force) return Future<void>.value();
    final task = _refreshAll();
    _activeRefresh = task;
    return task.whenComplete(() {
      _activeRefresh = null;
      _loaded = true;
    });
  }

  static Future<void> _refreshAll() async {
    sourceCounts.clear();
    sourceErrors.clear();
    for (final source in enabledSubscriptionSources) {
      try {
        final result = await _fetcher.fetch(source);
        final previous = (await TunnelEngine.instance.getServerConfigs())
            .where((server) => server.subscriptionId == source.id)
            .toList(growable: false);
        final imported = await TunnelEngine.instance.importSubscriptionContent(
          result.rawContent,
          subscriptionId: source.id,
        );
        if (imported.isEmpty) {
          sourceErrors[source.id] =
              'این منبع کانفیگ قابل‌استفاده‌ای برنگرداند؛ اطلاعات قبلی حفظ شد.';
          continue;
        }
        for (final oldServer in previous) {
          await SingBox.instance.removeServerConfig(oldServer.id);
        }
        sourceCounts[source.id] = imported.length;
      } on SubscriptionFetchException catch (error) {
        sourceErrors[source.id] = error.message;
      } catch (_) {
        sourceErrors[source.id] = 'دریافت یا واردکردن این منبع ناموفق بود.';
      }
    }
  }

  static Future<List<SingBoxServerConfig>> servers() =>
      TunnelEngine.instance.getServerConfigs();
}
