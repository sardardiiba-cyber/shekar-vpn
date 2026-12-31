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

    // Download independent feeds concurrently so a slow source no longer
    // holds every source behind it. Native profile imports remain serial to
    // avoid racing the sing-box profile store.
    final fetched = await Future.wait(enabledSubscriptionSources.map((source) async {
      try {
        final result = await _fetcher.fetch(source);
        return <String, Object?>{
          'source': source,
          'raw': result.rawContent,
        };
      } on SubscriptionFetchException catch (error) {
        return <String, Object?>{
          'source': source,
          'error': error.message,
        };
      } catch (_) {
        return <String, Object?>{
          'source': source,
          'error': 'دریافت این منبع ناموفق بود.',
        };
      }
    }));

    for (final item in fetched) {
      final source = item['source'] as SubscriptionSource;
      final raw = item['raw'] as String?;
      if (raw == null) {
        sourceErrors[source.id] = item['error'] as String? ?? 'دریافت ناموفق بود.';
        continue;
      }

      try {
        final activeBefore = await TunnelEngine.instance.getActiveServerConfig();
        final previous = (await TunnelEngine.instance.getServerConfigs())
            .where((server) => server.subscriptionId == source.id)
            .toList(growable: false);
        final imported = await TunnelEngine.instance.importSubscriptionContent(
          raw,
          subscriptionId: source.id,
        );
        if (imported.isEmpty) {
          sourceErrors[source.id] =
              'این منبع باز شد، اما sing-box کانفیگ پشتیبانی‌شده‌ای استخراج نکرد؛ اطلاعات قبلی حفظ شد.';
          continue;
        }
        for (final oldServer in previous) {
          if (oldServer.id == activeBefore?.id) continue;
          if (imported.any((server) => server.id == oldServer.id)) continue;
          await SingBox.instance.removeServerConfig(oldServer.id);
        }
        sourceCounts[source.id] = imported.length;
      } catch (_) {
        sourceErrors[source.id] = 'واردکردن فهرست این منبع در موتور VPN ناموفق بود.';
      }
    }
  }

  static Future<List<SingBoxServerConfig>> servers() =>
      TunnelEngine.instance.getServerConfigs();
}
