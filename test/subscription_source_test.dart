import 'package:flutter_test/flutter_test.dart';
import 'package:shekar_vpn/server/subscription_source.dart';

void main() {
  group('enabled subscription sources', () {
    test('use HTTPS and have unique stable identifiers', () {
      final ids = enabledSubscriptionSources.map((source) => source.id).toList();
      expect(ids.toSet().length, ids.length);
      expect(enabledSubscriptionSources, isNotEmpty);
      for (final source in enabledSubscriptionSources) {
        expect(source.uri.scheme, 'https');
        expect(source.uri.userInfo, isEmpty);
        expect(source.name, isNotEmpty);
      }
    });

    test('prioritizes the NodesRadar tested-only V2Ray feed', () {
      final source = enabledSubscriptionSources.first;
      expect(source.id, 'nodesradar-verified-ermaozi');
      expect(source.uri.toString(),
          'https://radarhub.top/by-source/ermaozi-get-subscribe.txt');
    });

    test('uses the current Pawdroid subscription path and CDN fallback', () {
      final source = enabledSubscriptionSources
          .singleWhere((source) => source.id == 'pawdroid-free-servers');
      expect(source.uri.path, '/Pawdroid/Free-servers/main/static/sub_en');
      expect(source.fallbackUris, isNotEmpty);
      expect(source.candidates.every((uri) => uri.scheme == 'https'), isTrue);
    });

    test('provides a mirror for raw GitHub feeds', () {
      for (final source in enabledSubscriptionSources.where(
          (source) => source.uri.host == 'raw.githubusercontent.com')) {
        expect(source.fallbackUris, isNotEmpty);
        expect(source.fallbackUris.first.host, 'cdn.jsdelivr.net');
      }
    });

    test('does not silently enable unsupported YAML or JSON feeds', () {
      final ids = enabledSubscriptionSources.map((source) => source.id).toSet();
      expect(ids, isNot(contains('barabama-freenodes-merged')));
      expect(ids, isNot(contains('nodesradar-singbox')));
    });
  });
}
