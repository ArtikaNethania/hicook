import 'package:material_ui/material_ui.dart';

import '../theme/app_text.dart';

// judul bagian + tombol kecil di kanan ("Pilihan buat kamu" ... "Lihat semua")
class SectionHeader extends StatelessWidget {
  const SectionHeader({super.key, required this.title, this.actionLabel, this.onAction});

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: Row(
        children: [
          Expanded(child: Text(title, style: AppText.h3)),
          if (actionLabel != null)
            InkWell(
              onTap: onAction,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(actionLabel!, style: AppText.link),
              ),
            ),
        ],
      ),
    );
  }
}
