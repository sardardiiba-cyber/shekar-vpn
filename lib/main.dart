import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:sing_box/sing_box.dart';
import 'server/subscription_source.dart';
import 'tunnel/tunnel_engine.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await TunnelEngine.instance.initialize();
  runApp(const ShekarVpnApp());
}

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

  Future<void> _connect(BuildContext context) async {
    final controller = TextEditingController();
    final link = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('افزودن لینک سرور'),
        content: TextField(
          controller: controller,
          minLines: 2,
          maxLines: 5,
          autocorrect: false,
          enableSuggestions: false,
          decoration: const InputDecoration(
            hintText: 'لینک VLESS، VMess، Trojan، Shadowsocks و موارد پشتیبانی‌شده',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('انصراف'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, controller.text.trim()),
            child: const Text('ادامه'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (link == null || link.isEmpty || !context.mounted) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('هشدار امنیتی سرور'),
        content: const Text(
          'اپراتور سرور ناشناس ممکن است اطلاعات اتصال و مقصدهای ترافیک را مشاهده کند. برای حساب‌های بانکی، ایمیل و اطلاعات حساس از سرورهای عمومی استفاده نکن.',
          style: TextStyle(height: 1.8),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('بازگشت'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('تأیید و اتصال'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    try {
      await TunnelEngine.instance.connect(link);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تونل VPN برقرار شد. عبور واقعی ترافیک باید جداگانه بررسی شود.')),
        );
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('اتصال برقرار نشد؛ لینک، مجوز VPN یا دسترسی سرور را بررسی کن.')),
        );
      }
    }
  }

  Future<void> _disconnect(BuildContext context) async {
    try {
      await TunnelEngine.instance.disconnect();
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('قطع اتصال کامل نشد؛ وضعیت VPN گوشی را بررسی کن.')),
        );
      }
    }
  }

  String _statusLabel(String? status) {
    switch (status) {
      case 'connected':
        return 'تونل برقرار است';
      case 'connecting':
        return 'در حال برقراری تونل…';
      case 'disconnecting':
        return 'در حال قطع اتصال…';
      case 'disconnected':
        return 'قطع';
      default:
        return 'وضعیت هنوز دریافت نشده';
    }
  }

  @override
  Widget build(BuildContext context) => StreamBuilder(
        stream: TunnelEngine.instance.isInitialized
            ? TunnelEngine.instance.watchStatus()
            : null,
        initialData: TunnelEngine.instance.isInitialized
            ? TunnelEngine.instance.status
            : null,
        builder: (context, snapshot) {
          final status = snapshot.data?.name;
          final connected = status == 'connected';
          final busy = status == 'connecting' || status == 'disconnecting';
          final ready = TunnelEngine.instance.isInitialized;

          return ListView(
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
                  child: Icon(
                    connected ? Icons.shield_rounded : Icons.shield_outlined,
                    size: 70,
                    color: connected ? _mint : Colors.white54,
                  ),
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
                'لینک سرور را خودت وارد و اتصال را با تأیید آگاهانه شروع می‌کنی. هیچ سرور عمومی خودکار انتخاب نمی‌شود.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white70, height: 1.9),
              ),
              const SizedBox(height: 24),
              _InfoTile(
                icon: Icons.settings_ethernet,
                title: 'موتور اتصال',
                subtitle: ready
                    ? _statusLabel(status)
                    : (TunnelEngine.instance.initializationError ?? 'در دسترس نیست'),
                color: ready ? _mint : Colors.orangeAccent,
              ),
              const SizedBox(height: 12),
              const _InfoTile(
                icon: Icons.verified_user_outlined,
                title: 'حالت امنیتی',
                subtitle: 'اتصال دستی؛ هشدار پیش از استفاده از سرور ناشناس',
              ),
              const SizedBox(height: 22),
              FilledButton.icon(
                onPressed: !ready || busy
                    ? null
                    : connected
                        ? () => _disconnect(context)
                        : () => _connect(context),
                icon: Icon(connected ? Icons.stop_circle_outlined : Icons.link),
                label: Text(
                  busy
                      ? 'لطفاً صبر کن…'
                      : connected
                          ? 'قطع اتصال VPN'
                          : 'وارد کردن لینک و اتصال',
                ),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(54),
                ),
              ),
              const SizedBox(height: 14),
              const _WarningCard(
                text: 'نمایش وضعیت «متصل» یعنی سرویس تونل راه‌اندازی شده است؛ هنوز تضمین نمی‌کند که همهٔ سایت‌ها و DNS بدون نشت کار می‌کنند. این موارد باید جداگانه آزمایش شوند.',
              ),
              const SizedBox(height: 14),
              const Center(
                child: Text(
                  'نسخهٔ توسعه‌ای • اتصال واقعی اندروید در مرحلهٔ آزمایش است',
                  style: TextStyle(fontSize: 11, color: Colors.white54),
                ),
              ),
            ],
          );
        },
      );
}

