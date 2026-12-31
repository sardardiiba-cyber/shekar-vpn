import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:sing_box/sing_box.dart';
import 'server/server_catalog.dart';
import 'server/fortiva_official_catalog.dart';
import 'tunnel/tunnel_engine.dart';

const mint = Color(0xFF21C7A5);
const panel = Color(0xFF151F30);
const dedicatedSource = 'shekar-dedicated';
const fortivaOfficialSource = FortivaOfficialCatalog.sourceId;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await TunnelEngine.instance.initialize();
  runApp(const ShekarVpnApp());
}

class ShekarVpnApp extends StatelessWidget {
  const ShekarVpnApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'شِکَر VPN', debugShowCheckedModeBanner: false,
    locale: const Locale('fa'), supportedLocales: const [Locale('fa'), Locale('en')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    theme: ThemeData(useMaterial3: true, brightness: Brightness.dark,
      colorScheme: ColorScheme.fromSeed(seedColor: mint, brightness: Brightness.dark),
      scaffoldBackgroundColor: const Color(0xFF0B1220),
      appBarTheme: const AppBarTheme(backgroundColor: Color(0xFF0B1220))),
    home: const HomePage(),
  );
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  List<SingBoxServerConfig> dedicated = [], fortivaServers = [], publicServers = [];
  List<SingBoxServerConfig> _publicCandidates = [];
  final Map<String, SingBoxPingResult> tests = {};
  SingBoxServerConfig? selected;
  StreamSubscription<SingBoxPingResult>? testSubscription;
  StateSetter? _serverSheetSetState;
  bool loading = false, testing = false, busy = false;

  @override
  void initState() { super.initState(); _restore(); }
  @override
  void dispose() { testSubscription?.cancel(); super.dispose(); }

  void _split(List<SingBoxServerConfig> all) {
    final unique = <String, SingBoxServerConfig>{};
    for (final p in all) { unique[p.id] = p; }
    dedicated = unique.values.where((p) => p.subscriptionId == dedicatedSource).toList();
    fortivaServers = unique.values.where((p) => p.subscriptionId == fortivaOfficialSource).toList();
    _publicCandidates = unique.values.where((p) =>
      p.subscriptionId != dedicatedSource && p.subscriptionId != fortivaOfficialSource
    ).toList();
    publicServers = [];
  }

  Future<void> _restore() async {
    await _load();
    // Widget tests and unsupported platforms must not trigger network feed
    // refreshes before the native Android tunnel engine is initialized.
    if (!TunnelEngine.instance.isInitialized) return;
    final active = await TunnelEngine.instance.getActiveServerConfig();
    if (mounted && active != null) setState(() { _split([...dedicated, ...fortivaServers, ..._publicCandidates, active]); selected = active.subscriptionId == dedicatedSource ? null : active; });
    // Fortiva's provider-operated free servers are the first source checked.
    // Saved profiles stay visible while the refresh runs.
    await _refreshFortivaOfficial(showMessage: false, force: false);
    await _load();
    await _testPublic();
    if (fortivaServers.isEmpty && publicServers.isEmpty && mounted) {
      await _refresh(showMessage: false);
    }
  }

  Future<void> _load() async {
    if (!TunnelEngine.instance.isInitialized) return;
    try {
      final all = await TunnelEngine.instance.getServerConfigs();
      if (mounted) setState(() => _split(all));
    } catch (_) { _toast('خواندن فهرست سرورها انجام نشد.'); }
  }

  Future<void> _refreshFortivaOfficial({
    bool showMessage = false,
    bool force = true,
  }) async {
    if (!FortivaOfficialCatalog.enabled) {
      if (showMessage && mounted) {
        _toast('منبع Fortiva تا دریافت مجوز استفاده مستقل غیرفعال است.');
      }
      return;
    }
    final ownsLoading = !loading;
    if (ownsLoading && mounted) setState(() => loading = true);
    try {
      final count = await FortivaOfficialCatalog.refresh(force: force);
      await _load();
      if (showMessage && mounted) {
        _toast(count == 0
            ? 'فعلاً سرور رسمی رایگان Fortiva دریافت نشد.'
            : '$count سرور رسمی رایگان Fortiva دریافت شد.');
      }
    } catch (_) {
      if (showMessage && mounted) {
        _toast('دریافت سرورهای رسمی Fortiva ناموفق بود؛ فهرست ذخیره‌شده حفظ شد.');
      }
    } finally {
      if (ownsLoading && mounted) setState(() => loading = false);
    }
  }

