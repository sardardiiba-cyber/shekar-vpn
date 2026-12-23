import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

void main() => runApp(const ShekarVpnApp());

const _mint = Color(0xFF21C7A5);
const _panel = Color(0xFF151F30);

class ShekarVpnApp extends StatelessWidget {
  const ShekarVpnApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'شِکَر VPN',
        debugShowCheckedModeBanner: false,
        locale: const Locale('fa'),
        supportedLocales: const [Locale('fa'), Locale('en')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(
            seedColor: _mint,
            brightness: Brightness.dark,
          ),
          scaffoldBackgroundColor: const Color(0xFF0B1220),
          appBarTheme: const AppBarTheme(backgroundColor: Color(0xFF0B1220)),
        ),
        home: const HomePage(),
      );
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _tab = 0;

  static const _pages = [
    _ConnectPage(),
    _SourcesPage(),
    _FinderPage(),
  ];

  @override
  Widget build(BuildContext context) => Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          appBar: AppBar(
            centerTitle: true,
            title: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.shield_rounded, color: _mint),
                SizedBox(width: 8),
                Text('شِکَر VPN', style: TextStyle(fontWeight: FontWeight.w800)),
              ],
            ),
          ),
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 620),
                child: IndexedStack(index: _tab, children: _pages),
              ),
            ),
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _tab,
            onDestinationSelected: (value) => setState(() => _tab = value),
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.power_settings_new_rounded),
                label: 'اتصال',
              ),
              NavigationDestination(
                icon: Icon(Icons.cloud_download_outlined),
                label: 'منابع اشتراک',
              ),
              NavigationDestination(
                icon: Icon(Icons.radar_rounded),
                label: 'شکارچی سرور',
              ),
            ],
          ),
        ),
      );
}

class _ConnectPage extends StatelessWidget {
  const _ConnectPage();

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.all(22),
        children: [
          const SizedBox(height: 22),
          Center(
            child: Container(
              width: 132,
              height: 132,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _mint.withValues(alpha: .10),
                border: Border.all(color: _mint.withValues(alpha: .65), width: 2),
              ),
              child: const Icon(Icons.shield_rounded, size: 70, color: _mint),
            ),
          ),
          const SizedBox(height: 25),
          const Text(
            'اینترنت امن‌تر، با کنترل خودت',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          const Text(
            'سرور را خودت بررسی و انتخاب می‌کنی؛ اتصال فقط پس از آماده‌شدن موتور VPN فعال خواهد شد.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white70, height: 1.9),
          ),
          const SizedBox(height: 24),
          const _InfoTile(
            icon: Icons.construction_outlined,
            title: 'موتور اتصال',
            subtitle: 'هنوز پیاده‌سازی نشده است',
            color: Colors.orangeAccent,
          ),
          const SizedBox(height: 12),
          const _InfoTile(
            icon: Icons.verified_user_outlined,
            title: 'حالت امنیتی',
            subtitle: 'اتصال خودکار به سرورهای ناشناس غیرفعال است',
          ),
          const SizedBox(height: 22),
          FilledButton.icon(
            onPressed: null,
            icon: const Icon(Icons.lock_outline),
            label: const Text('اتصال در نسخهٔ بعدی فعال می‌شود'),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(54),
            ),
          ),
          const SizedBox(height: 14),
          const Center(
            child: Text(
              'نسخهٔ توسعه‌ای ۰٫۱ • اتصال واقعی هنوز در دسترس نیست',
              style: TextStyle(fontSize: 11, color: Colors.white54),
            ),
          ),
        ],
      );
}

class _SourcesPage extends StatelessWidget {
  const _SourcesPage();

  static const sources = [
    ('Barabama FreeNodes', 'فهرست عمومی کانفیگ‌های Clash'),
    ('NodesRadar', 'فهرست‌های sing-box و V2Ray'),
    ('Pawdroid Free-servers', 'مجموعهٔ عمومی کانفیگ‌ها'),
    ('BIN-Network', 'فهرست عمومی کانفیگ‌های VPN'),
    ('0xRadikal', 'فهرست عمومی V2Ray'),
  ];

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.all(18),
        children: [
          const Text('منابع اشتراک', style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          const Text(
            'این منابع فقط در کاتالوگ ثبت شده‌اند. دریافت، تحلیل و اعتبارسنجی آن‌ها هنوز فعال نیست.',
            style: TextStyle(color: Colors.white70, height: 1.8),
          ),
          const SizedBox(height: 14),
          const _WarningCard(
            text: 'کانفیگ‌های عمومی ناشناس و غیرقابل‌اعتمادند. فعلاً هیچ‌کدام به‌صورت خودکار فعال نمی‌شوند.',
          ),
          const SizedBox(height: 12),
          for (final source in sources)
            Card(
              color: _panel,
              child: ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Color(0x2221C7A5),
                  child: Icon(Icons.cloud_outlined, color: _mint),
                ),
                title: Text(source.$1),
                subtitle: Text(source.$2, style: const TextStyle(color: Colors.white60)),
                trailing: const Chip(label: Text('غیرفعال')),
              ),
            ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: null,
            icon: const Icon(Icons.refresh),
            label: const Text('به‌روزرسانی منابع در نسخهٔ بعدی'),
          ),
        ],
      );
}

class _FinderPage extends StatelessWidget {
  const _FinderPage();

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.all(18),
        children: const [
          Text('شکارچی سرور', style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold)),
          SizedBox(height: 8),
          Text(
            'جمع‌آوری سرورها، بررسی تأخیر و نمایش کشور و وضعیت اتصال در این بخش انجام خواهد شد.',
            style: TextStyle(color: Colors.white70, height: 1.8),
          ),
          SizedBox(height: 18),
          _WarningCard(
            text: 'هنوز هیچ سرور واقعی آزمایش نشده است؛ برای جلوگیری از نمایش اطلاعات گمراه‌کننده، فهرست نتایج خالی است.',
          ),
          SizedBox(height: 24),
          Center(child: Icon(Icons.radar_rounded, size: 76, color: Colors.white24)),
          SizedBox(height: 12),
          Center(
            child: Text('هنوز سروری برای نمایش وجود ندارد',
                style: TextStyle(color: Colors.white70, fontWeight: FontWeight.w600)),
          ),
          SizedBox(height: 8),
          Center(
            child: Text('پس از آماده‌شدن دریافت‌کننده و موتور آزمایش، نتایج اینجا ظاهر می‌شوند.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white54, height: 1.8)),
          ),
          SizedBox(height: 24),
          _InfoTile(
            icon: Icons.speed_outlined,
            title: 'تأخیر و سرعت',
            subtitle: 'اندازه‌گیری واقعی هنوز فعال نیست',
          ),
          SizedBox(height: 10),
          _InfoTile(
            icon: Icons.public,
            title: 'کشور سرور',
            subtitle: 'نمایش بر اساس پایگاه دادهٔ محلی در مرحلهٔ بعد',
          ),
        ],
      );
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.color = _mint,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: _panel,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white10),
        ),
        child: Row(
          children: [
            Icon(icon, color: color, size: 25),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text(subtitle, style: const TextStyle(color: Colors.white60, fontSize: 12)),
                ],
              ),
            ),
          ],
        ),
      );
}

class _WarningCard extends StatelessWidget {
  const _WarningCard({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0x22F2A93B),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.orangeAccent.withValues(alpha: .35)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.warning_amber_rounded, color: Colors.orangeAccent),
            const SizedBox(width: 10),
            Expanded(child: Text(text, style: const TextStyle(height: 1.7))),
          ],
        ),
      );
}
