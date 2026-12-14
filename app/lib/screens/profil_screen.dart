import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../data/dummy/dummy_profil.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text.dart';
import '../widgets/widgets.dart';
import '../services/hicook_service.dart';
import 'bookmark_screen.dart';
import 'pengaturan_screen.dart';

// Layar 14: Profil ("Dapurku")
//
// Data diisi lewat [profil]. Kalau tidak diisi, dipakai data dummy.
// Tombol pengaturan dan "Resep tersimpan" membuka layar buatan Kezia secara bawaan;
// ganti lewat callback kalau nanti navigasi diatur di satu tempat.
class ProfilScreen extends StatelessWidget {
  const ProfilScreen({
    super.key,
    this.profil = dummyProfil,
    this.onPengaturan,
    this.onResepTersimpan,
    this.onNavTap,
  });

  final Map<String, dynamic> profil;
  final VoidCallback? onPengaturan;
  final VoidCallback? onResepTersimpan;
  final ValueChanged<int>? onNavTap;

  void _buka(BuildContext context, Widget layar) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => layar));
  }

  void _info(BuildContext context, String teks) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(teks)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
              AppSpacing.pagePadding, AppSpacing.sm, AppSpacing.pagePadding, AppSpacing.xl),
          children: [
            Row(
              children: [
                Expanded(child: Text('Dapurku', style: AppText.h2)),
                AppIconButton(
                  icon: LucideIcons.settings,
                  onPressed: onPengaturan ?? () => _buka(context, const PengaturanScreen()),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xl),
            Center(
              child: Container(
                width: 88,
                height: 88,
                alignment: Alignment.center,
                decoration: const BoxDecoration(color: AppColors.primarySoft, shape: BoxShape.circle),
                child: Text(profil['inisial'] as String,
                    style: AppText.h2.copyWith(color: AppColors.primary)),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(profil['nama'] as String, textAlign: TextAlign.center, style: AppText.h2),
            const SizedBox(height: AppSpacing.xs),
            Text('${profil['username']} · ${profil['bio']}',
                textAlign: TextAlign.center, style: AppText.caption),
            const SizedBox(height: AppSpacing.lg),
            _statistik(),
            const SizedBox(height: AppSpacing.md),
            AppButton(
              label: 'Edit profil',
              icon: LucideIcons.pencil,
              variant: AppButtonVariant.outline,
              expand: true,
              onPressed: () => _info(context, 'Edit profil segera hadir.'),
            ),
            const SizedBox(height: AppSpacing.lg),
            _lencana(),
            const SizedBox(height: AppSpacing.lg),
            _menu(context),
          ],
        ),
      ),
      bottomNavigationBar: AppBottomNav(currentIndex: 3, onTap: onNavTap ?? (_) {}),
    );
  }

  Widget _statistik() {
    Widget isi(String angka, String label) => Column(
          spacing: AppSpacing.xs,
          children: [
            Text(angka, style: AppText.h2.copyWith(color: AppColors.primary)),
            Text(label, style: AppText.caption),
          ],
        );
    Widget kolom(String angka, String label) => Expanded(child: isi(angka, label));
    return Container(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          kolom('${profil['kali_masak']}', 'Kali masak'),
          kolom('${profil['resep_dibagi']}', 'Resep dibagi'),
          Expanded(
            child: ValueListenableBuilder<int?>(
              valueListenable: HiCookService.i.jumlahTersimpan,
              builder: (_, n, __) => isi('${n ?? profil['tersimpan']}', 'Tersimpan'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _lencana() {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.primarySoft,
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Row(
        spacing: AppSpacing.md,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: const BoxDecoration(color: AppColors.surface, shape: BoxShape.circle),
            child: const Icon(LucideIcons.award, size: 24, color: AppColors.primary),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(profil['lencana'] as String, style: AppText.title),
                Text('${profil['kali_masak']} masakan selesai. Dapurmu makin seru!',
                    style: AppText.caption),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _menu(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          _baris(LucideIcons.bookOpen, 'Resep saya', '${profil['resep_saya']} resep',
              () => _info(context, 'Daftar resep saya segera hadir.')),
          const Divider(height: 1),
          ValueListenableBuilder<int?>(
            valueListenable: HiCookService.i.jumlahTersimpan,
            builder: (_, n, __) => _baris(LucideIcons.bookmark, 'Resep tersimpan', '${n ?? profil['tersimpan']} resep',
                onResepTersimpan ?? () => _buka(context, const BookmarkScreen())),
          ),
          const Divider(height: 1),
          _baris(LucideIcons.history, 'Riwayat memasak', '${profil['riwayat']} masakan',
              () => _info(context, 'Riwayat memasak segera hadir.')),
        ],
      ),
    );
  }

  Widget _baris(IconData ikon, String judul, String jumlah, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.lg),
        child: Row(
          spacing: AppSpacing.md,
          children: [
            Icon(ikon, size: 20, color: AppColors.primary),
            Expanded(child: Text(judul, style: AppText.title)),
            Text(jumlah, style: AppText.caption),
            const Icon(LucideIcons.chevronRight, size: 18, color: AppColors.muted),
          ],
        ),
      ),
    );
  }
}
