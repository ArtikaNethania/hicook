import 'package:device_preview_plus/device_preview_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'screens/login_screen.dart';
import 'screens/main_shell.dart';
import 'screens/onboarding_screen.dart';
import 'services/stop_suara_observer.dart';
import 'services/wake_global.dart';
import 'theme/app_theme.dart';

void main() {
  runApp(DevicePreview(enabled: !kReleaseMode, builder: (context) => const HiCookApp()));
}

class HiCookApp extends StatelessWidget {
  const HiCookApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'HiCook',
      navigatorKey: WakeGlobal.nav,
      navigatorObservers: [StopSuaraSaatKembali()],
      debugShowCheckedModeBanner: false,
      locale: DevicePreview.locale(context),
      builder: (context, child) => StopSuaraSaatKetuk(child: DevicePreview.appBuilder(context, child)),
      theme: AppTheme.light,
      home: const _Awal(),
    );
  }
}

// alur awal: Onboarding -> (Login) -> MainShell
class _Awal extends StatelessWidget {
  const _Awal();

  void _keAppUtama(BuildContext context) {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const MainShell()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return OnboardingScreen(
      onMulai: () => _keAppUtama(context),
      onMasuk: () => Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => LoginScreen(onMasuk: (_) => _keAppUtama(context)),
        ),
      ),
    );
  }
}
