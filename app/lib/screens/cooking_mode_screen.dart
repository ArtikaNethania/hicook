import 'dart:async';

import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../data/dummy/sample_recipes.dart';
import '../services/hicook_service.dart';
import '../services/suara.dart';
import '../services/video_resep.dart';
import '../services/wake_global.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text.dart';
import '../widgets/widgets.dart';
import 'cooking_completed_screen.dart';
import 'cooking_timer_screen.dart';

// layar 08 Hands-free cooking ("Mode memasak")
// tiap pindah langkah, HiCook bacain langkahnya pakai TTS.
// kalau server nyambung: mic terus nyala nunggu "Hi Cook", jadi bisa bilang "Hi Cook, lanjut"
// tanpa nyentuh HP. tombol juga lewat dialog manager biar state-nya sama
class CookingModeScreen extends StatefulWidget {
  const CookingModeScreen({super.key, required this.resep});

  final Resep resep;

  @override
  State<CookingModeScreen> createState() => _CookingModeScreenState();
}

class _CookingModeScreenState extends State<CookingModeScreen> {
  int _i = 0; // langkah yang lagi tampil (mulai dari 0)
  bool _micAktif = true;

  final _hc = HiCookService.i;
  StreamSubscription<Map<String, dynamic>>? _dengar;
  bool _pakaiServer = false;
  bool _timerTerbuka = false;
  String _dengarTeks = ''; // teks parsial waktu user ngomong setelah "Hi Cook"
  int _nomorSuara = -1; // kalimat terakhir yang dibacain layar ini

  Resep get r => widget.resep;
  bool get _terakhir => _i == r.langkah.length - 1;
  int? get _durasi => durasiLangkah(r.langkah[_i]);

  @override
  void initState() {
    super.initState();
    WakeGlobal.i.kunci(); // "Hi Cook" di layar ini diurus sendiri
    WidgetsBinding.instance.addPostFrameCallback((_) => _mulai());
  }

  Future<void> _mulai() async {
    if (_hc.online) {
      try {
        await _hc.sambung();
        _dengar = _hc.pesan.listen(_terima);
        if (mounted) setState(() => _pakaiServer = true);
        // resep server cukup dikasih id-nya, resep pilihan (lokal) dikirim isinya
        r.id != null ? _hc.bukaResep(r.id!, porsi: r.porsi) : _hc.bukaResepLokal(r);
        _hc.perintah('mulai_masak'); // server balas langkah 1 + teks yang dibacakan
        if (_micAktif) await _nyalakanMic();
        return;
      } catch (_) {
        _pakaiServer = false;
      }
    }
    _bacakan();
  }

  Future<void> _nyalakanMic() async {
    final ok = await _hc.mulaiMic(wakeword: true);
    if (!ok && mounted) setState(() => _micAktif = false);
  }

  @override
  void dispose() {
    _dengar?.cancel();
    _hc.berhentiMic();
    // layar Selesai masak udah mulai ngomong duluan, jadi cuma stop kalimat dari layar ini
    Suara.stopKalauTerakhir(_nomorSuara);
    WakeGlobal.i.lepas(); // balik ke layar biasa, "Hi Cook" global nyala lagi
    super.dispose();
  }

  void _terima(Map<String, dynamic> d) {
    if (!mounted) return;
    switch (d['type']) {
      case 'wake':
        setState(() => _dengarTeks = 'Aku dengar...');
      case 'parsial':
        setState(() => _dengarTeks = '${d['teks']}');
      case 'final':
        setState(() => _dengarTeks = '');
      case 'jawaban':
        _jalankanJawaban(d);
    }
  }

