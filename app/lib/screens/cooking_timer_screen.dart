import 'dart:async';
import 'dart:math' as math;

import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../data/dummy/sample_recipes.dart';
import '../services/hicook_service.dart';
import '../services/suara.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text.dart';
import '../widgets/widgets.dart';

// layar 09 Cooking timer
class CookingTimerScreen extends StatefulWidget {
  const CookingTimerScreen({
    super.key,
    required this.resep,
    required this.langkahKe,
    required this.detik,
    this.pakaiServer = false,
  });

  final Resep resep;
  final int langkahKe; // index langkah, mulai dari 0
  final int detik;
  final bool pakaiServer; // true: perintah suara "Hi Cook, jeda timer" dst ikut ngatur timer ini

  @override
  State<CookingTimerScreen> createState() => _CookingTimerScreenState();
}

class _CookingTimerScreenState extends State<CookingTimerScreen> {
  Timer? _ticker;
  late int _total = widget.detik;
  late int _sisa = widget.detik;
  bool _jalan = true;

  StreamSubscription<Map<String, dynamic>>? _dengar;

  bool get _habis => _sisa <= 0;

  @override
  void initState() {
    super.initState();
    _mulai();
    if (widget.pakaiServer) _dengar = HiCookService.i.pesan.listen(_terima);
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _dengar?.cancel();
    super.dispose();
  }

  // perintah timer lewat suara. yang bacain jawabannya layar Mode memasak (di bawah layar ini)
  void _terima(Map<String, dynamic> d) {
    if (!mounted || d['type'] != 'jawaban') return;
    final aksi = d['aksi'] as Map<String, dynamic>?;
    switch (aksi?['tipe']) {
      case 'timer_jeda':
        setState(() => _jalan = false);
      case 'timer_lanjut':
        setState(() {
          _jalan = true;
          _sisa = (aksi!['detik'] as num?)?.toInt() ?? _sisa;
        });
        if (_ticker == null || !_ticker!.isActive) _mulai();
      case 'timer_ubah':
        final baru = (aksi!['detik'] as num).toInt();
        setState(() {
          _total = math.max(_total, baru);
          _sisa = baru;
        });
        if (_ticker == null || !_ticker!.isActive) _mulai();
      case 'timer_batal':
        Navigator.of(context).maybePop();
      case 'tampil_langkah' || 'selesai_masak':
        Navigator.of(context).maybePop(); // user udah lanjut ke langkah lain
    }
  }

