import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

// tombol krem kecil (Ulangi, Jeda mic, Kembali ke langkah)
class AppSoftButton extends StatelessWidget {
  const AppSoftButton({super.key, required this.label, required this.icon, required this.onTap});

  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.primarySoft,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.md),
        onTap: onTap,
        child: SizedBox(
          height: 44,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: AppSpacing.sm,
            children: [
              Icon(icon, size: 16, color: AppColors.heading),
              Text(
                label,
                style: GoogleFonts.poppins(
                    fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.heading),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
