import 'dart:convert';
import 'dart:io';

import 'server_config.dart';
import 'server_config_parser.dart';

class SubscriptionSource {
  const SubscriptionSource({
    required this.id,
    required this.name,
    required this.uri,
  });

  final String id;
  final String name;
  final Uri uri;
}

/// Only feeds containing supported share links are enabled here.
/// YAML and sing-box JSON sources remain catalogued but deliberately disabled.
final enabledSubscriptionSources = <SubscriptionSource>[
  SubscriptionSource(
    id: 'shadowshare-free',
    name: 'ShadowShare — Free public nodes',
    uri: Uri.parse('https://sub.shadowsharing.com/sub'),
  ),
  SubscriptionSource(
    id: 'barabama-freenodes-merged',
    name: 'Barabama FreeNodes (Clash YAML)',
    uri: Uri.parse('https://raw.githubusercontent.com/Barabama/FreeNodes/main/nodes/merged.yaml'),
  ),
  SubscriptionSource(
    id: 'nodesradar-singbox',
    name: 'NodesRadar sing-box',
    uri: Uri.parse('https://radarhub.top/sing-box.json'),
  ),
  SubscriptionSource(
    id: 'nodesradar-v2ray',
    name: 'NodesRadar V2Ray',
    uri: Uri.parse('https://radarhub.top/v2ray.txt'),
  ),
  SubscriptionSource(
    id: 'pawdroid-free-servers',
    name: 'Pawdroid Free-servers',
    uri: Uri.parse('https://raw.githubusercontent.com/Pawdroid/Free-servers/main/sub'),
  ),
  SubscriptionSource(
    id: 'bin-network-free-vpn-configs',
    name: 'BIN-Network Free-VPN-Configs',
    uri: Uri.parse('https://raw.githubusercontent.com/BIN-Network/Free-VPN-Configs/main/catalog/all.txt'),
  ),
  SubscriptionSource(
    id: 'radikal-free-v2ray-configs',
    name: '0xRadikal Free V2Ray Configs',
    uri: Uri.parse('https://raw.githubusercontent.com/0xRadikal/Free-v2ray-Configs/main/top100.txt'),
  ),
];

class SubscriptionFetchResult {
  const SubscriptionFetchResult({
    required this.source,
    required this.configs,
    required this.rawContent,
  });

  final SubscriptionSource source;
  final List<ServerConfig> configs;
  /// Kept only until the native importer consumes it; never persist or log.
  final String rawContent;
}

class SubscriptionFetchException implements Exception {
  const SubscriptionFetchException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Fetches a feed only after an explicit user action.
/// Downloaded profiles are untrusted and are never connected automatically.
class SubscriptionSourceFetcher {
  SubscriptionSourceFetcher({
    HttpClient? client,
    ServerConfigParser parser = const ServerConfigParser(),
    this.maxBytes = 1024 * 1024,
    this.timeout = const Duration(seconds: 15),
    this.maxRedirects = 3,
  })  : _client = client ?? HttpClient(),
        _ownsClient = client == null,
        _parser = parser;

  final HttpClient _client;
  final bool _ownsClient;
  final ServerConfigParser _parser;
  final int maxBytes;
  final Duration timeout;
  final int maxRedirects;

  Future<SubscriptionFetchResult> fetch(SubscriptionSource source) async {
    try {
      final text = await _download(source.uri);
      final configs = _parser.parseSubscription(text, source: source.id);
      return SubscriptionFetchResult(
        source: source,
        configs: List.unmodifiable(configs),
        rawContent: text,
      );
    } on SubscriptionFetchException {
      rethrow;
    } on ConfigParseException {
      throw const SubscriptionFetchException('قالب فهرست دریافتی پشتیبانی نمی‌شود.');
    } on FormatException {
      throw const SubscriptionFetchException('متن فهرست دریافتی معتبر نیست.');
    } on SocketException {
      throw const SubscriptionFetchException('دریافت منبع ناموفق بود؛ اتصال اینترنت را بررسی کن.');
    } on HttpException {
      throw const SubscriptionFetchException('پاسخ منبع اینترنتی معتبر نبود.');
    } on Exception {
      throw const SubscriptionFetchException('دریافت این منبع با خطای غیرمنتظره روبه‌رو شد.');
    }
  }

  Future<String> _download(Uri initialUri) async {
    var uri = initialUri;
    if (uri.scheme != 'https' || uri.userInfo.isNotEmpty) {
      throw const SubscriptionFetchException('فقط نشانی HTTPS معتبر پذیرفته می‌شود.');
    }

    for (var redirect = 0; redirect <= maxRedirects; redirect++) {
      final request = await _client.getUrl(uri).timeout(timeout);
      request.followRedirects = false;
      request.headers.set(HttpHeaders.acceptHeader, 'text/plain, application/octet-stream');
      final response = await request.close().timeout(timeout);

      if (response.isRedirect) {
        final location = response.headers.value(HttpHeaders.locationHeader);
        await response.drain<void>();
        if (location == null || redirect == maxRedirects) {
          throw const SubscriptionFetchException('تعداد یا نشانی تغییرمسیرهای منبع معتبر نیست.');
        }
        final next = uri.resolve(location);
        if (next.scheme != 'https' || next.userInfo.isNotEmpty) {
          throw const SubscriptionFetchException('تغییرمسیر ناامن رد شد.');
        }
        uri = next;
        continue;
      }

      if (response.statusCode != HttpStatus.ok) {
        await response.drain<void>();
        throw const SubscriptionFetchException('منبع پاسخ موفق نداد.');
      }

      final declaredLength = response.contentLength;
      if (declaredLength > maxBytes) {
        await response.drain<void>();
        throw const SubscriptionFetchException('حجم فهرست از حد مجاز بیشتر است.');
      }

      final bytes = <int>[];
      await for (final chunk in response.timeout(timeout)) {
        if (bytes.length + chunk.length > maxBytes) {
          throw const SubscriptionFetchException('حجم فهرست از حد مجاز بیشتر است.');
        }
        bytes.addAll(chunk);
      }
      return utf8.decode(bytes, allowMalformed: false);
    }

    throw const SubscriptionFetchException('دریافت منبع کامل نشد.');
  }

  void close() {
    if (_ownsClient) _client.close(force: true);
  }
}
