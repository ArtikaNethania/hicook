import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:record/record.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import '../data/dummy/sample_recipes.dart';
import 'pengaturan_store.dart';
import 'suara.dart';

// penghubung app ke server HiCook di laptop (lihat dokumen format pesan app-server)
//  - REST  : resep, detail, bookmark
//  - WebSocket /ws : audio mic (PCM 16-bit, 16 kHz, mono) + pesan JSON
// kalau server ga nyala, layar tetap jalan pakai data contoh (online = false)
class HiCookService {
  HiCookService._();
  static final HiCookService i = HiCookService._();

  bool online = false;
  String status = 'belum dicek';

  WebSocketChannel? _ws;
  final _pesan = StreamController<Map<String, dynamic>>.broadcast();
  AudioRecorder? _rekam;
  StreamSubscription<Uint8List>? _alirMic;

  /// semua pesan JSON dari server (siap, wake, parsial, final, jawaban, error, ...)
  Stream<Map<String, dynamic>> get pesan => _pesan.stream;
  bool get micNyala => _alirMic != null;

  String? _alamatDicek;

  Future<String> _alamat() async {
    final a = await PengaturanStore.alamatServer();
    // waktu ngetes di Chrome di laptop yang sama, server ada di localhost
    if (kIsWeb && a == PengaturanStore.serverBawaan) return 'localhost:8000';
    return a;
  }

  // alamat lengkap pakai http/https.
  // IP laptop (192.168.x.x:8000) -> http biasa
  // alamat tunnel (xxx.trycloudflare.com, tanpa port) -> https, biar bisa dites dari mana aja
  Future<String> _dasar() async {
    var a = (await _alamat()).trim();
    if (a.endsWith('/')) a = a.substring(0, a.length - 1);
    if (a.startsWith('http://') || a.startsWith('https://')) return a;
    final host = a.split(':').first;
    final lokal = a.contains(':') || host == 'localhost' || RegExp(r'^[\d.]+$').hasMatch(host);
    return '${lokal ? 'http' : 'https'}://$a';
  }

  // ---------- REST ----------
  Future<dynamic> _get(String path) async {
    final r = await http.get(Uri.parse('${await _dasar()}$path')).timeout(const Duration(seconds: 8));
    if (r.statusCode != 200) throw Exception('server balas ${r.statusCode}');
    return jsonDecode(utf8.decode(r.bodyBytes));
  }

  Future<bool>? _cek;

  /// cek server cukup sekali, layar lain tinggal nunggu hasil yang sama
  /// kalau alamat server diganti di Pengaturan, dicek ulang & websocket lama ditutup
  Future<bool> pastikanCek() async {
    final a = await _alamat();
    if (a != _alamatDicek) {
      _alamatDicek = a;
      _cek = null;
      await _ws?.sink.close();
      _ws = null;
    }
    // yang disimpen cuma hasil "nyambung". kalau gagal, layar berikutnya boleh nyoba lagi
    // (di iPhone, request pertama sering gagal karena popup izin Local Network baru muncul)
    final hasil = await (_cek ??= cekServer());
    if (!hasil) _cek = null;
    return hasil;
  }

  /// dipanggil sekali waktu app mulai / dari layar Pengaturan
  Future<bool> cekServer() async {
    try {
      final s = await _get('/status') as Map<String, dynamic>;
      online = true;
      status = 'NLU ${s['nlu']}, ASR ${s['asr']}, wake word ${s['wakeword']}';
    } catch (e) {
      online = false;
      status = 'server nggak kejangkau ($e)';
    }
    return online;
  }

  Future<List<Resep>> rekomendasi({int n = 8}) async {
    if (!online) return resepContoh;
    try {
      final d = await _get('/resep/rekomendasi?n=$n') as List;
      return [for (final x in d) Resep.dariServer(x as Map<String, dynamic>)];
    } catch (_) {
      return resepContoh;
    }
  }

  Future<List<Resep>> cari({String q = '', String kategori = '', int n = 20}) async {
    final d = await _get('/resep?q=${Uri.encodeQueryComponent(q)}&kategori=$kategori&n=$n') as List;
    return [for (final x in d) Resep.dariServer(x as Map<String, dynamic>)];
  }

  Future<List<Resep>> banyak(List<String> ids) async {
    if (ids.isEmpty) return [];
    final d = await _get('/resep-banyak?id=${ids.join(',')}') as List;
    return [for (final x in d) Resep.dariServer(x as Map<String, dynamic>)];
  }

  /// detail lengkap (bahan sudah diskala sesuai porsi)
  Future<Resep> detail(String id, {int porsi = 2}) async =>
      Resep.dariServer(await _get('/resep/$id?porsi=$porsi') as Map<String, dynamic>);

  /// buat layar Bookmark (bentuk map-nya ngikutin dummy_favorit.dart punya Kezia)
  Future<List<Map<String, dynamic>>> daftarFavorit() async {
    final d = await _get('/favorit') as List;
    return [
      for (final x in d.cast<Map<String, dynamic>>())
        {
          'id': x['id'],
          'judul': x['judul'],
          'foto': null,
          'waktu': '${x['jumlah_bahan']} bahan · ${x['jumlah_langkah']} langkah',
          'porsi': 2,
          'rating': null,
          'loves': x['loves'],
          'tingkat': '',
          'favorit': true,
        },
    ];
  }

  Future<void> simpanFavorit(String id, bool simpan) async {
    final uri = Uri.parse('${await _dasar()}/favorit/$id');
    await (simpan ? http.post(uri) : http.delete(uri)).timeout(const Duration(seconds: 8));
  }

