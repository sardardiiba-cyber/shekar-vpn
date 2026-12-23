import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:sing_box/sing_box.dart';
import 'server/subscription_source.dart';
import 'server/server_catalog.dart';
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

class _ConnectPage extends StatefulWidget {
  const _ConnectPage();

  @override
  State<_ConnectPage> createState() => _ConnectPageState();
}

class _ConnectPageState extends State<_ConnectPage> {
  List<SingBoxServerConfig> _servers = [];
  final Map<String, SingBoxPingResult> _tests = {};
  String? _selectedId;
  bool _loading = false;
  bool _testing = false;
  StreamSubscription<SingBoxPingResult>? _testSubscription;

  @override
  void initState() {
    super.initState();
    _discover();
  }

  @override
  void dispose() {
    _testSubscription?.cancel();
    super.dispose();
  }

  Future<void> _discover({bool force = false}) async {
    if (!mounted) return;
    setState(() => _loading = true);
    try {
      await ServerCatalog.refresh(force: force);
      await _loadServers();
      if (_servers.isNotEmpty) await _testAll();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('دریافت خودکار سرورها کامل نشد؛ بعداً دوباره تلاش کن.')),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loadServers() async {
    final servers = await ServerCatalog.servers();
    final active = await TunnelEngine.instance.getActiveServerConfig();
    if (!mounted) return;
    setState(() {
      _servers = [
        ...servers,
        if (active != null && !servers.any((server) => server.id == active.id))
          active,
      ];
      if (active != null) {
        _selectedId = active.id;
      } else if (_selectedId != null &&
          !_servers.any((server) => server.id == _selectedId)) {
        _selectedId = null;
      }
    });
  }

  Future<void> _selectServer(SingBoxServerConfig server) async {
    setState(() => _selectedId = server.id);
    try {
      await TunnelEngine.instance.selectServerConfig(server);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('ذخیرهٔ سرور انتخاب‌شده انجام نشد؛ دوباره تلاش کن.')),
        );
      }
    }
  }

  Future<void> _testAll() async {
    if (_testing || _servers.isEmpty) return;
    await _testSubscription?.cancel();
    setState(() {
      _testing = true;
      _tests.clear();
    });
    try {
      _testSubscription = TunnelEngine.instance.testServers(
        _servers.take(100),
      ).listen(
        (result) {
          if (mounted) setState(() => _tests[result.serverId ?? ''] = result);
        },
        onError: (_) {
          if (mounted) setState(() => _testing = false);
        },
        onDone: () {
          if (mounted) setState(() => _testing = false);
        },
      );
    } catch (_) {
      if (mounted) setState(() => _testing = false);
    }
  }

  Future<void> _addQuickTile() async {
    try {
      final result =
          await TunnelEngine.instance.requestQuickSettingsTile();
      if (!mounted) return;
      final unsupported = result.toLowerCase().contains('unsupported');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            unsupported
                ? 'در این نسخهٔ اندروید، افزودن خودکار در دسترس نیست. پنل بالای گوشی را باز کن، ویرایش را بزن و «شِکَر VPN» را به کلیدها اضافه کن.'
                : 'درخواست افزودن کلید شِکَر VPN ارسال شد. اگر نمایش داده نشد، آن را از قسمت ویرایش پنل سریع اضافه کن.',
          ),
          duration: const Duration(seconds: 6),
        ),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('افزودن کلید سریع انجام نشد. از ویرایش پنل اعلان‌ها آن را اضافه کن.'),
          ),
        );
      }
    }
  }

  Future<void> _connectSelected(SingBoxServerConfig server) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('هشدار سرور عمومی'),
        content: const Text(
          'اپراتور این سرور ناشناس است. از آن برای بانک، ایمیل یا اطلاعات حساس استفاده نکن. آیا اتصال را شروع می‌کنی؟',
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
          const SnackBar(content: Text('اتصال برقرار نشد؛ سرور ممکن است از دسترس خارج شده باشد.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    SingBoxServerConfig? selected;
    for (final server in _servers) {
      if (server.id == _selectedId) selected = server;
    }
    return StreamBuilder(
      stream: TunnelEngine.instance.isInitialized
          ? TunnelEngine.instance.watchStatus()
          : null,
      initialData: TunnelEngine.instance.isInitialized
          ? TunnelEngine.instance.status
          : null,
      builder: (context, statusSnapshot) {
        final status = statusSnapshot.data?.name;
        final connected = status == 'connected';
        final busy = status == 'connecting' || status == 'disconnecting';
        return ListView(
          padding: const EdgeInsets.all(18),
          children: [
            const Text('اتصال امن‌تر، با کنترل خودت',
                style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            const Text(
              'منابع سرور به‌صورت خودکار دریافت و سرورها آزمایش می‌شوند. انتخاب و اتصال نهایی همچنان با خودت است.',
              style: TextStyle(color: Colors.white70, height: 1.8),
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: 58,
              child: FilledButton.icon(
                onPressed: busy || !TunnelEngine.instance.isInitialized
                    ? null
                    : connected
                        ? () => TunnelEngine.instance.disconnect()
                        : selected == null
                            ? null
                            : () => _connectSelected(selected!),
                icon: Icon(connected ? Icons.stop_circle : Icons.power_settings_new),
                label: Text(busy
                    ? 'در حال تغییر وضعیت…'
                    : connected
                        ? 'قطع اتصال VPN'
                        : 'اتصال به سرور انتخاب‌شده'),
                style: FilledButton.styleFrom(
                  textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                ),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 48,
              child: OutlinedButton.icon(
                onPressed: TunnelEngine.instance.isInitialized
                    ? _addQuickTile
                    : null,
                icon: const Icon(Icons.flash_on),
                label: const Text('افزودن کلید اتصال به پنل بالای گوشی'),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _loading ? null : () => _discover(force: true),
                    icon: _loading
                        ? const SizedBox(width: 17, height: 17,
                            child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.cloud_download_outlined),
                    label: const Text('دریافت دوباره سرورها'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _testing ? null : _testAll,
                    icon: const Icon(Icons.speed),
                    label: Text(_testing ? 'در حال پینگ…' : 'آزمایش مجدد پینگ'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const _WarningCard(
              text: 'سرورهای عمومی قابل‌اعتماد فرض نمی‌شوند. پینگ موفق فقط پاسخ‌گرفتن درخواست آزمایشی را نشان می‌دهد و تضمین امنیت یا عبور کامل ترافیک نیست.',
            ),
            const SizedBox(height: 12),
            Text('سرورها: ${_servers.length}  •  آزمایش‌شده: ${_tests.length}',
                style: const TextStyle(fontWeight: FontWeight.bold)),
            if (_loading && _servers.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              ),
            if (_servers.isEmpty && !_loading)
              const Padding(
                padding: EdgeInsets.all(22),
                child: Text('هنوز سروری دریافت نشده است. دکمهٔ دریافت دوباره را بزن.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white70)),
              ),
            for (final server in _servers)
              Card(
                color: _panel,
                child: RadioListTile<String>(
                  value: server.id,
                  groupValue: _selectedId,
                  onChanged: (value) {
                    if (value == null) return;
                    final chosen = _servers.firstWhere((server) => server.id == value);
                    _selectServer(chosen);
                  },
                  title: Text(server.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${server.protocol} • ${server.server}:${server.port}'),
                      Text(
                        _tests[server.id] == null
                            ? 'در انتظار نتیجهٔ پینگ'
                            : _tests[server.id]!.success
                                ? 'پاسخ پروکسی: ${_tests[server.id]!.ping} میلی‌ثانیه'
                                : 'پاسخ نگرفت',
                        style: TextStyle(
                          color: _tests[server.id] == null
                              ? Colors.white54
                              : _tests[server.id]!.success
                                  ? _mint
                                  : Colors.orangeAccent,
                        ),
                      ),
                    ],
                  ),
                  activeColor: _mint,
                ),
              ),
          ],
        );
      },
    );
  }
}

class _SourcesPage extends StatefulWidget {
  const _SourcesPage();

  @override
  State<_SourcesPage> createState() => _SourcesPageState();
}

class _SourcesPageState extends State<_SourcesPage> {
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh({bool force = true}) async {
    if (_loading) return;
    setState(() => _loading = true);
    try {
      await ServerCatalog.refresh(force: force);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.all(18),
        children: [
          const Text('منابع اشتراک',
              style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          const Text(
            'با اجرای برنامه، دریافت منابع پشتیبانی‌شده به‌صورت خودکار آغاز می‌شود. برای به‌روزرسانی دوباره از دکمهٔ زیر استفاده کن.',
            style: TextStyle(color: Colors.white70, height: 1.8),
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 54,
            child: FilledButton.icon(
              onPressed: _loading ? null : () => _refresh(force: true),
              icon: _loading
                  ? const SizedBox(width: 18, height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.refresh),
              label: Text(_loading ? 'در حال دریافت خودکار منابع…' : 'به‌روزرسانی همهٔ منابع'),
            ),
          ),
          const SizedBox(height: 12),
          const _WarningCard(
            text: 'منابع عمومی ناشناس‌اند. دریافت کانفیگ به معنی سالم یا امن بودن سرور نیست و هیچ سروری خودکار متصل نمی‌شود.',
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
                  ServerCatalog.sourceErrors.containsKey(source.id)
                      ? ServerCatalog.sourceErrors[source.id]!
                      : ServerCatalog.sourceCounts.containsKey(source.id)
                          ? 'دریافت و افزودن: ${ServerCatalog.sourceCounts[source.id]} سرور'
                          : _loading ? 'در حال بررسی منبع…' : 'هنوز نتیجه‌ای ثبت نشده',
                  style: const TextStyle(color: Colors.white60),
                ),
                trailing: Icon(
                  ServerCatalog.sourceErrors.containsKey(source.id)
                      ? Icons.error_outline
                      : ServerCatalog.sourceCounts.containsKey(source.id)
                          ? Icons.check_circle_outline
                          : Icons.hourglass_empty,
                  color: ServerCatalog.sourceErrors.containsKey(source.id)
                      ? Colors.orangeAccent
                      : ServerCatalog.sourceCounts.containsKey(source.id)
                          ? _mint
                          : Colors.white38,
                ),
              ),
            ),
          const SizedBox(height: 8),
          const Text(
            'منابعی که قالب آن‌ها در موتور فعلی قابل‌خواندن نیست، به‌عنوان منبع موفق شمرده نمی‌شوند. تعداد نمایش‌داده‌شده، تعداد پروفایل‌های واردشده است نه تعداد سرورهای سالم.',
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
    _discover();
  }

  Future<void> _discover() async {
    try {
      await ServerCatalog.refresh();
      await _loadServers();
      if (_servers.isNotEmpty) await _testAll();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('دریافت خودکار سرورها کامل نشد.')),
        );
      }
    }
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
      final active = await TunnelEngine.instance.getActiveServerConfig();
      if (!mounted) return;
      setState(() {
        _servers = [
          ...servers,
          if (active != null && !servers.any((server) => server.id == active.id))
            active,
        ];
        if (active != null) {
          _selectedId = active.id;
        } else if (_selectedId != null &&
            !_servers.any((server) => server.id == _selectedId)) {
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

  Future<void> _selectServer(SingBoxServerConfig server) async {
    setState(() => _selectedId = server.id);
    try {
      await TunnelEngine.instance.selectServerConfig(server);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('ذخیرهٔ سرور انتخاب‌شده انجام نشد؛ دوباره تلاش کن.')),
        );
      }
    }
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
        SizedBox(
          height: 58,
          child: FilledButton.icon(
            onPressed: selected == null ? null : () => _connectSelected(selected!),
            icon: const Icon(Icons.power_settings_new),
            label: const Text('اتصال به سرور انتخاب‌شده',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
          ),
        ),
        const SizedBox(height: 12),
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
                  'دریافت منابع به‌صورت خودکار آغاز می‌شود. اگر فهرستی موجود نبود، دکمهٔ «بارگذاری فهرست» را بزن.',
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
                onChanged: (value) {
                    if (value == null) return;
                    final chosen = _servers.firstWhere((server) => server.id == value);
                    _selectServer(chosen);
                  },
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
        const SizedBox(height: 8),
        const Text(
          'کشور و سرعت دانلود هنوز اندازه‌گیری نمی‌شوند؛ برای جلوگیری از نمایش اطلاعات حدسی، فعلاً فقط نتیجه و زمان پاسخ آزمون پروکسی نشان داده می‌شود.',
          style: TextStyle(color: Colors.white54, fontSize: 11, height: 1.7),
        ),
      ],
    );
  }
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