  Future<void> _refresh({bool showMessage = true}) async {
    if (!mounted) return;
    setState(() => loading = true);
    try {
      // Priority 1: Fortiva's official free pool.
      await _refreshFortivaOfficial();
      // Priority 2: independent public feeds, fetched concurrently.
      await ServerCatalog.refresh(force: true);
      await _load();
      if (fortivaServers.isNotEmpty || _publicCandidates.isNotEmpty) {
        await _testPublic();
        if (showMessage && mounted) {
          _toast('${fortivaServers.length} سرور رسمی Fortiva و ${publicServers.length} سرور عمومی آماده بررسی است.');
        }
      } else if (showMessage && mounted) {
        final failed = ServerCatalog.sourceErrors.length;
        _toast(failed == 0
            ? 'هیچ سرور قابل‌استفاده‌ای از منابع دریافت نشد.'
            : 'دریافت ناموفق از $failed منبع؛ جزئیات را در فهرست سرورها ببین.');
      }
    } catch (_) {
      if (showMessage) {
        _toast('به‌روزرسانی فهرست سرورها ناموفق بود.');
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _testPublic() async {
    if (testing ||
        (fortivaServers.isEmpty && _publicCandidates.isEmpty) ||
        !TunnelEngine.instance.isInitialized) {
      return;
    }
    await testSubscription?.cancel();
    final candidates = [...fortivaServers, ..._publicCandidates];
    final completed = Completer<void>();
    setState(() {
      testing = true;
      tests.clear();
      fortivaServers = List.of(fortivaServers);
      publicServers = List.of(_publicCandidates);
    });
    _notifyServerSheet();
    try {
      testSubscription = TunnelEngine.instance.testServers(
        candidates,
        concurrency: 8,
        timeout: const Duration(seconds: 4),
      ).listen(
        (r) {
          if (!mounted) return;
          setState(() {
            tests[r.serverId ?? ''] = r;
            fortivaServers = _visibleFortivaServers();
            publicServers = _visiblePublicServers();
          });
          _notifyServerSheet();
        },
        onError: (_) {
          if (mounted) {
            setState(() {
              testing = false;
              fortivaServers = _visibleFortivaServers();
              publicServers = _visiblePublicServers();
            });
            _notifyServerSheet();
          }
          if (!completed.isCompleted) completed.complete();
        },
        onDone: () {
          if (mounted) {
            setState(() {
              testing = false;
              fortivaServers = _visibleFortivaServers();
              publicServers = _visiblePublicServers();
            });
            _notifyServerSheet();
          }
          if (!completed.isCompleted) completed.complete();
        },
      );
    } catch (_) {
      if (mounted) {
        setState(() {
          testing = false;
          fortivaServers = _visibleFortivaServers();
          publicServers = _visiblePublicServers();
        });
        _notifyServerSheet();
      }
      if (!completed.isCompleted) completed.complete();
    }
    await completed.future;
  }

  void _notifyServerSheet() {
    _serverSheetSetState?.call(() {});
  }

  List<SingBoxServerConfig> _visibleFortivaServers() {
    final visible = fortivaServers.where((server) {
      final result = tests[server.id];
      return result == null || result.success;
    }).toList();
    visible.sort((a, b) {
      final aTest = tests[a.id];
      final bTest = tests[b.id];
      if (aTest == null) return bTest == null ? 0 : 1;
      if (bTest == null) return -1;
      return aTest.ping.compareTo(bTest.ping);
    });
    return visible;
  }

  List<SingBoxServerConfig> _visiblePublicServers() {
    // Keep every untested server visible. Remove a server only after its
    // individual ping result confirms that it did not respond.
    final visible = _publicCandidates.where((server) {
      final result = tests[server.id];
      return result == null || result.success;
    }).toList();
    visible.sort((a, b) {
      final aTest = tests[a.id];
      final bTest = tests[b.id];
      if (aTest == null) return bTest == null ? 0 : 1;
      if (bTest == null) return -1;
      return aTest.ping.compareTo(bTest.ping);
    });
    return visible;
  }

  Future<void> _choose(SingBoxServerConfig p) async {
    try {
      await TunnelEngine.instance.selectServerConfig(p);
      if (!mounted) return;
      setState(() => selected = p);
      Navigator.of(context).maybePop();
    } catch (_) { _toast('ذخیره سرور انتخاب‌شده ناموفق بود.'); }
  }

  Future<void> _addDedicated() async {
    final c = TextEditingController();
    final raw = await showDialog<String>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('افزودن سرور اختصاصی'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        const Text('لینک اتصال یا کانفیگ سرور اختصاصی خودت را وارد کن. اطلاعات ورود را در مخزن عمومی GitHub قرار نده.', style: TextStyle(height: 1.7)),
        const SizedBox(height: 12),
        TextField(controller: c, minLines: 2, maxLines: 5, decoration: const InputDecoration(hintText: 'vless://… یا vmess://… یا کانفیگ پشتیبانی‌شده', border: OutlineInputBorder())),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('انصراف')),
        FilledButton(onPressed: () => Navigator.pop(ctx, c.text.trim()), child: const Text('افزودن')),
      ],
    ));
    if (raw == null || raw.isEmpty) { c.dispose(); return; }
    try {
      final added = await TunnelEngine.instance.importSubscriptionContent(raw, subscriptionId: dedicatedSource);
      if (added.isEmpty) { _toast('این لینک یا کانفیگ پشتیبانی نمی‌شود.'); return; }
      await _load();
      await _choose(added.first);
      _toast('سرور اختصاصی اضافه و انتخاب شد.');
    } catch (_) { _toast('افزودن سرور انجام نشد؛ قالب کانفیگ را بررسی کن.'); }
    finally { c.dispose(); }
  }