  // resep contoh (tanpa id server) atau saat server mati disimpan di memori app, kuncinya judul
  final favoritLokal = <String, Resep>{};

  /// jumlah resep tersimpan (server + lokal), dipakai layar Profil. null = belum dihitung
  final jumlahTersimpan = ValueNotifier<int?>(null);

  /// simpan / hapus dari bookmark. resep server -> server, selain itu -> memori app
  Future<void> simpanResep(Resep r, bool simpan) async {
    if (r.id != null && online) {
      try {
        await simpanFavorit(r.id!, simpan);
      } finally {
        await segarkanJumlah();
      }
      return;
    }
    simpan ? favoritLokal[r.judul] = r : favoritLokal.remove(r.judul);
    await segarkanJumlah();
  }

  Future<void> segarkanJumlah() async {
    var n = favoritLokal.length;
    if (online) {
      try {
        n += (await _get('/favorit') as List).length;
      } catch (_) {}
    }
    jumlahTersimpan.value = n;
  }

  /// resep ini sudah ada di bookmark? (server untuk resep server, memori app untuk sisanya)
  Future<bool> sudahTersimpan(Resep r) async {
    if (favoritLokal.containsKey(r.judul)) return true;
    if (r.id != null && online) {
      try {
        final d = await _get('/favorit') as List;
        return d.any((x) => (x as Map)['id'] == r.id);
      } catch (_) {}
    }
    return false;
  }

  /// isi layar "Resep tersimpan": bookmark server + resep lokal yang disimpan
  Future<List<Map<String, dynamic>>> daftarSemuaFavorit() async {
    final server = online ? await daftarFavorit() : <Map<String, dynamic>>[];
    return [
      for (final r in favoritLokal.values)
        {
          'id': 'lokal:${r.judul}',
          'judul': r.judul,
          'foto': r.foto,
          'waktu': r.menit != null ? '${r.menit} menit' : '${r.nBahan} bahan · ${r.nLangkah} langkah',
          'porsi': r.porsi,
          'rating': r.rating,
          'loves': r.loves,
          'tingkat': r.tingkat ?? '',
          'favorit': true,
        },
      ...server,
    ];
  }

  // ---------- WebSocket ----------
  Future<void> sambung({String peserta = ''}) async {
    if (_ws != null) return;
    // http -> ws, https -> wss
    final dasar = (await _dasar()).replaceFirst('http', 'ws');
    final uri = Uri.parse('$dasar/ws${peserta.isEmpty ? '' : '?peserta=$peserta'}');
    final ws = WebSocketChannel.connect(uri);
    await ws.ready.timeout(const Duration(seconds: 8));
    _ws = ws;
    ws.stream.listen(
      (data) {
        if (data is String) _pesan.add(jsonDecode(data) as Map<String, dynamic>);
      },
      onDone: _putus,
      onError: (_) => _putus(),
    );
  }

  void _putus() {
    _ws = null;
    berhentiMic();
    _pesan.add({'type': 'putus'});
  }

  void kirim(Map<String, dynamic> d) => _ws?.sink.add(jsonEncode(d));

  void teks(String t) => kirim({'type': 'teks', 'teks': t});

  /// tombol di layar, lewat dialog manager juga biar state-nya sama kayak suara
  void perintah(String intent, [List<List<String>> slots = const []]) =>
      kirim({'type': 'perintah', 'intent': intent, 'slots': slots});

  /// kasih tahu server resep yang lagi dibuka (dari tombol, bukan suara)
  void bukaResep(String id, {int porsi = 2, int? langkah}) =>
      kirim({'type': 'buka_resep', 'id': id, 'porsi': porsi, 'langkah': langkah});

  /// resep yang cuma ada di app (6 resep pilihan berfoto): isinya dikirim biar bisa diperintah pakai suara.
  /// keterangan kecil (tips) ikut digabung ke langkahnya, jadi ikut dibacakan
  void bukaResepLokal(Resep r) => kirim({
        'type': 'buka_resep_lokal',
        'porsi': r.porsi,
        'resep': {
          'judul': r.judul,
          'kategori': r.kategori,
          'bahan': r.bahan,
          'langkah': [
            for (var i = 0; i < r.langkah.length; i++)
              [r.langkah[i], if (r.tipLangkah(i) != null) r.tipLangkah(i)].join(' '),
          ],
        },
      });

  /// mulai kirim suara mic. wakeword = true -> server nunggu "Hi Cook" dulu
  Future<bool> mulaiMic({bool wakeword = false}) async {
    await sambung();
    _rekam ??= AudioRecorder();
    if (!await _rekam!.hasPermission()) return false;
    kirim({'type': 'mulai', 'mode': wakeword ? 'wakeword' : 'tekan'});
    if (_alirMic != null) return true; // mic udah nyala, cukup ganti mode
    final alir = await _rekam!.startStream(const RecordConfig(
      encoder: AudioEncoder.pcm16bits,
      sampleRate: 16000,
      numChannels: 1,
      echoCancel: true,
      noiseSuppress: true,
    ));
    _alirMic = alir.listen((potongan) => _ws?.sink.add(potongan));
    return true;
  }

  Future<void> berhentiMic() async {
    kirim({'type': 'berhenti'});
    await _alirMic?.cancel();
    _alirMic = null;
    await _rekam?.stop();
  }

  /// bacakan jawaban. selama HP ngomong, server ngabaikan suara mic biar ga kedengeran sendiri
  Future<void> ucapkan(String teks) async {
    if (teks.trim().isEmpty) return;
    kirim({'type': 'tts_mulai'});
    try {
      await Suara.bicara(teks);
    } finally {
      kirim({'type': 'tts_selesai'});
    }
  }
}
