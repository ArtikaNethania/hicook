import 'dart:async';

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

// layar 06 Discovery ("Jelajah rasa")
// kalau server nyambung, hasilnya dari GET /resep (11 ribuan resep). kalau ga, dari data contoh
class DiscoveryScreen extends StatefulWidget {
  const DiscoveryScreen({super.key, this.onNavTap});

  final ValueChanged<int>? onNavTap;

  @override
  State<DiscoveryScreen> createState() => _DiscoveryScreenState();
}

class _DiscoveryScreenState extends State<DiscoveryScreen> {
  final _cari = TextEditingController();

  static const _kategori = [
    ('', 'Semua', LucideIcons.utensils),
    ('nasi', 'Nasi', LucideIcons.cookingPot),
    ('ayam', 'Ayam', LucideIcons.drumstick),
    ('sayur', 'Sayur', LucideIcons.salad),
  ];

  String _kategoriAktif = '';
  bool _cepat = true; // ≤ 30 menit
  bool _mudah = false;
  bool _duaPorsi = false;

  List<Resep> _dariServer = [];
  bool _memuat = false;
  Timer? _tunda;

  bool get _online => HiCookService.i.online;

  @override
  void initState() {
    super.initState();
    _cari.addListener(_cariBerubah);
    HiCookService.i.pastikanCek().then((online) {
      // di data server chip pertama artinya "≤ 8 bahan", jadi awalnya dimatiin biar hasilnya ga kesaring
      if (online && mounted) setState(() => _cepat = false);
      _muatServer();
    });
  }

  @override
  void dispose() {
    _tunda?.cancel();
    _cari.dispose();
    super.dispose();
  }

  void _cariBerubah() {
    setState(() {});
    // nunggu orangnya berhenti ngetik dulu baru nanya server
    _tunda?.cancel();
    _tunda = Timer(const Duration(milliseconds: 350), _muatServer);
  }

  Future<void> _muatServer() async {
    if (!_online || !mounted) return;
    // data server ga punya kategori nasi/sayur, jadi dua itu dicari lewat judul
    final kat = _kategoriAktif == 'ayam' ? 'ayam' : '';
    final kata = [if (_kategoriAktif == 'nasi' || _kategoriAktif == 'sayur') _kategoriAktif, _cari.text.trim()];
    setState(() => _memuat = true);
    try {
      final r = await HiCookService.i.cari(
          q: kata.where((k) => k.isNotEmpty).join(' '), kategori: kat, n: 60);
      if (mounted) setState(() => _dariServer = r);
    } catch (_) {
      if (mounted) _info('Gagal ambil resep dari server.');
    } finally {
      if (mounted) setState(() => _memuat = false);
    }
  }

  List<Resep> get _hasil {
    if (_online) {
      // data server ga punya lama masak & tingkat, jadi chip-nya pakai jumlah bahan, langkah, & suka
      return _dariServer.where((r) {
        if (_cepat && r.nBahan > 8) return false;
        if (_mudah && r.nLangkah > 6) return false;
        if (_duaPorsi && (r.loves ?? 0) < 100) return false;
        return true;
      }).toList();
    }
    final q = _cari.text.trim().toLowerCase();
    return resepContoh.where((r) {
      if (_kategoriAktif.isNotEmpty && r.kategori != _kategoriAktif) return false;
      // data server ga punya lama masak, tingkat, & porsi, jadi filter ini cuma buat data contoh
      if (_cepat && (r.menit ?? 0) > 30) return false;
      if (_mudah && r.tingkat != null && r.tingkat != 'Mudah') return false;
      if (_duaPorsi && r.porsi != 2) return false;
      if (q.isNotEmpty && !r.judul.toLowerCase().contains(q)) return false;
      return true;
    }).toList();
  }

