import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../data/dummy/sample_recipes.dart';
import '../services/hicook_service.dart';
import '../services/suara.dart';
import '../services/wake_global.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text.dart';
import '../widgets/widgets.dart';
import 'tambah_resep_screen.dart';

// layar 10 Cooking completed ("Masakanmu siap!")
class CookingCompletedScreen extends StatefulWidget {
  const CookingCompletedScreen({super.key, required this.resep});

  final Resep resep;

  @override
  State<CookingCompletedScreen> createState() => _CookingCompletedScreenState();
}

class _CookingCompletedScreenState extends State<CookingCompletedScreen> {
  Resep get r => widget.resep;

  final _hc = HiCookService.i;
  bool _tersimpan = false;

  @override
  void initState() {
    super.initState();
    WakeGlobal.i.tanganiDulu = _tangani;
    _hc.sudahTersimpan(r).then((v) {
      if (mounted && v) setState(() => _tersimpan = true);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ucapan = 'Hore, kamu berhasil! ${r.judul} siap disajikan.';
      if (_hc.online) {
        // abis nanya, mic langsung dengerin jawabannya (ga perlu "Hi Cook")
        WakeGlobal.i.ucapLaluDengar('$ucapan Mau dibagikan ke komunitas, atau disimpan untuk nanti?');
      } else {
        Suara.bicara(ucapan);
      }
    });
  }

  @override
  void dispose() {
    if (WakeGlobal.i.tanganiDulu == _tangani) WakeGlobal.i.tanganiDulu = null;
    super.dispose();
  }

  // jawaban suara di layar ini: "simpan" / "bagikan" dikerjain di sini,
  // jawaban tanpa aksi (misal "nanti aja") cukup dibacain, sisanya (cari resep dll) diurus WakeGlobal
  bool _tangani(Map<String, dynamic> d) {
    if (!mounted) return false;
    final tipe = (d['aksi'] as Map?)?['tipe'];
    final ucap = '${d['ucap'] ?? d['tampil'] ?? ''}';
    switch (tipe) {
      case 'simpan_favorit':
        _hc.ucapkan(ucap);
        _simpan(sudahDiServer: true);
        return true;
      case 'bagikan':
        _hc.ucapkan(ucap);
        _bagikan();
        return true;
      case null:
        _hc.ucapkan(ucap);
        return true;
    }
    return false;
  }

  void _bagikan() => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const TambahResepScreen()),
      );

  void _simpan({bool sudahDiServer = false}) {
    // resep dari server ikut masuk bookmark server (resep pilihan berfoto belum punya id)
    if (!sudahDiServer) {
      _hc.simpanResep(r, true).catchError((_) {});
    } else {
      _hc.segarkanJumlah();
    }
    if (mounted) _tersimpan = true;
    _info('${r.judul} disimpan ke resep tersimpan.');
    _keBeranda();
  }

  void _info(String teks) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(teks)));
  }

  // balik ke layar paling awal tumpukan (MainShell)
  void _keBeranda() => Navigator.of(context).popUntil((route) => route.isFirst);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                  AppSpacing.pagePadding, AppSpacing.sm, AppSpacing.pagePadding, 0),
              child: Row(
                children: [
                  Expanded(child: Text('Masakanmu siap!', style: AppText.h2)),
                  AppIconButton(icon: LucideIcons.x, onPressed: _keBeranda),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                    AppSpacing.pagePadding, AppSpacing.lg, AppSpacing.pagePadding, AppSpacing.lg),
                children: [
                  _maskot(),
                  const SizedBox(height: AppSpacing.lg),
                  Text('Hore, kamu berhasil!',
                      textAlign: TextAlign.center, style: AppText.h1.copyWith(fontSize: 28)),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    '${r.judul} buatanmu\nsiap bikin meja makan lebih hangat.',
                    textAlign: TextAlign.center,
                    style: AppText.body.copyWith(color: AppColors.muted, height: 1.5),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  _ringkasan(),
                  const SizedBox(height: AppSpacing.md),
                  _kotakFoto(),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    'Masakan sederhana bisa jadi inspirasi hebat\nuntuk teman-teman di komunitas.',
                    textAlign: TextAlign.center,
                    style: AppText.caption.copyWith(height: 1.5),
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
                  AppButton(
                    label: 'Bagikan ke Komunitas',
                    icon: LucideIcons.send,
                    large: true,
                    expand: true,
                    onPressed: _bagikan,
                  ),
                  AppButton(
                    label: _tersimpan ? 'Resep sudah tersimpan' : 'Simpan untuk nanti',
                    icon: LucideIcons.bookmark,
                    ikonIsi: _tersimpan,
                    variant: AppButtonVariant.outline,
                    large: true,
                    expand: true,
                    onPressed: _tersimpan ? () => _info('Resep ini sudah ada di resep tersimpan.') : _simpan,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _maskot() {
    return SizedBox(
      height: 150,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Padding(
            padding: EdgeInsets.only(bottom: 30),
            child: Icon(LucideIcons.partyPopper, size: 32, color: Color(0xFFF7A35C)),
          ),
          const SizedBox(width: AppSpacing.lg),
          Image.asset('assets/images/chef.png', height: 150, fit: BoxFit.contain),
          const SizedBox(width: AppSpacing.lg),
          const Padding(
            padding: EdgeInsets.only(bottom: 50),
            child: Icon(LucideIcons.sparkles, size: 30, color: AppColors.primary),
          ),
        ],
      ),
    );
  }

  Widget _ringkasan() {
    final gaya = GoogleFonts.poppins(
        fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.heading);
    return Container(
      height: 64,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: AppSpacing.md,
        children: [
          const Icon(LucideIcons.badgeCheck, size: 22, color: AppColors.primary),
          Text(
            r.menit != null
                ? '${r.menit} menit  ·  ${r.porsi} porsi  ·  ${r.nLangkah} langkah'
                : '${r.nBahan} bahan  ·  ${r.nLangkah} langkah',
            style: gaya,
          ),
        ],
      ),
    );
  }

  Widget _kotakFoto() {
    return GestureDetector(
      // TODO: ambil foto / pilih dari galeri (perlu package image_picker)
      onTap: () => _info('Upload foto segera hadir.'),
      child: CustomPaint(
        foregroundPainter: _GarisPutus(),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg, horizontal: AppSpacing.lg),
          decoration: BoxDecoration(
            color: AppColors.primarySoft,
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          child: Column(
            spacing: AppSpacing.xs,
            children: [
              const Icon(LucideIcons.camera, size: 26, color: AppColors.primary),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Pamerkan hasil masakanmu',
                style: GoogleFonts.poppins(
                    fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.heading),
              ),
              Text('Ambil foto atau pilih dari galeri', style: AppText.label),
              const SizedBox(height: AppSpacing.xs),
              Text('Opsional · JPG atau PNG, maks. 10 MB', style: AppText.tiny),
            ],
          ),
        ),
      ),
    );
  }
}

// garis putus-putus di pinggir kotak upload foto
class _GarisPutus extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.primary.withValues(alpha: 0.5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(
          Offset.zero & size, const Radius.circular(AppRadius.md)));
    for (final metric in path.computeMetrics()) {
      var jarak = 0.0;
      while (jarak < metric.length) {
        canvas.drawPath(metric.extractPath(jarak, jarak + 6), paint);
        jarak += 11;
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
