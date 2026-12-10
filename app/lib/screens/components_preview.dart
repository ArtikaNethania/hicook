import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text.dart';
import '../widgets/widgets.dart';

// halaman buat ngecek semua komponen bareng, bukan layar beneran di app
class ComponentsPreview extends StatefulWidget {
  const ComponentsPreview({super.key});

  @override
  State<ComponentsPreview> createState() => _ComponentsPreviewState();
}

class _ComponentsPreviewState extends State<ComponentsPreview> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.pagePadding, vertical: AppSpacing.sm),
          children: [
            Row(
              children: [
                Text('HiCook', style: AppText.brand),
                const SizedBox(width: AppSpacing.xs),
                const Icon(LucideIcons.chefHat, size: 21, color: AppColors.primary),
                const Spacer(),
                AppIconButton(icon: LucideIcons.bell, onPressed: () {}),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            Text('Selamat pagi, Ayu', style: AppText.body.copyWith(color: AppColors.muted)),
            const SizedBox(height: AppSpacing.xs),
            Text('Mau masak apa hari ini?', style: AppText.h1),
            const SizedBox(height: AppSpacing.lg),
            const AppSearchField(),
            const SizedBox(height: AppSpacing.xl),
            Text('Tombol', style: AppText.h3),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                AppButton(label: 'Primary', onPressed: () {}),
                Container(
                  color: AppColors.primary,
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  child: AppButton(
                    label: 'Ketuk untuk bicara',
                    icon: LucideIcons.arrowUpRight,
                    iconAtEnd: true,
                    variant: AppButtonVariant.light,
                    onPressed: () {},
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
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
                    onPressed: () {},
                  ),
                ),
                Expanded(
                  child: AppButton(
                    label: 'Berikutnya',
                    icon: LucideIcons.arrowRight,
                    large: true,
                    expand: true,
                    onPressed: () {},
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xl),
            SectionHeader(title: 'Pilihan buat kamu', actionLabel: 'Lihat semua', onAction: () {}),
            const SizedBox(height: AppSpacing.sm),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppSpacing.sm,
                children: [
                  RecipeCard(
                    title: 'Nasi Goreng Spesial',
                    meta: '20 menit · Mudah',
                    highlight: '★ 4,9  ·  Resep teruji',
                    onTap: () {},
                  ),
                  RecipeCard(
                    title: 'Ayam Kecap Rumahan',
                    meta: '30 menit · Mudah',
                    highlight: '★ 4,9  ·  Resep teruji',
                    onTap: () {},
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: AppBottomNav(
        currentIndex: _tab,
        onTap: (i) => setState(() => _tab = i),
      ),
    );
  }
}
