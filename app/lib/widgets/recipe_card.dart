import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text.dart';

// kartu resep di beranda/jelajah/bookmark
class RecipeCard extends StatelessWidget {
  const RecipeCard({
    super.key,
    required this.title,
    this.imageAsset,
    this.meta,
    this.highlight,
    this.width = 168,
    this.onTap,
    this.placeholderIcon = LucideIcons.chefHat,
  });

  final String title;
  final String? imageAsset; // contoh: 'assets/images/nasi_goreng.png'
  final String? meta; // contoh: '20 menit · Mudah'
  final String? highlight; // contoh: '★ 4,9  ·  Resep teruji'
  final double width;
  final VoidCallback? onTap;
  final IconData placeholderIcon; // ikon kalau resepnya ga punya foto (data server)

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.sm),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  child: SizedBox(height: 104, width: double.infinity, child: _foto()),
                ),
                const SizedBox(height: AppSpacing.sm),
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: AppSpacing.xs,
                    children: [
                      Text(title, style: AppText.title, maxLines: 2, overflow: TextOverflow.ellipsis),
                      if (meta != null)
                        Row(
                          spacing: AppSpacing.xs,
                          children: [
                            const Icon(LucideIcons.clock3, size: 12, color: AppColors.muted),
                            Flexible(child: Text(meta!, style: AppText.caption)),
                          ],
                        ),
                      if (highlight != null)
                        Text(highlight!,
                            style: AppText.caption.copyWith(
                                color: AppColors.primaryDark, fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _foto() {
    final kosong = Container(
      color: AppColors.primarySoft,
      child: Center(child: Icon(placeholderIcon, color: AppColors.primary, size: 32)),
    );
    if (imageAsset == null) return kosong;
    return Image.asset(imageAsset!, fit: BoxFit.cover, errorBuilder: (_, _, _) => kosong);
  }
}