class _SourcesPage extends StatefulWidget {
  const _SourcesPage();

  @override
  State<_SourcesPage> createState() => _SourcesPageState();
}

class _SourcesPageState extends State<_SourcesPage> {
  final _fetcher = SubscriptionSourceFetcher();
  final Map<String, int> _counts = {};
  final Map<String, String> _errors = {};
  bool _loading = false;

  @override
  void dispose() {
    _fetcher.close();
    super.dispose();
  }

  Future<void> _refresh() async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _counts.clear();
      _errors.clear();
    });

    for (final source in enabledSubscriptionSources) {
      if (!mounted) return;
      try {
        final result = await _fetcher.fetch(source);
        if (!mounted) return;
        final previous = (await TunnelEngine.instance.getServerConfigs())
            .where((server) => server.subscriptionId == source.id)
            .toList();
        final imported = await TunnelEngine.instance.importSubscriptionContent(
          result.rawContent,
          subscriptionId: source.id,
        );
        if (imported.isNotEmpty) {
          for (final oldServer in previous) {
            await SingBox.instance.removeServerConfig(oldServer.id);
          }
          if (!mounted) return;
          setState(() => _counts[source.id] = imported.length);
        } else {
          if (!mounted) return;
          setState(() => _errors[source.id] = 'در این منبع کانفیگ قابل‌استفاده‌ای پیدا نشد؛ فهرست قبلی حفظ شد.');
        }
      } on SubscriptionFetchException catch (error) {
        if (!mounted) return;
        setState(() => _errors[source.id] = error.message);
      } catch (_) {
        if (!mounted) return;
        setState(() => _errors[source.id] = 'واردکردن این فهرست در موتور VPN ناموفق بود.');
      }
    }

    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.all(18),
        children: [
          const Text('منابع اشتراک', style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          const Text(
            'با فشردن دکمهٔ زیر، فهرست‌های متنی پشتیبانی‌شده دریافت و لینک‌های قابل‌خواندن استخراج می‌شوند. هیچ سروری خودکار متصل نمی‌شود.',
            style: TextStyle(color: Colors.white70, height: 1.8),
          ),
          const SizedBox(height: 14),
          const _WarningCard(
            text: 'کانفیگ‌های عمومی ناشناس و غیرقابل‌اعتمادند. دریافت و شمارش آن‌ها به معنی سالم بودن، امن بودن یا قابل‌اتصال بودن نیست.',
          ),
          const SizedBox(height: 12),
          for (final source in enabledSubscriptionSources)
            Card(
              color: _panel,
              child: ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Color(0x2221C7A5),
                  child: Icon(Icons.cloud_outlined, color: _mint),
                ),
                title: Text(source.name),
                subtitle: Text(
                  _errors.containsKey(source.id)
                      ? _errors[source.id]!
                      : _counts.containsKey(source.id)
                          ? 'لینک‌های قابل‌تجزیه: ${_counts[source.id]} • هنوز آزمایش اتصال نشده'
                          : 'هنوز دریافت نشده',
                  style: const TextStyle(color: Colors.white60),
                ),
                trailing: Icon(
                  _errors.containsKey(source.id)
                      ? Icons.error_outline
                      : _counts.containsKey(source.id)
                          ? Icons.check_circle_outline
                          : Icons.hourglass_empty,
                  color: _errors.containsKey(source.id)
                      ? Colors.orangeAccent
                      : _counts.containsKey(source.id)
                          ? _mint
                          : Colors.white38,
                ),
              ),
            ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _loading ? null : _refresh,
            icon: _loading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh),
            label: Text(_loading ? 'در حال دریافت فهرست‌ها…' : 'دریافت و به‌روزرسانی منابع'),
          ),
          const SizedBox(height: 8),
          const Text(
            'فعلاً فقط فهرست‌های متنی V2Ray و لینک‌های اشتراک خوانده می‌شوند. منابع YAML مربوط به Clash و فایل‌های JSON مربوط به sing-box تا زمان پیاده‌سازی مبدل اختصاصی غیرفعال می‌مانند.',
            style: TextStyle(color: Colors.white54, fontSize: 12, height: 1.7),
          ),
        ],
      );
}