  Future<void> _connect(bool connected) async {
    if (busy) return;
    if (connected) {
      setState(() => busy = true);
      try { await TunnelEngine.instance.disconnect(); }
      catch (_) { _toast('قطع اتصال ناموفق بود.'); }
      finally { if (mounted) setState(() => busy = false); }
      return;
    }
    final p = selected;
    if (p == null) { _toast('ابتدا یک سرور انتخاب کن.'); return; }
    if (p.subscriptionId != dedicatedSource &&
        p.subscriptionId != fortivaOfficialSource) {
      final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
        title: const Text('هشدار سرور عمومی'),
        content: const Text('اپراتور این سرور عمومی ممکن است ناشناس باشد. برای بانک، ایمیل و اطلاعات حساس از آن استفاده نکن. ادامه می‌دهی؟', style: TextStyle(height: 1.8)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('بازگشت')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('ادامه و اتصال')),
        ],
      ));
      if (ok != true) return;
    }
    setState(() => busy = true);
    try {
      await TunnelEngine.instance.connectServer(p);
      if (mounted) _toast('درخواست اتصال ارسال شد؛ عبور واقعی ترافیک باید بررسی شود.');
    } catch (_) { if (mounted) _toast('اتصال برقرار نشد؛ سرور یا مجوز VPN را بررسی کن.'); }
    finally { if (mounted) setState(() => busy = false); }
  }

  Future<void> _addQuickTile() async {
    try {
      final result = await TunnelEngine.instance.requestQuickSettingsTile();
      if (!mounted) return;
      final value = result.toLowerCase();
      if (value.contains('unsupported')) {
        _toast('در اندروید ۱۲، پنل بالای گوشی را دو بار پایین بکش، ویرایش یا علامت مداد را بزن و کاشی «شِکَر VPN» را از بخش کاشی‌های موجود به بالا اضافه کن.');
      } else {
        _toast('پاسخ سیستم برای افزودن کلید سریع: $result. اگر پنجره تأیید نمایش داده شد، افزودن را تأیید کن.');
      }
    } catch (e) {
      if (mounted) _toast('درخواست افزودن کلید سریع ناموفق بود: $e');
    }
  }

  void _toast(String s) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s)));
  }

  Widget _emptyServersMessage(bool isDedicated, {bool isFortiva = false}) {
    if (isDedicated) {
      return const Text('هنوز سرور اختصاصی اضافه نکرده‌ای.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.white60));
    }
    if (isFortiva && (loading || testing)) {
      return const Text('در حال دریافت و بررسی سرورهای رسمی Fortiva…',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.white60));
    }
    if (isFortiva && !FortivaOfficialCatalog.enabled) {
      return const Text('مسیر فنی شناسایی شده است؛ این منبع تا دریافت مجوز استفاده مستقل از Fortiva غیرفعال می‌ماند.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.white60, height: 1.7));
    }
    if (isFortiva) {
      return const Text('فهرست سرورهای رسمی Fortiva هنوز دریافت نشده است. اتصال اینترنت را بررسی و دوباره به‌روزرسانی کن.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.white60, height: 1.7));
    }
    if (loading || testing) {
      return const Text('در حال آزمایش سرورهای ذخیره‌شده…',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.white60));
    }
    if (ServerCatalog.sourceErrors.isEmpty) {
      return const Text('هنوز سروری از منابع دریافت نشده است. برای تلاش دوباره، دکمهٔ بروزرسانی را بزن.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.white60, height: 1.7));
    }
    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('دریافت بعضی منابع ناموفق بود:',
              textAlign: TextAlign.right,
              style: TextStyle(color: Colors.orangeAccent, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          for (final entry in ServerCatalog.sourceErrors.entries)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Text('${entry.key}: ${entry.value}',
                  textAlign: TextAlign.right,
                  style: const TextStyle(color: Colors.white60, fontSize: 12, height: 1.6)),
            ),
        ],
      ),
    );
  }

  void _showServers(bool isDedicated, {bool isFortiva = false}) {
    showModalBottomSheet<void>(context: context, isScrollControlled: true, backgroundColor: panel,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(builder: (ctx, setSheetState) {
        _serverSheetSetState = setSheetState;
        final list = isDedicated ? dedicated : (isFortiva ? fortivaServers : publicServers);
        return SafeArea(child: SizedBox(height: MediaQuery.of(ctx).size.height * .72,
        child: Padding(padding: const EdgeInsets.all(16), child: Column(children: [
          Container(width: 42, height: 4, decoration: BoxDecoration(color: Colors.white30, borderRadius: BorderRadius.circular(4))),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(child: Text(
              isDedicated ? 'سرورهای اختصاصی من' : (isFortiva ? 'سرورهای رسمی Fortiva' : 'سرورهای عمومی'),
              style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold))),
            IconButton(onPressed: isDedicated ? _addDedicated : (loading ? null : () async {
              if (isFortiva) {
                await _refreshFortivaOfficial(showMessage: true);
                await _testPublic();
              } else {
                await _refresh();
              }
              if (ctx.mounted) setSheetState(() {});
            }), icon: Icon(isDedicated ? Icons.add_circle_outline : Icons.refresh)),
          ]),
          if (isFortiva) const Align(alignment: Alignment.centerRight, child: Text('این فهرست از API رسمی Fortiva دریافت می‌شود؛ اتصال همچنان تابع محدودیت‌ها و سیاست‌های همان سرویس است.', style: TextStyle(color: Colors.white60, fontSize: 12))),
          if (!isDedicated && !isFortiva) const Align(alignment: Alignment.centerRight, child: Text('سرورهای عمومی ناشناس‌اند؛ قبل از اتصال بررسی‌شان کن.', style: TextStyle(color: Colors.white60, fontSize: 12))),
          const SizedBox(height: 8),
          Expanded(child: list.isEmpty
            ? Center(child: _emptyServersMessage(isDedicated, isFortiva: isFortiva))
            : ListView.separated(itemCount: list.length, separatorBuilder: (_, __) => const Divider(height: 1, color: Colors.white10),
              itemBuilder: (context, i) {
                final p = list[i];
                final t = tests[p.id];
                return ListTile(
                  leading: Icon(selected?.id == p.id ? Icons.radio_button_checked : Icons.radio_button_off, color: selected?.id == p.id ? mint : Colors.white54),
                  title: Text(p.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                  subtitle: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(text: '${p.protocol} • ${p.server}:${p.port}\n'),
                        if (t == null)
                          const TextSpan(text: 'آزمایش نشده', style: TextStyle(color: Colors.white54))
                        else if (t.success)
                          TextSpan(
                            text: 'پینگ: ${t.ping} ms  ✓',
                            style: const TextStyle(color: Color(0xFF35D07F), fontWeight: FontWeight.w700),
                          )
                        else
                          const TextSpan(
                            text: 'بدون پاسخ',
                            style: TextStyle(color: Colors.orangeAccent, fontWeight: FontWeight.w600),
                          ),
                      ],
                    ),
                    style: const TextStyle(height: 1.6),
                  ),
                  isThreeLine: true, onTap: () => _choose(p),
                );
              })),
          if (!isDedicated && testing) const LinearProgressIndicator(minHeight: 2),
        ]))),
      );
      }),
    ).whenComplete(() {
      _serverSheetSetState = null;
    });
  }

  @override
  Widget build(BuildContext context) => Directionality(textDirection: TextDirection.rtl,
    child: StreamBuilder<SingBoxConnectionStatus>(
      stream: TunnelEngine.instance.isInitialized ? TunnelEngine.instance.watchStatus() : null,
      initialData: TunnelEngine.instance.isInitialized ? TunnelEngine.instance.status : null,
      builder: (context, snap) {
        final status = snap.data?.name ?? 'disconnected';
        final connected = status == 'connected';
        final transition = status == 'connecting' || status == 'disconnecting';
        final waiting = busy || transition;
        return Scaffold(
          appBar: AppBar(centerTitle: true,
            title: const Row(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.shield_rounded, color: mint), SizedBox(width: 8), Text('شِکَر VPN', style: TextStyle(fontWeight: FontWeight.w800))]),
            actions: [PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert),
              onSelected: (v) {
                if (v == 'refresh') _refresh();
                if (v == 'test') _testPublic();
                if (v == 'tile') _addQuickTile();
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'refresh', child: Text('به‌روزرسانی سرورهای عمومی')),
                PopupMenuItem(value: 'test', child: Text('آزمایش دوباره سرورها')),
                PopupMenuItem(value: 'tile', child: Text('افزودن کلید به پنل سریع')),
              ],
            )],
          ),
          body: SafeArea(child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(padding: const EdgeInsets.fromLTRB(20, 12, 20, 28), children: [
              const SizedBox(height: 8),
              const Text('اتصال امن، ساده و سریع', textAlign: TextAlign.center, style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Text(connected ? 'اتصال برقرار است' : waiting ? 'در حال تغییر وضعیت اتصال…' : 'برای شروع، سرور موردنظرت را انتخاب کن', textAlign: TextAlign.center, style: TextStyle(color: connected ? mint : Colors.white60, fontSize: 13)),
              const SizedBox(height: 28),
              Center(child: InkWell(onTap: waiting || !TunnelEngine.instance.isInitialized ? null : () => _connect(connected), customBorder: const CircleBorder(),
                child: AnimatedContainer(duration: const Duration(milliseconds: 220), width: 174, height: 174,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: connected ? const Color(0xFF173E39) : const Color(0xFF142B35),
                    border: Border.all(color: connected ? mint : mint.withValues(alpha: .65), width: 3),
                    boxShadow: [BoxShadow(color: mint.withValues(alpha: .12), blurRadius: 28, spreadRadius: 4)]),
                  child: Center(child: waiting ? const CircularProgressIndicator(color: mint) : Column(mainAxisSize: MainAxisSize.min, children: [
                    Icon(connected ? Icons.power_settings_new : Icons.shield_outlined, color: mint, size: 54),
                    const SizedBox(height: 8), Text(connected ? 'قطع اتصال' : 'اتصال', style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
                  ])),
                ))),
              const SizedBox(height: 28),
              Card(color: panel, child: ListTile(
                leading: const CircleAvatar(backgroundColor: Color(0x2221C7A5), child: Icon(Icons.verified_user_outlined, color: mint)),
                title: const Text('سرورهای رسمی Fortiva'),
                subtitle: Text(FortivaOfficialCatalog.enabled
                    ? '${fortivaServers.length} سرور • ${testing ? 'در حال بررسی' : 'منبع اولویت‌دار'}'
                    : 'مسیر شناسایی شده • در انتظار مجوز استفاده'),
                trailing: const Icon(Icons.chevron_left), onTap: () => _showServers(false, isFortiva: true))),
              const SizedBox(height: 10),
              Card(color: panel.withValues(alpha: .55), child: ListTile(
                leading: const CircleAvatar(backgroundColor: Color(0x2221C7A5), child: Icon(Icons.lock_outline, color: mint)),
                title: const Text('سرور اختصاصی من'),
                subtitle: Text('${dedicated.length} سرور • افزودن لینک اختصاصی خودت'),
                trailing: const Icon(Icons.chevron_left), onTap: () => _showServers(true))),
              const SizedBox(height: 10),
              Card(color: panel, child: ListTile(
                leading: const CircleAvatar(backgroundColor: Color(0x2221C7A5), child: Icon(Icons.public_rounded, color: mint)),
                title: const Text('سرورهای عمومی کاربران'),
                subtitle: Text('${publicServers.length} سرور • ${testing ? 'در حال آزمایش' : 'آماده انتخاب'}'),
                trailing: const Icon(Icons.chevron_left), onTap: () => _showServers(false))),
              const SizedBox(height: 14),
              Container(padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(16)),
                child: Row(children: [
                  Icon(connected ? Icons.verified_user : Icons.info_outline, color: connected ? mint : Colors.white54),
                  const SizedBox(width: 10),
                  Expanded(child: Text(selected == null ? 'آخرین سرور: هنوز انتخاب نشده' : 'آخرین سرور انتخاب‌شده: ${selected!.name}', maxLines: 2, style: const TextStyle(color: Colors.white70, height: 1.6, fontSize: 12))),
                ])),
              const SizedBox(height: 10),
              Card(color: panel, child: ListTile(
                leading: const CircleAvatar(backgroundColor: Color(0x2221C7A5), child: Icon(Icons.grid_view_rounded, color: mint)),
                title: const Text('کلید اتصال در پنل بالای گوشی'),
                subtitle: const Text('افزودن دکمه اتصال و قطع به تنظیمات سریع اندروید'),
                trailing: const Icon(Icons.add, color: mint),
                onTap: _addQuickTile)),
              if (!TunnelEngine.instance.isInitialized) ...[
                const SizedBox(height: 12),
                Text(TunnelEngine.instance.initializationError ?? 'موتور VPN آماده نیست.', textAlign: TextAlign.center, style: const TextStyle(color: Colors.orangeAccent)),
              ],
              const SizedBox(height: 16),
              const Text('سرورهای عمومی توسط اپراتورهای ناشناس اداره می‌شوند. پینگ مناسب به‌تنهایی تضمین امنیت یا حفظ حریم خصوصی نیست.', textAlign: TextAlign.center, style: TextStyle(color: Colors.white38, fontSize: 11, height: 1.7)),
            ]),
          ))),
        );
      },
    ),
  );
}