  void _mulai() {
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!_jalan) return;
      setState(() => _sisa--);
      if (_habis) {
        _ticker?.cancel();
        const kalimat = 'Waktunya habis! Ayo lanjut ke langkah berikutnya.';
        widget.pakaiServer ? HiCookService.i.ucapkan(kalimat) : Suara.bicara(kalimat);
      }
    });
  }

  // dari tombol. kalau server nyambung, dialog manager juga dikabarin biar timernya sama
  void jalankanAksi(String aksi) {
    final hc = HiCookService.i;
    switch (aksi) {
      case 'jeda':
        if (widget.pakaiServer) hc.teks(_jalan ? 'jeda timer' : 'lanjutkan timer');
        setState(() => _jalan = !_jalan);
      case 'tambah':
        if (widget.pakaiServer) hc.kirim({'type': 'timer_tambah', 'detik': 30});
        setState(() {
          _total += 30;
          _sisa += 30;
          _jalan = true;
        });
        if (_ticker == null || !_ticker!.isActive) _mulai();
      case 'hentikan':
        if (widget.pakaiServer) hc.teks('batalkan timer');
        Navigator.of(context).maybePop();
    }
  }

  String _jam(int detik) {
    final d = math.max(detik, 0);
    return '${(d ~/ 60).toString().padLeft(2, '0')}:${(d % 60).toString().padLeft(2, '0')}';
  }

  String _lama(int detik) => detik % 60 == 0 ? '${detik ~/ 60} menit' : _jam(detik);

  String get _judul {
    if (_habis) return 'Waktunya habis!';
    return widget.resep.langkah[widget.langkahKe].toLowerCase().contains('aduk')
        ? 'Aduk, biar makin lezat.'
        : 'Tunggu sebentar ya.';
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.resep;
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
                  Expanded(child: Text('Timer memasak', style: AppText.h2)),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                    AppSpacing.pagePadding, AppSpacing.lg, AppSpacing.pagePadding, AppSpacing.lg),
                children: [
                  Text(
                    '${r.judul.toUpperCase()} · LANGKAH ${widget.langkahKe + 1}',
                    textAlign: TextAlign.center,
                    style: AppText.tiny.copyWith(fontWeight: FontWeight.w600, letterSpacing: 0.3),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(_judul, textAlign: TextAlign.center, style: AppText.h2),
                  const SizedBox(height: AppSpacing.xl),
                  Center(child: _lingkaran()),
                  const SizedBox(height: AppSpacing.xl),
                  Center(child: _chipStatus()),
                  const SizedBox(height: AppSpacing.lg),
                  Row(
                    spacing: AppSpacing.sm,
                    children: [
                      Expanded(
                        child: AppButton(
                          label: _jalan ? 'Jeda' : 'Lanjut',
                          icon: _jalan ? LucideIcons.pause : LucideIcons.play,
                          expand: true,
                          onPressed: _habis ? null : () => jalankanAksi('jeda'),
                        ),
                      ),
                      Expanded(
                        child: AppButton(
                          label: 'Hentikan',
                          icon: LucideIcons.square,
                          variant: AppButtonVariant.outline,
                          expand: true,
                          onPressed: () => jalankanAksi('hentikan'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  AppButton(
                    label: 'Tambah 30 detik',
                    icon: LucideIcons.plus,
                    variant: AppButtonVariant.outline,
                    expand: true,
                    onPressed: () => jalankanAksi('tambah'),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    'Bilang “Jeda timer”, “Hentikan timer”,\natau “Tambah 30 detik”. Bisa ketuk juga!',
                    textAlign: TextAlign.center,
                    style: AppText.tiny,
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                  AppSpacing.pagePadding, 0, AppSpacing.pagePadding, AppSpacing.lg),
              child: AppSoftButton(
                label: 'Kembali ke langkah',
                icon: LucideIcons.arrowLeft,
                onTap: () => Navigator.of(context).maybePop(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _lingkaran() {
    final persen = _total == 0 ? 0.0 : (_sisa / _total).clamp(0.0, 1.0);
    return SizedBox(
      width: 264,
      height: 264,
      child: CustomPaint(
        painter: _CincinTimer(persen),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: AppSpacing.xs,
          children: [
            Icon(_habis ? LucideIcons.bellRing : LucideIcons.timer,
                size: 22, color: AppColors.primary),
            Text(
              _jam(_sisa),
              style: GoogleFonts.fredoka(
                  fontSize: 60, fontWeight: FontWeight.w600, color: AppColors.heading, height: 1),
            ),
            Text('tersisa dari ${_lama(_total)}', style: AppText.caption),
          ],
        ),
      ),
    );
  }

  Widget _chipStatus() {
    final teks = _habis
        ? 'Timer selesai'
        : _jalan
            ? 'Timer berjalan · suara aktif'
            : 'Timer dijeda';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.primarySoft,
        borderRadius: BorderRadius.circular(100),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 4,
        children: [
          const Icon(LucideIcons.mic, size: 14, color: AppColors.primary),
          Text(teks,
              style: AppText.tiny
                  .copyWith(fontWeight: FontWeight.w600, color: AppColors.primaryDark)),
        ],
      ),
    );
  }
}

// cincin progres: latar krem tipis, bagian merah = sisa waktu (mulai dari atas, searah jarum jam)
class _CincinTimer extends CustomPainter {
  _CincinTimer(this.persen);

  final double persen;

  @override
  void paint(Canvas canvas, Size size) {
    const tebal = 12.0;
    final rect = Rect.fromLTWH(tebal / 2, tebal / 2, size.width - tebal, size.height - tebal);
    final dasar = Paint()
      ..color = AppColors.primarySoft
      ..style = PaintingStyle.stroke
      ..strokeWidth = tebal;
    final isi = Paint()
      ..color = AppColors.primary
      ..style = PaintingStyle.stroke
      ..strokeWidth = tebal
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, 0, math.pi * 2, false, dasar);
    if (persen > 0) {
      canvas.drawArc(rect, -math.pi / 2, math.pi * 2 * persen, false, isi);
    }
  }

  @override
  bool shouldRepaint(_CincinTimer old) => old.persen != persen;
}
