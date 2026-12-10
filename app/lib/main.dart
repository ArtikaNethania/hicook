import 'package:device_preview_plus/device_preview_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'screens/komponen_preview.dart';
import 'theme/app_theme.dart';

void main() {
  runApp(
    DevicePreview(
      enabled: !kReleaseMode, // bingkai HP cuma muncul pas development
      builder: (context) => const HiCookApp(),
    ),
  );
}

class HiCookApp extends StatelessWidget {
  const HiCookApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'HiCook',
      debugShowCheckedModeBanner: false,
      locale: DevicePreview.locale(context),
      builder: DevicePreview.appBuilder,
      theme: AppTheme.light,
      // sementara pakai halaman preview komponen, nanti diganti layar beneran
      home: const KomponenPreview(),
    );
  }
}