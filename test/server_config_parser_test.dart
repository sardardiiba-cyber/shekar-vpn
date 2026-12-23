import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shekar_vpn/server/server_config.dart';
import 'package:shekar_vpn/server/server_config_parser.dart';

void main() {
  const parser = ServerConfigParser();
  const uuid = '123e4567-e89b-42d3-a456-426614174000';

  test('parses VLESS URI and retains source attribution', () {
    final node = parser.parseUri(
      'vless://$uuid@example.com:443?type=ws&security=tls#Example',
      source: 'unit-test',
    );

    expect(node.protocol, ServerProtocol.vless);
    expect(node.host, 'example.com');
    expect(node.port, 443);
    expect(node.name, 'Example');
    expect(node.source, 'unit-test');
    expect(node.hasRequiredCredentials, isTrue);
  });

  test('parses Trojan URI', () {
    final node = parser.parseUri('trojan://secret@example.org:8443#Test');
    expect(node.protocol, ServerProtocol.trojan);
    expect(node.password, 'secret');
    expect(node.port, 8443);
  });

  test('parses VMess base64 JSON', () {
    final json = jsonEncode({
      'add': 'vmess.example.net',
      'port': '443',
      'id': uuid,
      'ps': 'VMess node',
      'net': 'ws',
      'tls': 'tls',
    });
    final encoded = base64.encode(utf8.encode(json));
    final node = parser.parseUri('vmess://$encoded');
    expect(node.protocol, ServerProtocol.vmess);
    expect(node.host, 'vmess.example.net');
    expect(node.network, 'ws');
  });

  test('parses Shadowsocks SIP002 URI', () {
    final auth = base64.encode(utf8.encode('aes-128-gcm:secret'));
    final node = parser.parseUri('ss://$auth@ss.example.com:8388#SS');
    expect(node.protocol, ServerProtocol.shadowsocks);
    expect(node.encryption, 'aes-128-gcm');
    expect(node.password, 'secret');
    expect(node.port, 8388);
  });

  test('rejects invalid port and malformed credentials', () {
    expect(
      () => parser.parseUri('trojan://secret@example.com:70000'),
      throwsA(isA<ConfigParseException>()),
    );
    expect(
      () => parser.parseUri('vless://not-a-uuid@example.com:443'),
      throwsA(isA<ConfigParseException>()),
    );
  });

  test('subscription parser skips invalid and duplicate lines', () {
    final first = 'trojan://secret@example.com:443#A';
    final nodes = parser.parseSubscription('$first\nnot-a-node\n$first');
    expect(nodes, hasLength(1));
  });

  test('malformed percent encoding returns a safe parser error', () {
    expect(
      () => parser.parseUri('trojan://bad%ZZ@example.com:443'),
      throwsA(
        isA<ConfigParseException>().having(
          (error) => error.message,
          'message',
          'ساختار یا کدگذاری لینک معتبر نیست.',
        ),
      ),
    );
  });

  test('decodes URL-safe unpadded Base64 subscription text', () {
    final first = 'trojan://secret@example.com:443#A';
    final encoded = base64Url.encode(utf8.encode(first)).replaceAll('=', '');
    final nodes = parser.parseSubscription(encoded);
    expect(nodes, hasLength(1));
    expect(nodes.single.host, 'example.com');
  });

  test('rejects oversized direct links before parsing', () {
    final oversized = 'trojan://' + ('a' * 16384);
    expect(
      () => parser.parseUri(oversized),
      throwsA(isA<ConfigParseException>()),
    );
  });
}
