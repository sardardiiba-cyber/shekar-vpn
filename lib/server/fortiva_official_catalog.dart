import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:sing_box/sing_box.dart';

import '../tunnel/tunnel_engine.dart';

/// Reads Fortiva's documented-by-client public official-server list.
///
/// This deliberately uses only /configs/official. It does not register a
/// Shekar device with Fortiva, request /configs/dedicated, send X-Device-Id,
/// or attempt to reuse another app installation's private credentials.
class FortivaOfficialCatalog {
  FortivaOfficialCatalog._();

  static const sourceId = 'fortiva-official';
  // Enable only after Fortiva confirms third-party client use in writing.
  static const enabled = false;
  static const endpoint =
      'https://api.fortivavpn.com/api/v1/configs/official';
  static const _cacheDuration = Duration(minutes: 10);
  static const _requestTimeout = Duration(seconds: 8);
  static const _maxResponseBytes = 2 * 1024 * 1024;

  static Future<int>? _inFlight;
  static DateTime? _lastSuccess;
  static int _lastCount = 0;

  static Future<int> refresh({bool force = false}) {
    if (!enabled) return Future<int>.value(0);
    if (_inFlight != null) return _inFlight!;
    final last = _lastSuccess;
    if (!force &&
        last != null &&
        DateTime.now().difference(last) < _cacheDuration) {
      return Future<int>.value(_lastCount);
    }
    final task = _refresh();
    _inFlight = task;
    return task.whenComplete(() => _inFlight = null);
  }

  static Future<int> _refresh() async {
    final raw = await _download();
    final decoded = jsonDecode(raw);
    if (decoded is! List) {
      throw const FormatException(
        'فهرست رسمی Fortiva در قالب مورد انتظار نبود.',
      );
    }

    final links = <String>[];
    final seen = <String>{};
    for (final item in decoded) {
      if (item is! Map) continue;
      // The official endpoint also contains Premium rows. Shekar imports
      // only the free official pool; it never tries to bypass Premium.
      final type = (item['type'] ?? 'free').toString().toLowerCase();
      if (type != 'free') continue;
      final value = item['uri'];
      if (value is! String) continue;
      final link = value.trim();
      final uri = Uri.tryParse(link);
      if (uri == null ||
          !const {'vless', 'vmess', 'trojan', 'ss', 'shadowsocks'}
              .contains(uri.scheme.toLowerCase()) ||
          !seen.add(link)) {
        continue;
      }
      links.add(link);
    }

    if (links.isEmpty) {
      throw const FormatException(
        'در پاسخ Fortiva هیچ لینک رسمی رایگان و قابل‌خواندنی پیدا نشد.',
      );
    }

    final active = await TunnelEngine.instance.getActiveServerConfig();
    final previous = (await TunnelEngine.instance.getServerConfigs())
        .where((server) => server.subscriptionId == sourceId)
        .toList(growable: false);

    final imported = await TunnelEngine.instance.importSubscriptionContent(
      links.join('\n'),
      subscriptionId: sourceId,
    );
    if (imported.isEmpty) {
      throw const FormatException(
        'موتور sing-box هیچ‌یک از لینک‌های رسمی Fortiva را نپذیرفت.',
      );
    }

    // Keep the active profile intact until another profile is selected.
    for (final oldServer in previous) {
      if (oldServer.id == active?.id) continue;
      if (imported.any((server) => server.id == oldServer.id)) continue;
      await SingBox.instance.removeServerConfig(oldServer.id);
    }

    _lastSuccess = DateTime.now();
    _lastCount = imported.length;
    return _lastCount;
  }

  static Future<String> _download() async {
    final client = HttpClient()
      ..connectionTimeout = _requestTimeout
      ..idleTimeout = _requestTimeout;
    try {
      final request = await client
          .getUrl(Uri.parse(endpoint))
          .timeout(_requestTimeout);
      request.headers
        ..set(HttpHeaders.acceptHeader, 'application/json')
        ..set(HttpHeaders.userAgentHeader, 'ShekarVPN/0.1.0');
      final response = await request.close().timeout(_requestTimeout);
      if (response.statusCode != HttpStatus.ok) {
        throw HttpException(
          'Fortiva API پاسخ HTTP ${response.statusCode} داد.',
        );
      }
      if (response.contentLength > _maxResponseBytes) {
        throw const FormatException('پاسخ Fortiva بیش از حد بزرگ است.');
      }
      final bytes = <int>[];
      await for (final chunk in response.timeout(_requestTimeout)) {
        bytes.addAll(chunk);
        if (bytes.length > _maxResponseBytes) {
          throw const FormatException('پاسخ Fortiva بیش از حد بزرگ است.');
        }
      }
      return utf8.decode(bytes);
    } finally {
      client.close(force: true);
    }
  }
}
