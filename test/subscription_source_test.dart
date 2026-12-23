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

    test('does not silently enable unsupported YAML or JSON feeds', () {
      final ids = enabledSubscriptionSources.map((source) => source.id).toSet();
      expect(ids, isNot(contains('barabama-freenodes-merged')));
      expect(ids, isNot(contains('nodesradar-singbox')));
    });
  });
}
