import 'package:flutter_tts/flutter_tts.dart';

import 'pengaturan_store.dart';

// pembaca teks pakai TTS bawaan HP/browser (offline, tanpa API luar)
// kecepatannya ikut pengaturan "kecepatan bicara" di layar Pengaturan
class Suara {
  Suara._();

  static final _tts = FlutterTts();
  static bool _siap = false;

  static Future<void> _siapkan() async {
    if (_siap) return;
    await _tts.setLanguage('id-ID');
    _siap = true;
  }

  static Future<void> bicara(String teks) async {
    await _siapkan();
    final kecepatan = await PengaturanStore.kecepatan(); // 1.0 = normal
    await _tts.setSpeechRate(0.5 * kecepatan);
    await _tts.stop();
    await _tts.speak(teks);
  }

  static Future<void> stop() => _tts.stop();
}