  void _info(String teks) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(teks)));
  }

  @override
  Widget build(BuildContext context) {
    final hasil = _hasil;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
              AppSpacing.pagePadding, AppSpacing.sm, AppSpacing.pagePadding, AppSpacing.xl),
          children: [
            Row(
              children: [
                Expanded(child: Text('Jelajah rasa', style: AppText.h1)),
                AppIconButton(
                  icon: LucideIcons.slidersHorizontal,
                  onPressed: () => _info('Filter lengkap segera hadir.'),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            AppSearchField(
              hint: 'Cari resep atau bahan',
              controller: _cari,
              onMicTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const VoiceListeningScreen()),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Row(
              spacing: AppSpacing.sm,
              children: [
                for (final k in _kategori)
                  Expanded(
                    child: _KotakKategori(
                      label: k.$2,
                      icon: k.$3,
                      aktif: _kategoriAktif == k.$1,
                      onTap: () {
                        setState(() => _kategoriAktif = k.$1);
                        _muatServer();
                      },
                    ),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                spacing: AppSpacing.sm,
                children: [
                  _ChipFilter(
                    label: _online ? '≤ 8 bahan' : '≤ 30 menit',
                    icon: LucideIcons.clock3,
                    aktif: _cepat,
                    onTap: () => setState(() => _cepat = !_cepat),
                  ),
                  _ChipFilter(
                    label: _online ? '≤ 6 langkah' : 'Mudah',
                    aktif: _mudah,
                    onTap: () => setState(() => _mudah = !_mudah),
                  ),
                  _ChipFilter(
                    label: _online ? '100+ suka' : '2 porsi',
                    aktif: _duaPorsi,
                    onTap: () => setState(() => _duaPorsi = !_duaPorsi),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Row(
              children: [
                Expanded(child: Text('Inspirasi hari ini', style: AppText.h3)),
                if (_memuat)
                  const SizedBox(
                      width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))
                else
                  Text('${hasil.length}${hasil.length >= 60 ? '+' : ''} resep', style: AppText.link),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            if (hasil.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.xl),
                child: Text(
                  'Belum ada resep yang cocok. Coba ganti filternya ya.',
                  textAlign: TextAlign.center,
                  style: AppText.caption,
                ),
              )
            else
              LayoutBuilder(
                builder: (context, c) {
                  final lebar = (c.maxWidth - AppSpacing.sm) / 2;
                  return Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: [
                      for (final r in hasil)
                        RecipeCard(
                          title: r.judul,
                          imageAsset: r.foto,
                          placeholderIcon: r.ikon,
                          meta: r.meta,
                          highlight: r.sorotan,
                          width: lebar,
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(builder: (_) => RecipeDetailScreen(resep: r)),
                            );
                          },
                        ),
                    ],
                  );
                },
              ),
          ],
        ),
      ),
      bottomNavigationBar: AppBottomNav(currentIndex: 1, onTap: widget.onNavTap ?? (_) {}),
    );
  }
}

class _KotakKategori extends StatelessWidget {
  const _KotakKategori({
    required this.label,
    required this.icon,
    required this.aktif,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool aktif;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: aktif ? AppColors.primarySoft : AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        side: BorderSide(color: aktif ? AppColors.primary : AppColors.border),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.md),
        onTap: onTap,
        child: SizedBox(
          height: 86,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: AppSpacing.sm,
            children: [
              Icon(icon, size: 28, color: AppColors.primary),
              Text(
                label,
                style: GoogleFonts.poppins(
                    fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.heading),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChipFilter extends StatelessWidget {
  const _ChipFilter({required this.label, required this.aktif, required this.onTap, this.icon});

  final String label;
  final IconData? icon;
  final bool aktif;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final warna = aktif ? AppColors.surface : AppColors.heading;
    return Material(
      color: aktif ? AppColors.primary : AppColors.surface,
      shape: StadiumBorder(
        side: BorderSide(color: aktif ? AppColors.primary : AppColors.border),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 6,
            children: [
              if (icon != null) Icon(icon, size: 16, color: warna),
              Text(
                label,
                style: GoogleFonts.poppins(
                    fontSize: 12, fontWeight: FontWeight.w600, color: warna),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
