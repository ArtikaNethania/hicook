import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

// bottom navigation 4 menu: Beranda, Jelajah, Komunitas, Profil
class AppBottomNav extends StatelessWidget {
  const AppBottomNav({super.key, required this.currentIndex, required this.onTap});

  final int currentIndex;
  final ValueChanged<int> onTap;

  static const _items = [
    (LucideIcons.house, 'Beranda'),
    (LucideIcons.compass, 'Jelajah'),
    (LucideIcons.users, 'Komunitas'),
    (LucideIcons.userRound, 'Profil'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.surface,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, 0),
          child: Row(
            spacing: AppSpacing.sm,
            children: [
              for (var i = 0; i < _items.length; i++)
                Expanded(child: _item(i, _items[i].$1, _items[i].$2)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _item(int i, IconData icon, String label) {
    final aktif = i == currentIndex;
    final warna = aktif ? AppColors.primaryDark : AppColors.muted;
    return Material(
      color: aktif ? AppColors.primarySoft : AppColors.surface,
      borderRadius: BorderRadius.circular(AppRadius.sm),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.sm),
        onTap: () => onTap(i),
        child: SizedBox(
          height: 56,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: AppSpacing.xs,
            children: [
              Icon(icon, size: 22, color: warna),
              Text(label,
                  style: GoogleFonts.poppins(
                      fontSize: 10,
                      fontWeight: aktif ? FontWeight.w700 : FontWeight.w500,
                      color: warna)),
            ],
          ),
        ),
      ),
    );
  }
}
