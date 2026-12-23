import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

void main() => runApp(const ShekarVpnApp());

class ShekarVpnApp extends StatelessWidget {
  const ShekarVpnApp({super.key});

  @override
  Widget build(BuildContext context) {
    const seed = Color(0xFF18B99A);
    return MaterialApp(
      title: 'شِکَر VPN',
      debugShowCheckedModeBanner: false,
      locale: const Locale('fa'),
      supportedLocales: const [Locale('fa'), Locale('en')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: seed, brightness: Brightness.dark),
        scaffoldBackgroundColor: const Color(0xFF0B1220),
        fontFamily: 'Roboto',
      ),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('شِکَر VPN', style: TextStyle(fontWeight: FontWeight.w800)),
          centerTitle: true,
          backgroundColor: Colors.transparent,
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 116,
                      height: 116,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0xFF18B99A).withValues(alpha: 0.12),
                        border: Border.all(color: const Color(0xFF18B99A), width: 2),
                      ),
                      child: const Icon(Icons.shield_rounded, size: 62, color: Color(0xFF18B99A)),
                    ),
                    const SizedBox(height: 28),
                    const Text('اینترنت امن‌تر، با کنترل خودت',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),
                    const Text(
                      'پایهٔ برنامه آماده شده است. موتور تونل و سرورهای قابل اعتماد هنوز راه‌اندازی نشده‌اند.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white70, height: 1.8),
                    ),
                    const SizedBox(height: 28),
                    const _StatusCard(),
                    const SizedBox(height: 18),
                    FilledButton.icon(
                      onPressed: null,
                      icon: const Icon(Icons.lock_outline),
                      label: const Text('اتصال هنوز فعال نشده'),
                      style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(54)),
                    ),
                    const SizedBox(height: 12),
                    const Text('تا پیش از اتصال واقعی، هیچ ترافیکی از تونل عبور نمی‌کند.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 12, color: Colors.white54)),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StatusCard extends StatelessWidget {
  const _StatusCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF151F30),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white12),
      ),
      child: const Row(
        children: [
          Icon(Icons.info_outline, color: Color(0xFF18B99A)),
          SizedBox(width: 12),
          Expanded(child: Text('وضعیت: در حال توسعه', style: TextStyle(fontWeight: FontWeight.w600))),
          Text('نسخه ۰٫۱', style: TextStyle(color: Colors.white54, fontSize: 12)),
        ],
      ),
    );
  }
}
