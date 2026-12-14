import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../screens/cooking_mode_screen.dart';
import '../screens/recipe_detail_screen.dart';
import '../screens/voice_response_screen.dart';
import 'hicook_service.dart';
import 'video_resep.dart';

// "Hi Cook" bisa dipanggil dari layar mana aja (Beranda, Jelajah, Detail, layar jawaban, ...).
// mic dinyalain mode wake word, jawaban dari server dibuka di layar yang cocok.
// layar yang ngurus mic sendiri (Mendengarkan, Mode masak) manggil kunci()/lepas()
// biar pesan server ga ditangani dua kali.
class WakeGlobal {
  WakeGlobal._();
  static final WakeGlobal i = WakeGlobal._();

  /// dipasang di MaterialApp(navigatorKey: ...) biar bisa pindah layar dari sini
  static final nav = GlobalKey<NavigatorState>();

  final _hc = HiCookService.i;
  StreamSubscription<Map<String, dynamic>>? _dengar;
  bool _jalan = false;
  int _kunci = 0;
  String _teks = '';
  List<dynamic> _slots = const [];
  Route<void>? _ruteJawaban; // layar jawaban terakhir yang dibuka dari sini
  bool _lanjutan = false; // lagi nunggu jawaban langsung (tanpa "Hi Cook")

  /// layar yang mau nangani jawaban tertentu sendiri (misal layar Selesai masak: simpan/bagikan).
  /// balikin true kalau udah ditangani
  bool Function(Map<String, dynamic> jawaban)? tanganiDulu;

  /// dipanggil sekali dari MainShell (setelah login)
  Future<void> mulai({int coba = 0}) async {
    if (_jalan) return;
    if (!await _hc.pastikanCek()) {
      // server belum kejangkau (misal izin Local Network di iPhone baru di-Allow), coba lagi sebentar lagi
      if (coba < 12) Future.delayed(const Duration(seconds: 5), () => mulai(coba: coba + 1));
      return;
    }
    _jalan = true;
    _dengar ??= _hc.pesan.listen(_terima);
    await _nyalakan();
  }

  void kunci() => _kunci++;

  void lepas() {
    if (_kunci > 0) _kunci--;
    // tunggu layar sebelumnya beres matiin mic-nya
    if (_kunci == 0) Future.delayed(const Duration(milliseconds: 600), _nyalakan);
  }

  /// abis HiCook nanya ("mau yang mana?", "mau mulai masak?"), mic langsung dengerin
  /// jawabannya tanpa harus bilang "Hi Cook" lagi. kalau 5 detik diem, balik nunggu "Hi Cook"
  Future<void> dengarJawaban() async {
    if (!_jalan || _kunci > 0) return;
    _lanjutan = true;
    try {
      await _hc.mulaiMic(wakeword: false);
      _info('Aku dengerin jawabanmu...');
    } catch (_) {
      _lanjutan = false;
    }
  }

  /// bacain teks, terus kalau isinya pertanyaan langsung dengerin jawabannya
  Future<void> ucapLaluDengar(String teks) async {
    await _hc.ucapkan(teks);
    if (teks.trim().endsWith('?')) await dengarJawaban();
  }

  Future<void> _nyalakan() async {
    _lanjutan = false;
    if (!_jalan || _kunci > 0) return;
    try {
      await _hc.mulaiMic(wakeword: true);
    } catch (_) {
      // server/mic lagi ga bisa, dicoba lagi pas layar mic berikutnya ditutup
    }
  }

  void _terima(Map<String, dynamic> d) {
    if (_kunci > 0) return;
    switch (d['type']) {
      case 'wake':
        _info('Aku dengar, silakan bicara...');
      case 'final':
        _teks = '${d['teks'] ?? ''}'.trim();
        _slots = (d['slots'] as List?) ?? const [];
        // ga ada yang jawab -> balik nunggu "Hi Cook"
        if (_lanjutan && _teks.isEmpty) _nyalakan();
      case 'jawaban':
        if (_lanjutan) _nyalakan(); // abis jawaban, mic balik ke mode "Hi Cook"
        if (tanganiDulu?.call(d) ?? false) return;
        final n = nav.currentState;
        if (n != null) bukaJawaban(n, d, perintah: _teks, slots: _slots);
      case 'putus':
        Future.delayed(const Duration(seconds: 2), _nyalakan);
    }
  }

  /// buka layar sesuai jawaban server. dipakai juga sama layar Mendengarkan
  ///  - "mulai masak" -> Mode masak
  ///  - "bacakan bahannya" -> Detail resep (bahannya dibacain)
  ///  - lainnya -> layar jawaban
  Future<void> bukaJawaban(NavigatorState n, Map<String, dynamic> d,
      {String perintah = '', List<dynamic> slots = const [], bool ganti = false}) async {
    final aksi = d['aksi'] as Map?;
    final tipe = aksi?['tipe'];
    final id = '${aksi?['id'] ?? ''}';

    void buka(Widget layar, {bool jawaban = false}) {
      final rute = MaterialPageRoute<void>(builder: (_) => layar);
      // jawaban beruntun dari "Hi Cook" ga numpuk, cukup gantiin layar jawaban sebelumnya
      if (ganti || (_ruteJawaban?.isCurrent ?? false)) {
        n.pushReplacement(rute);
      } else {
        n.push(rute);
      }
      _ruteJawaban = jawaban ? rute : null;
    }

    if ((tipe == 'tampil_langkah' || tipe == 'tampil_bahan') && id.startsWith('R')) {
      try {
        final r = await _hc.detail(id);
        if (tipe == 'tampil_bahan') {
          _hc.ucapkan('${d['ucap'] ?? ''}');
          buka(RecipeDetailScreen(resep: r));
        } else {
          // layar masak sendiri yang ngabarin server & bacain langkah pertamanya
          buka(CookingModeScreen(resep: r));
        }
        return;
      } catch (_) {
        // detailnya gagal diambil, tampilin jawaban biasa aja
      }
    }
    if (tipe == 'buka_beranda') {
      n.popUntil((r) => r.isFirst);
      _hc.ucapkan('${d['ucap'] ?? ''}');
      return;
    }
    if (tipe == 'putar_video') {
      // YouTube dibuka, layar jawabannya tetap ditampilin di bawah ini
      final kueri = '${aksi?['kueri'] ?? ''}';
      if (kueri.isNotEmpty) {
        bukaVideoResep(kueri).then((ok) {
          if (!ok) _info('Video gagal dibuka.');
        });
      }
    }
    buka(VoiceResponseScreen(perintah: perintah, jawaban: d, slots: slots), jawaban: true);
  }

  void _info(String teks) {
    final c = nav.currentContext;
    if (c == null) return;
    ScaffoldMessenger.maybeOf(c)
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(teks), duration: const Duration(seconds: 2)));
  }
}
