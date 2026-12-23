import 'package:flutter_test/flutter_test.dart';
import 'package:shekar_vpn/main.dart';

void main() {
  testWidgets('shows the three main sections', (tester) async {
    await tester.pumpWidget(const ShekarVpnApp());

    expect(find.text('شِکَر VPN'), findsOneWidget);
    expect(find.text('اتصال'), findsOneWidget);
    expect(find.text('منابع اشتراک'), findsOneWidget);
    expect(find.text('شکارچی سرور'), findsOneWidget);
  });

  testWidgets('finder explains that no real servers were tested', (tester) async {
    await tester.pumpWidget(const ShekarVpnApp());
    await tester.tap(find.text('شکارچی سرور'));
    await tester.pumpAndSettle();

    expect(find.text('هنوز سروری وارد نشده است'), findsOneWidget);
    expect(find.textContaining('هیچ سروری خودکار انتخاب یا متصل نمی‌شود'), findsOneWidget);
  });
}
