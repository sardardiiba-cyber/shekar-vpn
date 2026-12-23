import 'dart:convert';

import 'server_config.dart';

/// Parses a deliberately small, explicit subset of common share-link formats.
/// It does not claim that a parsed node is reachable, safe, or connectable.
class ServerConfigParser {
  const ServerConfigParser();

  static const int maxInputLength = 5 * 1024 * 1024;
  static const int maxEntries = 10000;

  List<ServerConfig> parseSubscription(
    String input, {
    String source = 'manual',
  }) {
    if (input.length > maxInputLength) {
      throw const ConfigParseException('حجم ورودی بیش از حد مجاز است.');
    }

    final text = _decodeSubscriptionText(input.trim());
    final lines = text
        .split(RegExp(r'[\r\n]+'))
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty && !line.startsWith('#'))
        .toList(growable: false);

    if (lines.length > maxEntries) {
      throw const ConfigParseException('تعداد کانفیگ‌ها بیش از حد مجاز است.');
    }

    final parsed = <ServerConfig>[];
    final seen = <String>{};
    for (final line in lines) {
      if (!RegExp(r'^(vless|vmess|trojan|ss)://', caseSensitive: false)
          .hasMatch(line)) {
        continue;
      }
      try {
        final config = parseUri(line, source: source);
        if (seen.add(config.id)) parsed.add(config);
      } on ConfigParseException {
        // Invalid entries are skipped; they are never treated as usable nodes.
      } on FormatException {
        // Malformed encodings are ignored without exposing input credentials.
      }
    }
    return List.unmodifiable(parsed);
  }

  ServerConfig parseUri(String input, {String source = 'manual'}) {
    if (input.length > 16384) {
      throw const ConfigParseException('طول لینک بیش از حد مجاز است.');
    }
    try {
      // Uri.parse intentionally does not validate percent-escape syntax.
      // Reject malformed escapes before decoding credentials or metadata.
      if (RegExp(r'%(?![0-9A-Fa-f]{2})').hasMatch(input)) {
        throw const ConfigParseException('ساختار یا کدگذاری لینک معتبر نیست.');
      }
      final scheme = input.split(':').first.toLowerCase();
      switch (scheme) {
        case 'vless':
          return _parseUriConfig(input, ServerProtocol.vless, source);
        case 'trojan':
          return _parseUriConfig(input, ServerProtocol.trojan, source);
        case 'vmess':
          return _parseVmess(input, source);
        case 'ss':
          return _parseShadowsocks(input, source);
        default:
          throw const ConfigParseException('پروتکل پشتیبانی نمی‌شود.');
      }
    } on ConfigParseException {
      rethrow;
    } on FormatException {
      // Never include the original link: it may contain a password or UUID.
      throw const ConfigParseException('ساختار یا کدگذاری لینک معتبر نیست.');
    }
  }

  ServerConfig _parseUriConfig(
    String input,
    ServerProtocol protocol,
    String source,
  ) {
    final uri = Uri.parse(input);
    final host = _validatedHost(uri.host);
    final port = _validatedPort(uri.port);
    final credential = Uri.decodeComponent(uri.userInfo);
    if (credential.isEmpty) {
      throw const ConfigParseException('اطلاعات ورود در لینک وجود ندارد.');
    }
    if (protocol == ServerProtocol.vless && !_looksLikeUuid(credential)) {
      throw const ConfigParseException('شناسهٔ VLESS معتبر نیست.');
    }
    final query = uri.queryParameters;
    return ServerConfig(
      id: _fingerprint(protocol, host, port, credential),
      protocol: protocol,
      host: host,
      port: port,
      name: _safeName(uri.fragment, host),
      source: source,
      uuid: protocol == ServerProtocol.vless ? credential : null,
      password: protocol == ServerProtocol.trojan ? credential : null,
      encryption: query['encryption'],
      network: query['type'],
      security: query['security'],
      serverName: query['sni'] ?? query['servername'],
      rawUri: input,
    );
  }

  ServerConfig _parseVmess(String input, String source) {
    final payload = input.substring(input.indexOf('://') + 3);
    final decoded = _decodeBase64(payload);
    final value = jsonDecode(decoded);
    if (value is! Map<String, dynamic>) {
      throw const ConfigParseException('ساختار VMess معتبر نیست.');
    }
    final host = _validatedHost((value['add'] ?? '').toString());
    final port = _validatedPort(int.tryParse((value['port'] ?? '').toString()) ?? 0);
    final uuid = (value['id'] ?? '').toString();
    if (!_looksLikeUuid(uuid)) {
      throw const ConfigParseException('شناسهٔ VMess معتبر نیست.');
    }
    final name = _safeName((value['ps'] ?? '').toString(), host);
    return ServerConfig(
      id: _fingerprint(ServerProtocol.vmess, host, port, uuid),
      protocol: ServerProtocol.vmess,
      host: host,
      port: port,
      name: name,
      source: source,
      uuid: uuid,
      encryption: (value['scy'] ?? 'auto').toString(),
      network: (value['net'] ?? '').toString(),
      security: (value['tls'] ?? '').toString(),
      serverName: (value['sni'] ?? '').toString(),
      rawUri: input,
    );
  }

  ServerConfig _parseShadowsocks(String input, String source) {
    final uri = Uri.parse(input);
    String method;
    String secret;
    String host;
    int port;

    if (uri.host.isNotEmpty && uri.userInfo.isNotEmpty) {
      final userInfo = _decodeBase64IfNeeded(uri.userInfo);
      final separator = userInfo.indexOf(':');
      if (separator <= 0) {
        throw const ConfigParseException('روش رمزنگاری Shadowsocks مشخص نیست.');
      }
      method = userInfo.substring(0, separator);
      secret = userInfo.substring(separator + 1);
      host = _validatedHost(uri.host);
      port = _validatedPort(uri.port);
    } else {
      final encoded = input.substring(input.indexOf('://') + 3).split('#').first;
      final decoded = _decodeBase64(encoded);
      final at = decoded.lastIndexOf('@');
      if (at <= 0) {
        throw const ConfigParseException('قالب قدیمی Shadowsocks معتبر نیست.');
      }
      final auth = decoded.substring(0, at);
      final endpoint = Uri.parse('ss://placeholder@${decoded.substring(at + 1)}');
      final separator = auth.indexOf(':');
      if (separator <= 0) {
        throw const ConfigParseException('اطلاعات رمزنگاری Shadowsocks ناقص است.');
      }
      method = auth.substring(0, separator);
      secret = auth.substring(separator + 1);
      host = _validatedHost(endpoint.host);
      port = _validatedPort(endpoint.port);
    }

    if (method.isEmpty || secret.isEmpty) {
      throw const ConfigParseException('اطلاعات Shadowsocks ناقص است.');
    }
    return ServerConfig(
      id: _fingerprint(ServerProtocol.shadowsocks, host, port, '$method:$secret'),
      protocol: ServerProtocol.shadowsocks,
      host: host,
      port: port,
      name: _safeName(uri.fragment, host),
      source: source,
      password: secret,
      encryption: method,
      rawUri: input,
    );
  }

  String _decodeSubscriptionText(String input) {
    if (input.isEmpty || input.contains('://')) return input;
    try {
      final decoded = _decodeBase64(input.replaceAll(RegExp(r'\s+'), ''));
      if (decoded.contains('://') || decoded.contains('\n')) return decoded;
    } on FormatException {
      // The input may simply be plain text.
    }
    return input;
  }

  String _decodeBase64IfNeeded(String value) {
    if (value.contains(':')) return Uri.decodeComponent(value);
    try {
      return _decodeBase64(value);
    } on FormatException {
      return Uri.decodeComponent(value);
    }
  }

  String _decodeBase64(String value) {
    final normalized = value.replaceAll('-', '+').replaceAll('_', '/');
    final padded = normalized.padRight((normalized.length + 3) ~/ 4 * 4, '=');
    return utf8.decode(base64.decode(padded), allowMalformed: false);
  }

  String _validatedHost(String host) {
    final value = host.trim();
    if (value.isEmpty || value.length > 253 ||
        value.contains('/') || value.contains('@') ||
        value.contains(' ') || value.contains('\\')) {
      throw const ConfigParseException('نشانی سرور معتبر نیست.');
    }
    return value;
  }

  int _validatedPort(int port) {
    if (port < 1 || port > 65535) {
      throw const ConfigParseException('شمارهٔ درگاه معتبر نیست.');
    }
    return port;
  }

  bool _looksLikeUuid(String value) =>
      RegExp(r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[1-8][0-9a-fA-F]{3}-[89abAB][0-9a-fA-F]{3}-[0-9a-fA-F]{12}$')
          .hasMatch(value);

  String _safeName(String fragment, String fallback) {
    final decoded = Uri.decodeComponent(fragment);
    final clean = decoded.replaceAll(RegExp(r'[\x00-\x1F]'), '').trim();
    if (clean.isEmpty) return fallback;
    return clean.length > 80 ? clean.substring(0, 80) : clean;
  }

  String _fingerprint(
    ServerProtocol protocol,
    String host,
    int port,
    String credential,
  ) {
    // Stable local FNV-1a fingerprint; not a cryptographic identity.
    var hash = 0x811c9dc5;
    for (final byte in utf8.encode(credential)) {
      hash = ((hash ^ byte) * 0x01000193) & 0xffffffff;
    }
    final fingerprint = hash.toRadixString(16).padLeft(8, '0');
    return '${protocol.name}|$host|$port|$fingerprint';
  }
}
