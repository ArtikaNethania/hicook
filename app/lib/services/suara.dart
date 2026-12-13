import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

import 'pengaturan_store.dart';

// pembaca teks pakai TTS bawaan HP/browser (offline, tanpa API luar)
// kecepatannya ikut pengaturan "kecepatan bicara" di layar Pengaturan
class Suara {
  Suara._();

  static final _tts = FlutterTts();
  static bool _siap = false;
  static double _faktor = 1.0; // bisa diubah lewat perintah "bacakan lebih cepat/pelan"

  /// nama suara Indonesia yang kepakai, null kalau perangkatnya ga punya (jadinya logat Inggris)
  static String? suaraIndo;

  static Future<void> _siapkan() async {
    if (_siap) return;
    await _tts.setLanguage('id-ID');
    await _tts.awaitSpeakCompletion(true); // speak() baru selesai setelah suaranya habis
    await _pilihSuaraIndo();
    _siap = true;
  }

  // setLanguage aja kadang ga cukup (Chrome di Mac tetap pakai suara Inggris),
  // jadi suara Indonesia-nya dipilih langsung dari daftar suara perangkat
  static Future<void> _pilihSuaraIndo() async {
    for (var coba = 0; coba < 3; coba++) {
      final daftar = (await _tts.getVoices as List?) ?? const [];
      final indo = [
        for (final v in daftar)
          if (v is Map && '${v['locale']}'.toLowerCase().replaceAll('_', '-').startsWith('id')) v
      ];
      if (indo.isNotEmpty) {
        // di Android mesin TTS Google jalan di HP. di Chrome laptop, suara "Google ..." itu online,
        // jadi di web yang diutamakan suara bawaan Mac (Damayanti) biar tetap lokal
        indo.sort((a, b) => _nilai('${b['name']}').compareTo(_nilai('${a['name']}')));
        final v = indo.first;
        await _tts.setVoice({'name': '${v['name']}', 'locale': '${v['locale']}'});
        suaraIndo = '${v['name']}';
        return;
      }
      // di browser daftar suaranya kadang belum kemuat di awal
      await Future<void>.delayed(const Duration(milliseconds: 400));
    }
  }

  static int _nilai(String nama) {
    final n = nama.toLowerCase();
    if (n.contains('damayanti')) return kIsWeb ? 3 : 2;
    if (n.contains('google')) return kIsWeb ? 2 : 3;
    return 1;
  }

  // selesai (Future-nya beres) waktu suaranya udah habis dibacakan
  static Future<void> bicara(String teks) async {
    await _siapkan();
    final kecepatan = await PengaturanStore.kecepatan(); // 1.0 = normal
    // skala rate beda: di Chrome 1.0 = normal, di Android 0.5 = normal
    final dasar = kIsWeb ? 1.0 : 0.5;
    await _tts.setSpeechRate((dasar * kecepatan * _faktor).clamp(0.2, kIsWeb ? 2.0 : 1.0));
    // jangan stop() tepat sebelum speak() di Chrome, suaranya suka ilang (bug speechSynthesis)
    if (!kIsWeb) await _tts.stop();
    // jaga-jaga kalau browser ga pernah ngabarin suaranya selesai, biar app ga nunggu selamanya
    await _tts.speak(teks).timeout(Duration(seconds: 3 + teks.length ~/ 8), onTimeout: () => null);
  }

  static void ubahKecepatan(bool naik) => _faktor = (naik ? _faktor + 0.2 : _faktor - 0.2).clamp(0.6, 1.6);

  static Future<void> stop() => _tts.stop();
}
