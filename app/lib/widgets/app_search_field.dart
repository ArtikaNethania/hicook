import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text.dart';

// kotak cari dengan tombol mic di kanan
class AppSearchField extends StatelessWidget {
  const AppSearchField({
    super.key,
    this.hint = 'Mau masak apa hari ini?',
    this.controller,
    this.onSubmitted,
    this.onMicTap,
  });

  final String hint;
  final TextEditingController? controller;
  final ValueChanged<String>? onSubmitted;
  final VoidCallback? onMicTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 56,
      padding: const EdgeInsets.only(left: AppSpacing.lg, right: AppSpacing.xs),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          const Icon(LucideIcons.search, size: 20, color: AppColors.muted),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: TextField(
              controller: controller,
              onSubmitted: onSubmitted,
              style: AppText.body,
              decoration: InputDecoration(
                hintText: hint,
                hintStyle: AppText.body.copyWith(color: AppColors.muted),
                border: InputBorder.none,
                isDense: true,
              ),
            ),
          ),
          IconButton(
            onPressed: onMicTap,
            icon: const Icon(LucideIcons.mic, size: 20, color: AppColors.primary),
          ),
        ],
      ),
    );
  }
}
