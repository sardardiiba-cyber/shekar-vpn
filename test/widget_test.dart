import 'package:flutter_test/flutter_test.dart';
import 'package:shekar_vpn/main.dart';

void main() {
  testWidgets('shows the three main sections', (tester) async {
    await tester.pumpWidget(const ShekarVpnApp());

    expect(find.text('شِکَر VPN'), findsOneWidget);
    expect(find.text('اتصال'), findsOneWidget);
    expect(find.text('منابع اشتراک'), findsAtLeastNWidgets(1));
    expect(find.text('شکارچی سرور'), findsOneWidget);
  });

  testWidgets('connect page offers automatic discovery and a prominent connect action',
      (tester) async {
    await tester.pumpWidget(const ShekarVpnApp());
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('اتصال به سرور انتخاب‌شده'), findsOneWidget);
    expect(find.text('دریافت دوباره سرورها'), findsOneWidget);
  });

  testWidgets('sources page announces automatic refresh', (tester) async {
    await tester.pumpWidget(const ShekarVpnApp());
    await tester.tap(find.text('منابع اشتراک'));
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('منابع اشتراک'), findsOneWidget);
    expect(find.textContaining('دریافت منابع پشتیبانی‌شده به‌صورت خودکار'), findsOneWidget);
  });
}