  // aksi dari dialog manager -> ubah layar, terus bacakan jawabannya
  void _jalankanJawaban(Map<String, dynamic> d) {
    final aksi = d['aksi'] as Map<String, dynamic>?;
    switch (aksi?['tipe']) {
      case 'tampil_langkah':
        final n = (aksi!['langkah'] as num).toInt();
        if (n >= 0 && n < r.langkah.length) setState(() => _i = n);
      case 'selesai_masak':
        _selesai();
        return;
      case 'timer_mulai':
        _bukaTimer(detik: (aksi!['detik'] as num).toInt());
      case 'kecepatan':
        Suara.ubahKecepatan(aksi!['arah'] == 'naik');
      case 'stop_bicara':
        Suara.stop();
        return;
      case 'putar_video':
        bukaVideoResep('${aksi!['kueri'] ?? 'resep ${r.judul}'}');
      case 'buka_beranda':
        Navigator.of(context).popUntil((route) => route.isFirst);
        return;
    }
    _hc.ucapkan('${d['ucap'] ?? d['tampil'] ?? ''}');
    _nomorSuara = Suara.nomor;
  }

  void _bacakan() {
    final tip = r.tipLangkah(_i);
    final teks = 'Langkah ${_i + 1}. ${r.langkah[_i]} ${tip ?? ''}';
    _pakaiServer ? _hc.ucapkan(teks) : Suara.bicara(teks);
    _nomorSuara = Suara.nomor;
  }

  // dipanggil dari tombol. kalau server nyambung, lewat dialog manager (jawabannya ditangkap _terima)
  void jalankanAksi(String aksi) {
    if (_pakaiServer) {
      const intent = {
        'lanjut': 'langkah_berikutnya',
        'kembali': 'langkah_sebelumnya',
        'ulangi': 'ulangi_langkah',
        'set_timer': 'set_timer',
      };
      _hc.perintah(intent[aksi]!);
      return;
    }
    switch (aksi) {
      case 'lanjut':
        if (_terakhir) {
          _selesai();
        } else {
          setState(() => _i++);
          _bacakan();
        }
      case 'kembali':
        if (_i > 0) {
          setState(() => _i--);
          _bacakan();
        }
      case 'ulangi':
        _bacakan();
      case 'set_timer':
        _bukaTimer();
    }
  }

  void _tukarMic() {
    setState(() => _micAktif = !_micAktif);
    if (!_pakaiServer) return;
    _micAktif ? _nyalakanMic() : _hc.berhentiMic();
  }

