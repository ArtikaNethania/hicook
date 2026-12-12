import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text.dart';
import '../widgets/widgets.dart';
import 'home_screen.dart';
import 'login_screen.dart';

// Layar 01: Onboarding
//
// "Mulai masak" membuka Beranda, "Masuk" membuka Login secara bawaan.
// Ganti lewat callback kalau nanti navigasi diatur di satu tempat.
class OnboardingScreen extends StatelessWidget {
  const OnboardingScreen({super.key, this.onMulai, this.onDaftar, this.onMasuk});

  final VoidCallback? onMulai;
  final VoidCallback? onDaftar;
  final VoidCallback? onMasuk;

  static const _keunggulan = ['Resep teruji', 'Bebas genggam', 'Komunitas'];

  void _info(BuildContext context, String teks) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(teks)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
              AppSpacing.pagePadding, AppSpacing.lg, AppSpacing.pagePadding, AppSpacing.xl),
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: AppSpacing.xs,
              children: [
                Text('HiCook', style: AppText.brand),
                const Icon(LucideIcons.chefHat, size: 24, color: AppColors.primary),
              ],
            ),
            const SizedBox(height: AppSpacing.xl),
            Stack(
              clipBehavior: Clip.none,
              children: [
                Center(
                  child: Image.asset(
                    'assets/images/chef.png',
                    height: 260,
                    errorBuilder: (_, _, _) => const SizedBox(
                      height: 260,
                      child: Icon(LucideIcons.chefHat, size: 96, color: AppColors.primary),
                    ),
                  ),
                ),
                Positioned(
                  top: AppSpacing.sm,
                  left: 0,
                  child: Transform.rotate(
                    angle: -0.08,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md, vertical: AppSpacing.sm),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Text('Hai, aku HiCook!', style: AppText.label),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xl),
            Text('Teman masak,\nsetiap hari.',
                textAlign: TextAlign.center, style: AppText.h1.copyWith(fontSize: 30)),
            const SizedBox(height: AppSpacing.md),
            Text('Cari ide lezat, masak pakai suara,\ndan berbagi cerita dari dapurmu.',
                textAlign: TextAlign.center,
                style: AppText.body.copyWith(color: AppColors.muted)),
            const SizedBox(height: AppSpacing.lg),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: AppSpacing.md,
              runSpacing: AppSpacing.xs,
              children: [
                for (final k in _keunggulan)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: AppSpacing.xs,
                    children: [
                      const Icon(LucideIcons.check, size: 14, color: AppColors.primary),
                      Text(k, style: AppText.caption),
                    ],
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.xl),
            AppButton(
              label: 'Mulai masak',
              icon: LucideIcons.arrowRight,
              expand: true,
              onPressed: onMulai ??
                  () => Navigator.of(context).pushReplacement(
                      MaterialPageRoute(builder: (_) => const HomeScreen())),
            ),
            const SizedBox(height: AppSpacing.md),
            AppButton(
              label: 'Daftar akun gratis',
              icon: LucideIcons.userPlus,
              variant: AppButtonVariant.outline,
              expand: true,
              onPressed: onDaftar ?? () => _info(context, 'Pendaftaran segera hadir.'),
            ),
            const SizedBox(height: AppSpacing.lg),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('Sudah punya akun? ', style: AppText.caption),
                GestureDetector(
                  onTap: onMasuk ??
                      () => Navigator.of(context)
                          .push(MaterialPageRoute(builder: (_) => const LoginScreen())),
                  child: Text('Masuk', style: AppText.link),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