class _FinderPage extends StatefulWidget {
  const _FinderPage();

  @override
  State<_FinderPage> createState() => _FinderPageState();
}

class _FinderPageState extends State<_FinderPage> {
  List<SingBoxServerConfig> _servers = [];
  final Map<String, SingBoxPingResult> _tests = {};
  String? _selectedId;
  bool _loading = false;
  bool _testing = false;
  StreamSubscription<SingBoxPingResult>? _testSubscription;

  @override
  void initState() {
    super.initState();
    _loadServers();
  }

  @override
  void dispose() {
    _testSubscription?.cancel();
    super.dispose();
  }

  Future<void> _loadServers() async {
    if (_loading) return;
    setState(() => _loading = true);
    try {
      final servers = await TunnelEngine.instance.getServerConfigs();
      if (!mounted) return;
      setState(() {
        _servers = servers;
        if (_selectedId != null &&
            !servers.any((server) => server.id == _selectedId)) {
          _selectedId = null;
        }
      });
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('خواندن فهرست سرورها ناموفق بود.')),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _cancelTests() async {
    await _testSubscription?.cancel();
    if (mounted) setState(() => _testing = false);
  }

  Future<void> _testAll() async {
    if (_testing || _servers.isEmpty) return;
    await _testSubscription?.cancel();
    setState(() {
      _testing = true;
      _tests.clear();
    });
    try {
      final candidates = _servers.take(100).toList(growable: false);
      _testSubscription = TunnelEngine.instance.testServers(candidates).listen(
        (result) {
          if (!mounted) return;
          setState(() => _tests[result.serverId ?? ''] = result);
        },
        onError: (_) {
          if (!mounted) return;
          setState(() => _testing = false);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('آزمایش برخی سرورها با خطا روبه‌رو شد.')),
          );
        },
        onDone: () {
          if (mounted) setState(() => _testing = false);
        },
      );
    } catch (_) {
      if (mounted) setState(() => _testing = false);
    }
  }

  Future<void> _connectSelected(SingBoxServerConfig server) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('اتصال به سرور عمومی'),
        content: const Text(
          'این سرور از یک منبع عمومی دریافت شده و اپراتور آن ناشناس است. از آن برای بانک، ایمیل یا اطلاعات حساس استفاده نکن. آیا می‌خواهی اتصال را شروع کنی؟',
          style: TextStyle(height: 1.8),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('انصراف'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('تأیید و اتصال'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await TunnelEngine.instance.connectServer(server);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('درخواست اتصال ارسال شد؛ عبور واقعی ترافیک باید جداگانه بررسی شود.')),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('اتصال برقرار نشد؛ ممکن است سرور از دسترس خارج شده باشد.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    SingBoxServerConfig? selected;
    for (final server in _servers) {
      if (server.id == _selectedId) {
        selected = server;
        break;
      }
    }
    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        const Text('شکارچی سرور',
            style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        const Text(
          'سرورهای دریافت‌شده از منابع را اینجا می‌بینی. برای سنجش، درخواست واقعی HTTP از مسیر پروکسی آزمایش می‌شود؛ هیچ سروری خودکار انتخاب یا متصل نمی‌شود.',
          style: TextStyle(color: Colors.white70, height: 1.8),
        ),
        const SizedBox(height: 14),
        const _WarningCard(
          text: 'موفقیت آزمایش فقط نشان می‌دهد درخواست آزمایشی از مسیر پروکسی پاسخ گرفته است؛ به معنی امن یا قابل‌اعتماد بودن اپراتور نیست.',
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _loading ? null : _loadServers,
                icon: _loading
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.refresh),
                label: const Text('بارگذاری فهرست'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: FilledButton.icon(
                onPressed: _testing
                    ? _cancelTests
                    : _servers.isEmpty
                        ? null
                        : _testAll,
                icon: _testing
                    ? const Icon(Icons.stop_circle_outlined)
                    : const Icon(Icons.speed),
                label: Text(_testing ? 'توقف آزمایش' : 'آزمایش سرورها'),
              ),
            ),
          ],
        ),
        if (_servers.length > 100)
          const Padding(
            padding: EdgeInsets.only(top: 6),
            child: Text(
              'برای محدودیت مصرف اینترنت، در هر نوبت حداکثر ۱۰۰ سرور اول آزمایش می‌شوند.',
              style: TextStyle(color: Colors.white54, fontSize: 11),
            ),
          ),
        const SizedBox(height: 12),
        if (_servers.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 30),
            child: Column(
              children: [
                Icon(Icons.radar_rounded, size: 64, color: Colors.white24),
                SizedBox(height: 10),
                Text('هنوز سروری وارد نشده است',
                    style: TextStyle(color: Colors.white70)),
                SizedBox(height: 6),
                Text(
                  'ابتدا در بخش «منابع اشتراک» فهرست‌ها را دریافت کن؛ سپس اینجا «بارگذاری فهرست» را بزن.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white54, height: 1.7),
                ),
              ],
            ),
          )
        else
          for (final server in _servers)
            Card(
              color: _panel,
              child: RadioListTile<String>(
                value: server.id,
                groupValue: _selectedId,
                onChanged: (value) => setState(() => _selectedId = value),
                title: Text(server.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${server.protocol} • ${server.server}:${server.port}'),
                    Text(
                      _tests[server.id] == null
                          ? 'آزمایش نشده'
                          : _tests[server.id]!.success
                              ? 'پاسخ پروکسی: ${_tests[server.id]!.ping} میلی‌ثانیه'
                              : 'پاسخ نگرفت؛ سرور ممکن است در دسترس نباشد',
                      style: TextStyle(
                        color: _tests[server.id] == null
                            ? Colors.white54
                            : _tests[server.id]!.success
                                ? _mint
                                : Colors.orangeAccent,
                      ),
                    ),
                    Text(
                      server.subscriptionId == null
                          ? 'منبع: واردشده به‌صورت دستی'
                          : 'منبع: ${server.subscriptionId}',
                      style: const TextStyle(color: Colors.white38, fontSize: 10),
                    ),
                  ],
                ),
                activeColor: _mint,
              ),
            ),
        const SizedBox(height: 10),
        FilledButton.icon(
          onPressed: selected == null ? null : () => _connectSelected(selected!),
          icon: const Icon(Icons.link),
          label: const Text('اتصال دستی به سرور انتخاب‌شده'),
        ),
        const SizedBox(height: 8),
        const Text(
          'کشور و سرعت دانلود هنوز اندازه‌گیری نمی‌شوند؛ برای جلوگیری از نمایش اطلاعات حدسی، فعلاً فقط نتیجه و زمان پاسخ آزمون پروکسی نشان داده می‌شود.',
          style: TextStyle(color: Colors.white54, fontSize: 11, height: 1.7),
        ),
      ],
    );
  }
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
