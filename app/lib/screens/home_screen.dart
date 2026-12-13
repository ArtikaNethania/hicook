import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../data/dummy/sample_recipes.dart';
import '../services/hicook_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text.dart';
import '../widgets/widgets.dart';
import 'recipe_detail_screen.dart';
import 'voice_listening_screen.dart';

// layar 03 Beranda
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.nama = 'Ayu', this.onNavTap});

  final String nama;
  final ValueChanged<int>? onNavTap; // pindah tab, diatur di MainShell

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _scroll = ScrollController();
  List<Resep> _resep = resepContoh; // diganti rekomendasi server kalau nyambung
  int _halaman = 0; // buat titik-titik di bawah carousel

  static const _lebarKartu = 168.0;
  static const _jarakKartu = 8.0;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_updateTitik);
    _muat();
  }

  Future<void> _muat() async {
    await HiCookService.i.pastikanCek();
    if (!HiCookService.i.online) return;
    final r = await HiCookService.i.rekomendasi(n: 6);
    // resep pilihan (yang ada fotonya) tetap di depan, habis itu resep populer dari server
    if (mounted) setState(() => _resep = [...resepContoh, ...r]);
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _updateTitik() {
    final pos = _scroll.position;
    if (pos.maxScrollExtent <= 0) return;
    // 3 titik: awal, tengah, akhir
    final persen = pos.pixels / pos.maxScrollExtent;
    final baru = persen < 0.33 ? 0 : (persen < 0.9 ? 1 : 2);
    if (baru != _halaman) setState(() => _halaman = baru);
  }

  String get _sapaan {
    final jam = DateTime.now().hour;
    if (jam < 11) return 'Selamat pagi';
    if (jam < 15) return 'Selamat siang';
    if (jam < 18) return 'Selamat sore';
    return 'Selamat malam';
  }

  void _bukaMendengarkan() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const VoiceListeningScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.only(top: AppSpacing.sm, bottom: AppSpacing.xl),
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.pagePadding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _header(),
                  const SizedBox(height: AppSpacing.xl),
                  Text('$_sapaan, ${widget.nama}',
                      style: AppText.body.copyWith(color: AppColors.muted)),
                  const SizedBox(height: AppSpacing.xs),
                  Text('Mau masak apa hari ini?', style: AppText.h1),
                  const SizedBox(height: AppSpacing.lg),
                  AppSearchField(onMicTap: _bukaMendengarkan),
                  const SizedBox(height: AppSpacing.lg),
                  _KartuAsisten(onTap: _bukaMendengarkan),
                  const SizedBox(height: AppSpacing.lg),
                  SectionHeader(
                    title: 'Pilihan buat kamu',
                    actionLabel: 'Lihat semua',
                    onAction: () => widget.onNavTap?.call(1),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                ],
              ),
            ),
            _carousel(),
            const SizedBox(height: AppSpacing.md),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.pagePadding),
              child: Row(
                children: [
                  for (var i = 0; i < 3; i++) _titik(i == _halaman),
                  const Spacer(),
                  Text('Geser untuk ide lainnya', style: AppText.caption),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: AppBottomNav(currentIndex: 0, onTap: widget.onNavTap ?? (_) {}),
    );
  }

  Widget _header() {
    return Row(
      children: [
        Text('HiCook', style: AppText.brand),
        const SizedBox(width: AppSpacing.xs),
        const Icon(LucideIcons.chefHat, size: 21, color: AppColors.primary),
        const Spacer(),
        AppIconButton(icon: LucideIcons.bell, onPressed: () {}),
      ],
    );
  }

  Widget _carousel() {
    return SizedBox(
      height: 228,
      child: ListView.separated(
        controller: _scroll,
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.pagePadding),
        itemCount: _resep.length,
        separatorBuilder: (_, _) => const SizedBox(width: _jarakKartu),
        itemBuilder: (context, i) {
          final r = _resep[i];
          return RecipeCard(
            title: r.judul,
            imageAsset: r.foto,
            placeholderIcon: r.ikon,
            meta: r.meta,
            highlight: r.sorotan,
            width: _lebarKartu,
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => RecipeDetailScreen(resep: r)),
              );
            },
          );
        },
      ),
    );
  }

  Widget _titik(bool aktif) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      margin: const EdgeInsets.only(right: AppSpacing.xs),
      width: aktif ? 20 : 4,
      height: 4,
      decoration: BoxDecoration(
        color: aktif ? AppColors.primary : AppColors.border,
        borderRadius: BorderRadius.circular(2),
      ),
    );
  }
}

// kartu merah "Panggil HiCook" dengan maskot chef di kanan
class _KartuAsisten extends StatelessWidget {
  const _KartuAsisten({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  spacing: AppSpacing.sm,
                  children: [
                    const Icon(LucideIcons.mic, size: 20, color: AppColors.surface),
                    Flexible(
                      child: Text(
                        'Panggil HiCook',
                        style: GoogleFonts.fredoka(
                            fontSize: 20, fontWeight: FontWeight.w600, color: AppColors.surface),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Ide menu? Tinggal bilang.\nAku siap bantu masak!',
                  style: AppText.bodySmall.copyWith(color: AppColors.surface),
                ),
                const SizedBox(height: AppSpacing.lg),
                AppButton(
                  label: 'Ketuk untuk bicara',
                  icon: LucideIcons.arrowUpRight,
                  iconAtEnd: true,
                  variant: AppButtonVariant.light,
                  onPressed: onTap,
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.md),
            child: Image.asset(
              'assets/images/chef.png',
              width: 104,
              height: 128,
              fit: BoxFit.cover,
            ),
          ),
        ],
      ),
    );
  }
}
