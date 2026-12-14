import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../data/dummy/sample_recipes.dart';
import '../services/hicook_service.dart';
import '../services/video_resep.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text.dart';
import '../widgets/widgets.dart';
import 'cooking_mode_screen.dart';

// layar 07 Recipe detail
class RecipeDetailScreen extends StatefulWidget {
  const RecipeDetailScreen({super.key, required this.resep});

  final Resep resep;

  @override
  State<RecipeDetailScreen> createState() => _RecipeDetailScreenState();
}

class _RecipeDetailScreenState extends State<RecipeDetailScreen> {
  final _bahanSiap = <int>{}; // index bahan yang udah dicentang
  bool _disimpan = false;
  bool _memuat = false;
  late Resep _r = widget.resep;

  Resep get r => _r;

  @override
  void initState() {
    super.initState();
    _disimpan = widget.resep.favorit || HiCookService.i.favoritLokal.containsKey(widget.resep.judul);
    // kartu dari server cuma ringkasan, bahan & langkahnya diambil di sini
    if (r.id != null && r.bahan.isEmpty) {
      _memuat = true;
      _muatDetail();
    }
  }

  Future<void> _muatDetail() async {
    try {
      final d = await HiCookService.i.detail(r.id!, porsi: r.porsi);
      if (mounted) {
        setState(() {
          _r = d;
          _disimpan = d.favorit;
        });
      }
    } catch (_) {
      if (mounted) _info('Gagal ambil detail resep dari server.');
    }
    if (mounted) setState(() => _memuat = false);
  }

  Future<void> _tukarSimpan() async {
    setState(() => _disimpan = !_disimpan);
    _info(_disimpan ? 'Resep disimpan.' : 'Resep dihapus dari simpanan.');
    try {
      await HiCookService.i.simpanResep(r, _disimpan);
    } catch (_) {
      if (mounted) _info('Bookmark gagal kesimpan di server.');
    }
  }

  void _info(String teks) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(teks)));
  }

  void _mulaiMasak() {
    if (r.langkah.isEmpty) {
      _info(_memuat ? 'Sebentar, langkahnya lagi dimuat.' : 'Resep ini belum punya langkah.');
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => CookingModeScreen(resep: r)),
    );
  }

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
                  AppIconButton(
                    icon: LucideIcons.arrowLeft,
                    onPressed: () => Navigator.of(context).maybePop(),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(child: Text('Detail resep', style: AppText.h2)),
                  AppIconButton(
                    icon: LucideIcons.bookmark,
                    isi: _disimpan,
                    color: _disimpan ? AppColors.primary : null,
                    onPressed: _tukarSimpan,
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                    AppSpacing.pagePadding, AppSpacing.lg, AppSpacing.pagePadding, AppSpacing.lg),
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    child: (r.fotoBesar ?? r.foto) == null
                        ? Container(
                            height: 144,
                            color: AppColors.primarySoft,
                            child: const Center(
                              child: Icon(LucideIcons.chefHat, size: 48, color: AppColors.primary),
                            ),
                          )
                        : Image.asset(
                            (r.fotoBesar ?? r.foto)!,
                            height: 144,
                            width: double.infinity,
                            fit: BoxFit.cover,
                          ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text(r.judul, style: AppText.h1.copyWith(fontSize: 26)),
                  const SizedBox(height: AppSpacing.sm),
                  _barisInfo(),
                  const SizedBox(height: AppSpacing.xl),
                  _judulBagian('Bahan-bahan',
                      Text('Untuk ${r.porsi} porsi', style: AppText.link)),
                  const SizedBox(height: AppSpacing.xs),
                  if (_memuat)
                    const Padding(
                      padding: EdgeInsets.all(AppSpacing.lg),
                      child: Center(child: CircularProgressIndicator()),
                    ),
                  for (var i = 0; i < r.bahan.length; i++) _itemBahan(i),
                  const SizedBox(height: AppSpacing.lg),
                  _judulBagian('Cara membuat',
                      Text('${r.nLangkah} langkah', style: AppText.caption)),
                  const SizedBox(height: AppSpacing.sm),
                  for (var i = 0; i < r.langkah.length && i < 2; i++)
                    Text('${i + 1}. ${r.langkah[i]}', style: AppText.body.copyWith(height: 1.5)),
                  if (r.langkah.length > 2) ...[
                    const SizedBox(height: AppSpacing.sm),
                    GestureDetector(
                      onTap: _mulaiMasak,
                      child: Text('Lanjutkan bersama panduan HiCook →',
                          style: AppText.label),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.lg),
                  _kartuVideo(),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                  AppSpacing.pagePadding, AppSpacing.sm, AppSpacing.pagePadding, AppSpacing.lg),
              child: AppButton(
                label: 'Mulai masak hands-free',
                icon: LucideIcons.mic,
                large: true,
                expand: true,
                onPressed: _mulaiMasak,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _barisInfo() {
    final abu = AppText.caption.copyWith(fontSize: 12);
    return Row(
      spacing: AppSpacing.lg,
      children: [
        Row(
          spacing: AppSpacing.xs,
          children: [
            const Icon(LucideIcons.clock3, size: 12, color: AppColors.muted),
            Text(r.menit != null ? '${r.menit} menit' : '${r.nLangkah} langkah', style: abu),
          ],
        ),
        Text(r.menit != null ? '${r.porsi} porsi' : '${r.nBahan} bahan', style: abu),
        Text(
          r.ratingText,
          style: abu.copyWith(color: AppColors.primaryDark, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }

  Widget _judulBagian(String judul, Widget kanan) {
    return Row(
      children: [
        Expanded(child: Text(judul, style: AppText.h3)),
        kanan,
      ],
    );
  }

  Widget _itemBahan(int i) {
    final siap = _bahanSiap.contains(i);
    return InkWell(
      borderRadius: BorderRadius.circular(AppRadius.sm),
      onTap: () => setState(() => siap ? _bahanSiap.remove(i) : _bahanSiap.add(i)),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: AppSpacing.md),
        child: Row(
          spacing: AppSpacing.lg,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                color: siap ? AppColors.primary : AppColors.surface,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: siap ? AppColors.primary : AppColors.border),
              ),
              child: siap
                  ? const Icon(LucideIcons.check, size: 14, color: AppColors.surface)
                  : null,
            ),
            Expanded(
              child: Text(
                r.bahan[i],
                style: AppText.body.copyWith(
                  color: siap ? AppColors.muted : AppColors.text,
                  decoration: siap ? TextDecoration.lineThrough : null,
                  decorationColor: AppColors.muted,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _kartuVideo() {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.md),
        // buka pencarian YouTube, sama kayak perintah suara "putar video"
        onTap: () async {
          final ok = await bukaVideoResep('resep ${r.judul}');
          if (!ok && mounted) _info('Video gagal dibuka.');
        },
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.sm),
          child: Row(
            spacing: AppSpacing.md,
            children: [
              Container(
                width: 72,
                height: 48,
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                child: const Icon(LucideIcons.squarePlay, size: 22, color: AppColors.primary),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    Text(
                      'Tonton cara masaknya',
                      style: GoogleFonts.poppins(
                          fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.heading),
                    ),
                    Text('YouTube · cari video resepnya', style: AppText.caption),
                  ],
                ),
              ),
              const Padding(
                padding: EdgeInsets.only(right: AppSpacing.sm),
                child: Icon(LucideIcons.arrowUpRight, size: 18, color: AppColors.primary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