  void _selesai() {
    Suara.stop();
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => CookingCompletedScreen(resep: r)),
    );
  }

  Future<void> _bukaTimer({int? detik}) async {
    final d = detik ?? _durasi;
    if (d == null || _timerTerbuka) return;
    _timerTerbuka = true;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CookingTimerScreen(resep: r, langkahKe: _i, detik: d, pakaiServer: _pakaiServer),
      ),
    );
    _timerTerbuka = false;
  }

  void _lihatBahan() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
      ),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.sm,
            children: [
              Text('Bahan-bahan', style: AppText.h3),
              for (final b in r.bahan) Text('•  $b', style: AppText.body),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tip = r.tipLangkah(_i);
    final durasi = _durasi;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                  AppSpacing.pagePadding, AppSpacing.sm, AppSpacing.pagePadding, 0),
              child: Row(
                children: [
                  AppIconButton(
                    icon: LucideIcons.arrowLeft,
                    onPressed: () => Navigator.of(context).maybePop(),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(child: Text('Mode memasak', style: AppText.h2)),
                  AppIconButton(icon: LucideIcons.ellipsis, onPressed: _lihatBahan),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                    AppSpacing.pagePadding, AppSpacing.lg, AppSpacing.pagePadding, AppSpacing.lg),
                children: [
                  Text(r.judul, style: AppText.h3.copyWith(fontSize: 18)),
                  const SizedBox(height: AppSpacing.md),
                  _progres(),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'LANGKAH ${_i + 1} DARI ${r.langkah.length}',
                          style: AppText.tiny
                              .copyWith(fontWeight: FontWeight.w600, letterSpacing: 0.3),
                        ),
                      ),
                      _chipMic(),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 250),
                    child: Text(
                      r.langkah[_i],
                      key: ValueKey(_i),
                      style: AppText.h1.copyWith(fontSize: 30, height: 1.2),
                    ),
                  ),
                  if (tip != null) ...[
                    const SizedBox(height: AppSpacing.md),
                    Text(tip, style: AppText.body.copyWith(color: AppColors.muted, height: 1.5)),
                  ],
                  if (durasi != null) ...[
                    const SizedBox(height: AppSpacing.xl),
                    _kartuTimer(durasi),
                    const SizedBox(height: AppSpacing.md),
                    AppButton(
                      label: 'Mulai timer ${_formatDurasi(durasi)}',
                      icon: LucideIcons.timer,
                      variant: AppButtonVariant.outline,
                      expand: true,
                      onPressed: () => jalankanAksi('set_timer'),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.xl),
                  Text(
                    _dengarTeks.isNotEmpty
                        ? '“$_dengarTeks”'
                        : _pakaiServer && _micAktif
                            ? 'Bilang “Hi Cook, lanjut”, “Hi Cook, ulangi”,\natau “Hi Cook, pasang timer”. Bisa ketuk juga!'
                            : 'Bilang “Berikutnya”, “Sebelumnya”,\natau “Ulangi langkah”. Bisa ketuk juga!',
                    textAlign: TextAlign.center,
                    style: _dengarTeks.isNotEmpty
                        ? AppText.body.copyWith(color: AppColors.primaryDark)
                        : AppText.tiny,
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                  AppSpacing.pagePadding, 0, AppSpacing.pagePadding, AppSpacing.lg),
              child: Column(
                spacing: AppSpacing.sm,
                children: [
                  Row(
                    spacing: AppSpacing.sm,
                    children: [
                      Expanded(
                        child: AppButton(
                          label: 'Sebelumnya',
                          icon: LucideIcons.arrowLeft,
                          variant: AppButtonVariant.outline,
                          large: true,
                          expand: true,
                          onPressed: () => jalankanAksi('kembali'),
                        ),
                      ),
                      Expanded(
                        child: AppButton(
                          label: _terakhir ? 'Selesai' : 'Berikutnya',
                          icon: _terakhir ? LucideIcons.check : LucideIcons.arrowRight,
                          large: true,
                          expand: true,
                          onPressed: () => jalankanAksi('lanjut'),
                        ),
                      ),
                    ],
                  ),
                  Row(
                    spacing: AppSpacing.sm,
                    children: [
                      Expanded(
                        child: AppSoftButton(
                          label: 'Ulangi',
                          icon: LucideIcons.rotateCcw,
                          onTap: () => jalankanAksi('ulangi'),
                        ),
                      ),
                      Expanded(
                        child: AppSoftButton(
                          label: _micAktif ? 'Jeda mic' : 'Nyalakan mic',
                          icon: _micAktif ? LucideIcons.micOff : LucideIcons.mic,
                          onTap: _tukarMic,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatDurasi(int detik) =>
      detik >= 60 && detik % 60 == 0 ? '${detik ~/ 60} menit' : '$detik detik';

  Widget _progres() {
    return Row(
      spacing: 6,
      children: [
        for (var k = 0; k < r.langkah.length; k++)
          Expanded(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              height: 4,
              decoration: BoxDecoration(
                color: k <= _i ? AppColors.primary : AppColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
      ],
    );
  }

  Widget _chipMic() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: 6),
      decoration: BoxDecoration(
        color: _micAktif ? AppColors.primarySoft : AppColors.border,
        borderRadius: BorderRadius.circular(100),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 4,
        children: [
          Icon(_micAktif ? LucideIcons.mic : LucideIcons.micOff,
              size: 14, color: _micAktif ? AppColors.primary : AppColors.muted),
          Text(
            _micAktif ? 'Mikrofon aktif' : 'Mikrofon dijeda',
            style: AppText.tiny.copyWith(
                fontWeight: FontWeight.w600,
                color: _micAktif ? AppColors.primaryDark : AppColors.muted),
          ),
        ],
      ),
    );
  }

  Widget _kartuTimer(int detik) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.md),
        onTap: () => jalankanAksi('set_timer'),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.md),
          child: Row(
            spacing: AppSpacing.md,
            children: [
              const Icon(LucideIcons.timer, size: 22, color: AppColors.primary),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    Text(
                      'Biar aku hitung waktunya',
                      style: GoogleFonts.poppins(
                          fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.heading),
                    ),
                    Text('Bilang “Atur timer ${_formatDurasi(detik)}”', style: AppText.tiny),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
