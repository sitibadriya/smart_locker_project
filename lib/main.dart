import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:firebase_core/firebase_core.dart';

import 'firebase_options.dart';
import 'core/theme/sl_palette.dart';
import 'core/theme/sl_theme.dart';
import 'core/theme/theme_controller.dart';
import 'services/notification_service.dart';
import 'layouts/web_auth_gate.dart';
import 'layouts/mobile_auth_gate.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    // 1. Inisialisasi Firebase
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );

    // 2. Inisialisasi Notification Service
    await NotificationService.initialize();

    // 3. Muat pilihan tema (terang / gelap / ikuti perangkat), disimpan lokal.
    await ThemeController.instance.load();

    // 4. Jalankan aplikasi. Token FCM Web didaftarkan setelah login,
    // melalui tombol notifikasi di WebLayout.
    runApp(const MyApp());
  } catch (e, stackTrace) {
    debugPrint('INISIALISASI APLIKASI GAGAL: $e');
    debugPrintStack(stackTrace: stackTrace);

    runApp(const StartupErrorApp());
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: ThemeController.instance,
      builder: (context, _) => MaterialApp(
        title: 'Smart Locker IoT',
        debugShowCheckedModeBanner: false,
        theme: SLTheme.light,
        darkTheme: SLTheme.dark,
        themeMode: ThemeController.instance.mode,

        // Web dan Mobile menggunakan layout berbeda.
        home: kIsWeb ? const WebAuthGate() : const MobileAuthGate(),
      ),
    );
  }
}

class StartupErrorApp extends StatelessWidget {
  const StartupErrorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: SLTheme.light,
      darkTheme: SLTheme.dark,
      home: Scaffold(
        backgroundColor: SLPalette.light.bgBottom,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.cloud_off_rounded,
                  size: 56,
                  color: Colors.red,
                ),
                const SizedBox(height: 16),
                const Text(
                  'Aplikasi belum siap',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Periksa konfigurasi Firebase, '
                  'kemudian coba buka aplikasi kembali.',
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
