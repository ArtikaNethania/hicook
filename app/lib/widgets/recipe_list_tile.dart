import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text.dart';

// kartu resep versi memanjang (foto kiri, teks kanan)
// dipakai di 05 Voice response, bisa juga di 13 Bookmarks (ganti trailing jadi ikon bookmark)
class RecipeListTile extends StatelessWidget {
  const RecipeListTile({
    super.key,
    required this.title,
    this.imageAsset,
    this.meta,
    this.highlight,
    this.trailing,
    this.onTap,
    this.placeholderIcon = LucideIcons.chefHat,
  });

  final String title;
  final String? imageAsset;
  final String? meta; // contoh: '20 menit · 2 porsi'
  final String? highlight; // contoh: '★ 4,9 · Mudah'
  final Widget? trailing; // default panah serong
  final VoidCallback? onTap;
  final IconData placeholderIcon; // ikon kalau resepnya ga punya foto (data server)

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.md),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.sm),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.sm),
                child: SizedBox(width: 88, height: 88, child: _foto()),
              ),
              const SizedBox(width: AppSpacing.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: AppSpacing.xs,
                  children: [
                    Text(title, style: AppText.title, maxLines: 2, overflow: TextOverflow.ellipsis),
                    if (meta != null) Text(meta!, style: AppText.caption),
                    if (highlight != null)
                      Text(highlight!, style: AppText.caption.copyWith(color: AppColors.primaryDark)),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              trailing ??
                  const Padding(
                    padding: EdgeInsets.only(right: AppSpacing.sm),
                    child: Icon(LucideIcons.arrowUpRight, size: 20, color: AppColors.heading),
                  ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _foto() {
    final kosong = Container(
      color: AppColors.primarySoft,
      child: Center(child: Icon(placeholderIcon, color: AppColors.primary, size: 28)),
    );
    if (imageAsset == null) return kosong;
    return Image.asset(imageAsset!, fit: BoxFit.cover, errorBuilder: (_, _, _) => kosong);
  }
}
