import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shekar_vpn/main.dart';

void main() {
  testWidgets('shows the simplified Persian VPN home screen', (tester) async {
    await tester.pumpWidget(const ShekarVpnApp());
    await tester.pump();

    expect(find.text('شِکَر VPN'), findsOneWidget);
    expect(find.text('اتصال'), findsOneWidget);
    expect(find.text('سرورهای رسمی Fortiva'), findsOneWidget);
    expect(find.text('سرور اختصاصی من'), findsOneWidget);
    expect(find.text('سرورهای عمومی کاربران'), findsOneWidget);
    expect(find.text('آخرین سرور: هنوز انتخاب نشده'), findsOneWidget);
  });

  testWidgets('keeps advanced actions inside the overflow menu', (tester) async {
    await tester.pumpWidget(const ShekarVpnApp());
    await tester.pump();

    expect(find.byIcon(Icons.more_vert), findsOneWidget);
    expect(find.text('منابع اشتراک'), findsNothing);
    expect(find.text('شکارچی سرور'), findsNothing);
  });
}
