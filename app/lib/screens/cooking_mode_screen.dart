import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../data/dummy/sample_recipes.dart';
import '../services/suara.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text.dart';
import '../widgets/widgets.dart';
import 'cooking_completed_screen.dart';
import 'cooking_timer_screen.dart';

// layar 08 Hands-free cooking ("Mode memasak")
// tiap pindah langkah, HiCook bacain langkahnya pakai TTS
class CookingModeScreen extends StatefulWidget {
  const CookingModeScreen({super.key, required this.resep});

  final Resep resep;

  @override
  State<CookingModeScreen> createState() => _CookingModeScreenState();
}

class _CookingModeScreenState extends State<CookingModeScreen> {
  int _i = 0; // langkah yang lagi tampil (mulai dari 0)
  bool _micAktif = true;

  Resep get r => widget.resep;
  bool get _terakhir => _i == r.langkah.length - 1;
  int? get _durasi => durasiLangkah(r.langkah[_i]);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _bacakan());
  }

  @override
  void dispose() {
    Suara.stop();
    super.dispose();
  }

  void _bacakan() {
    final tip = r.tipLangkah(_i);
    Suara.bicara('Langkah ${_i + 1}. ${r.langkah[_i]} ${tip ?? ''}');
  }

  // dipanggil dari tombol, nanti juga dari aksi dialog manager di server
  // (lanjut, kembali, ulangi, set_timer)
  void jalankanAksi(String aksi) {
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

  void _selesai() {
    Suara.stop();
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => CookingCompletedScreen(resep: r)),
    );
  }

  void _bukaTimer() {
    final detik = _durasi;
    if (detik == null) return;
    Suara.stop();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CookingTimerScreen(resep: r, langkahKe: _i, detik: detik),
      ),
    );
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
                      onPressed: _bukaTimer,
                    ),
                  ],
                  const SizedBox(height: AppSpacing.xl),
                  Text(
                    'Bilang “Berikutnya”, “Sebelumnya”,\natau “Ulangi langkah”. Bisa ketuk juga!',
                    textAlign: TextAlign.center,
                    style: AppText.tiny,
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
                          onTap: () => setState(() => _micAktif = !_micAktif),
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
        onTap: _bukaTimer,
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
