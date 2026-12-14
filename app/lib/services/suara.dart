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
  static int _nomor = 0; // nambah tiap ada kalimat baru yang dibacain
  static int _dihentikan = 0; // nomor kalimat terakhir yang di-stop
  static DateTime _terakhirStop = DateTime.fromMillisecondsSinceEpoch(0);
  static int _aktif = 0; // berapa bicara() yang masih jalan
  static DateTime _terakhirMulai = DateTime.fromMillisecondsSinceEpoch(0); // kapan kalimat terakhir mulai dibacain

  /// nomor kalimat terakhir. layar nyimpen ini abis mulai ngomong,
  /// biar pas ditutup cuma matiin suaranya sendiri (bukan suara layar berikutnya)
  static int get nomor => _nomor;

  /// nama suara Indonesia yang kepakai, null kalau perangkatnya ga punya (jadinya logat Inggris)
  static String? suaraIndo;
  static Map<String, String>? _suaraPilihan; // dipasang ulang tiap mau ngomong, soalnya browser/HP suka balik ke suara bawaan (Inggris)

  static Future<void> _siapkan() async {
    if (_siap) return;
    await _tts.setLanguage('id-ID');
    await _tts.awaitSpeakCompletion(true); // speak() baru selesai setelah suaranya habis
    await _pilihSuaraIndo();
    // kalau daftar suara browser belum kemuat, jangan dianggap siap biar dicoba lagi pas ngomong berikutnya
    // (sebelumnya sekali gagal, sepanjang sesi kepakai suara Inggris)
    _siap = suaraIndo != null;
  }

  // setLanguage aja kadang ga cukup (Chrome di Mac tetap pakai suara Inggris),
  // jadi suara Indonesia-nya dipilih langsung dari daftar suara perangkat
  static Future<void> _pilihSuaraIndo() async {
    for (var coba = 0; coba < 5; coba++) {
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
        _suaraPilihan = {'name': '${v['name']}', 'locale': '${v['locale']}'};
        debugPrint('HiCook suara: $suaraIndo (pilihan: ${indo.map((x) => x['name']).join(', ')})');
        return;
      }
      // di browser daftar suaranya kadang belum kemuat di awal
      await Future<void>.delayed(const Duration(milliseconds: 400));
    }
  }

  // suara "Google Bahasa Indonesia" lebih natural. di HP Android jalan offline di mesin TTS HP.
  // di Chrome laptop suara Google itu online (teksnya dikirim ke Google), jadi kalau mau
  // full lokal waktu demo di laptop, ganti jadi false biar pakai Damayanti (suara bawaan Mac)
  static const googleDiWeb = false;

  static int _nilai(String nama) {
    final n = nama.toLowerCase();
    if (n.contains('google')) return (!kIsWeb || googleDiWeb) ? 3 : 2;
    if (n.contains('andika') || n.contains('damayanti')) return (!kIsWeb || googleDiWeb) ? 2 : 3;
    return 1;
  }

  // selesai (Future-nya beres) waktu suaranya udah habis dibacakan
  static Future<void> bicara(String teks) async {
    final nomorIni = ++_nomor; // harus sebelum await pertama, biar layar langsung dapet nomornya
    _terakhirMulai = DateTime.now();
    await _siapkan();
    await _pasangSuara();
    final kecepatan = await PengaturanStore.kecepatan(); // 1.0 = normal
    // skala rate beda: di Chrome 1.0 = normal, di Android 0.5 = normal
    final dasar = kIsWeb ? 1.0 : 0.5;
    await _tts.setSpeechRate((dasar * kecepatan * _faktor).clamp(0.2, kIsWeb ? 2.0 : 1.0));
    if (nomorIni != _nomor) return; // keburu ada kalimat baru

    // di HP kalimat sebelumnya dihentiin dulu. di Chrome jangan: speak() abis stop() jadi diem
    // (Chrome nyelesaiin kalimat lama yang di-stop belakangan, kalimat barunya ikut ketimpa)
    if (!kIsWeb) {
      await _tts.stop();
    } else if (_aktif > 0) {
      // Chrome nge-antri kalimat baru di belakang yang lagi dibacain (klik "selanjutnya" 3x -> langkah 1 tetap
      // dibaca sampai habis). jadi yang lama dihentiin dulu, terus jeda sebentar karena speak() yang
      // langsung ngikutin cancel() sering ditelan Chrome
      await _tts.stop();
      await Future<void>.delayed(const Duration(milliseconds: 250));
      if (nomorIni != _nomor) return;
    }

    // Chrome suka nelan speak() yang datang < 0,3 detik setelah cancel (misal abis ketuk tombol, atau layar baru
    // langsung ngomong setelah layar lama di-stop) -> kalimat pertamanya hilang. jadi ditunggu dulu
    if (kIsWeb) {
      final sejak = DateTime.now().difference(_terakhirStop);
      if (sejak < const Duration(milliseconds: 300)) {
        await Future<void>.delayed(const Duration(milliseconds: 300) - sejak);
        if (nomorIni != _nomor) return;
      }
    }

    // dibacain per kalimat: suara Google di Chrome suka berhenti sendiri kalau teksnya kepanjangan
    _aktif++;
    try {
      for (final bagian in _potong(teks)) {
        if (nomorIni != _nomor || _dihentikan >= nomorIni) return;
        // jaga-jaga kalau browser ga pernah ngabarin suaranya selesai, biar app ga nunggu selamanya
        await _tts.speak(bagian).timeout(Duration(seconds: 3 + bagian.length ~/ 8), onTimeout: () => null);
      }
    } finally {
      _aktif--;
    }
  }

  static Future<void> _pasangSuara() async {
    await _tts.setLanguage('id-ID');
    final v = _suaraPilihan;
    if (v != null) await _tts.setVoice(v);
  }

  // pecah per kalimat (. ? ! ;), terus digabung lagi jadi potongan maksimal ~160 huruf
  static List<String> _potong(String teks) {
    final kalimat = teks
        .split(RegExp(r'(?<=[.?!;])\s+'))
        // kalimat yang kepanjangan (misal daftar bahan) dipecah lagi per koma
        .expand((k) => k.length > 160 ? k.split(RegExp(r'(?<=,)\s+')) : [k])
        .map((k) => k.trim())
        .where((k) => k.isNotEmpty);
    final hasil = <String>[];
    var isi = '';
    for (final k in kalimat) {
      if (isi.isNotEmpty && isi.length + k.length > 160) {
        hasil.add(isi);
        isi = k;
      } else {
        isi = isi.isEmpty ? k : '$isi $k';
      }
    }
    if (isi.isNotEmpty) hasil.add(isi);
    return hasil;
  }

  static void ubahKecepatan(bool naik) => _faktor = (naik ? _faktor + 0.2 : _faktor - 0.2).clamp(0.6, 1.6);

  static Future<void> stop() {
    _dihentikan = _nomor; // potongan kalimat berikutnya ga usah dibacain
    _terakhirStop = DateTime.now();
    return _tts.stop();
  }

  /// dipanggil tiap ada layar yang ditutup (tombol back / X). suara berhenti, kecuali kalimatnya baru banget mulai
  /// (< 0,8 detik): itu berarti layar sengaja ditutup sambil ngomong, misal "resep disimpan" lalu balik ke Beranda
  static void stopKarenaKembali() {
    if (DateTime.now().difference(_terakhirMulai) < const Duration(milliseconds: 800)) return;
    stop();
  }

  /// dipanggil waktu layar ditutup: stop cuma kalau yang lagi dibacain masih kalimat dari layar itu.
  /// (pas pindah layar, layar baru udah mulai ngomong duluan sebelum layar lama ditutup)
  static Future<void> stopKalauTerakhir(int nomorku) async {
    if (nomorku == _nomor) await stop();
  }
}
