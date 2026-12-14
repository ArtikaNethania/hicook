import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import 'ikon_bookmark.dart';

// kotak putih 48x48 dengan ikon di tengah (lonceng di beranda, tombol kembali, titik tiga)
class AppIconButton extends StatelessWidget {
  const AppIconButton({super.key, required this.icon, required this.onPressed, this.color, this.isi = false});

  final IconData icon;
  final VoidCallback? onPressed;
  final Color? color;
  final bool isi; // true -> ikon bookmark terisi penuh

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.md),
        onTap: onPressed,
        child: SizedBox(
          width: 48,
          height: 48,
          child: isi
              ? Center(child: IkonBookmarkIsi(size: 24, color: color ?? AppColors.text))
              : Icon(icon, size: 24, color: color ?? AppColors.text),
        ),
      ),
    );
  }
}
