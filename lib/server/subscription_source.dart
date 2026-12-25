import 'dart:convert';
import 'dart:io';

import 'server_config.dart';
import 'server_config_parser.dart';

class SubscriptionSource {
  const SubscriptionSource({
    required this.id,
    required this.name,
    required this.uri,
    this.fallbackUris = const [],
  });

  final String id;
  final String name;
  final Uri uri;
  final List<Uri> fallbackUris;

  List<Uri> get candidates => [uri, ...fallbackUris];
}

/// Public feeds are untrusted. Prefer their official raw endpoint, then use
/// a CDN mirror when raw GitHub is blocked by the user's network.
final enabledSubscriptionSources = <SubscriptionSource>[
  // NodesRadar publishes a V2Ray-format feed containing nodes that passed
  // its external HTTP/HTTPS proxy checks. It refreshes several times daily.
  SubscriptionSource(
    id: 'nodesradar-verified-ermaozi',
    name: 'NodesRadar – tested nodes',
    uri: Uri.parse('https://radarhub.top/by-source/ermaozi-get-subscribe.txt'),
  ),
  // Au1rxx republishes a curated, checked V2Ray subscription hourly.
  SubscriptionSource(
    id: 'au1rxx-verified',
    name: 'Au1rxx – verified subscription',
    uri: Uri.parse('https://raw.githubusercontent.com/Au1rxx/free-vpn-subscriptions/main/output/v2ray-base64.txt'),
    fallbackUris: [
      Uri.parse('https://cdn.jsdelivr.net/gh/Au1rxx/free-vpn-subscriptions@main/output/v2ray-base64.txt'),
    ],
  ),
  // Pawdroid refreshes and speed-tests its public nodes throughout the day.
  SubscriptionSource(
    id: 'pawdroid-free-servers',
    name: 'Pawdroid – updated free nodes',
    uri: Uri.parse('https://raw.githubusercontent.com/Pawdroid/Free-servers/main/static/sub_en'),
    fallbackUris: [
      Uri.parse('https://cdn.jsdelivr.net/gh/Pawdroid/Free-servers@main/static/sub_en'),
    ],
  ),
];

class SubscriptionFetchResult {
  const SubscriptionFetchResult({
    required this.source,
    required this.configs,
    required this.rawContent,
    required this.usedUri,
  });

  final SubscriptionSource source;
  final List<ServerConfig> configs;
  /// Kept only until the native importer consumes it; never persist or log.
  final String rawContent;
  final Uri usedUri;
}

class SubscriptionFetchException implements Exception {
  const SubscriptionFetchException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Fetches a feed only after an explicit user action. A mirror is attempted
/// only when the primary URL fails or returns no compatible share links.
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
    String lastError = 'دریافت این منبع ناموفق بود.';
    for (final uri in source.candidates) {
      try {
        final text = await _download(uri);
        final configs = _parser.parseSubscription(text, source: source.id);
        // Hysteria2 and newer formats are handled by the native sing-box
        // importer, so only reject a body that is genuinely empty.
        if (text.trim().isEmpty) {
          lastError = 'منبع فهرست خالی برگرداند.';
          continue;
        }
        return SubscriptionFetchResult(
          source: source,
          configs: List.unmodifiable(configs),
          rawContent: text,
          usedUri: uri,
        );
      } on SubscriptionFetchException catch (error) {
        lastError = error.message;
      } on ConfigParseException {
        lastError = 'قالب فهرست دریافتی پشتیبانی نمی‌شود.';
      } on FormatException {
        lastError = 'متن فهرست دریافتی معتبر نیست.';
      } on SocketException {
        lastError = 'دسترسی به منبع ممکن نشد؛ اتصال یا محدودیت شبکه را بررسی کن.';
      } on HttpException {
        lastError = 'پاسخ منبع اینترنتی معتبر نبود.';
      } on Exception {
        lastError = 'دریافت این منبع با خطای غیرمنتظره روبه‌رو شد.';
      }
    }
    throw SubscriptionFetchException(lastError);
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
      request.headers.set(HttpHeaders.userAgentHeader, 'ShekarVPN/1.0 (Android)');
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
