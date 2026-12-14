import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

import 'ikon_bookmark.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

enum AppButtonVariant { primary, light, outline }

// tombol umum: primary = merah (Berikutnya), light = putih teks merah (Ketuk untuk bicara),
// outline = putih bergaris (Sebelumnya)
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.ikonIsi = false,
    this.iconAtEnd = false,
    this.variant = AppButtonVariant.primary,
    this.large = false,
    this.expand = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool ikonIsi; // true -> ikon bookmark terisi penuh
  final bool iconAtEnd;
  final AppButtonVariant variant;
  final bool large; // true = tinggi 56, false = tinggi 44
  final bool expand; // true = selebar mungkin

  @override
  Widget build(BuildContext context) {
    final (bg, fg, side) = switch (variant) {
      AppButtonVariant.primary => (AppColors.primary, AppColors.surface, BorderSide.none),
      AppButtonVariant.light => (AppColors.surface, AppColors.primaryDark, BorderSide.none),
      AppButtonVariant.outline =>
        (AppColors.surface, AppColors.heading, const BorderSide(color: AppColors.border)),
    };
    final textStyle = GoogleFonts.poppins(
      fontSize: large ? 15 : 12,
      fontWeight: FontWeight.w700,
      color: fg,
    );
    final iconWidget = icon == null
        ? null
        : ikonIsi
            ? IkonBookmarkIsi(size: large ? 20 : 16, color: fg)
            : Icon(icon, size: large ? 20 : 16, color: fg);

    final children = <Widget>[
      if (iconWidget != null && !iconAtEnd) iconWidget,
      Flexible(
        child: Text(label, style: textStyle, maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
      if (iconWidget != null && iconAtEnd) iconWidget,
    ];

    return SizedBox(
      height: large ? 56 : 44,
      width: expand ? double.infinity : null,
      child: TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          backgroundColor: bg,
          foregroundColor: fg,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(large ? AppRadius.md : AppRadius.sm),
            side: side,
          ),
        ),
        child: Row(
          mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: AppSpacing.sm,
          children: children,
        ),
      ),
    );
  }
}
