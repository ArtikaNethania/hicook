# Tema dan komponen bareng HiCook

Semua warna, font, ukuran, dan jarak diambil dari Figma.

- `app_colors.dart`  : warna (AppColors.primary, AppColors.heading, dll)
- `app_text.dart`    : gaya teks (AppText.h1, AppText.body, AppText.caption, dll)
- `app_spacing.dart` : jarak (AppSpacing) dan sudut (AppRadius)
- `app_theme.dart`   : ThemeData yang dipakai di main.dart

Komponen ada di `lib/widgets/`, import cukup `import '../widgets/widgets.dart';`

| Komponen | Dipakai di |
| --- | --- |
| AppButton | Ketuk untuk bicara, Berikutnya, Sebelumnya, Mulai timer, dll |
| AppIconButton | lonceng, tombol kembali, titik tiga |
| AppSearchField | kotak cari di Beranda dan Jelajah |
| SectionHeader | "Pilihan buat kamu ... Lihat semua" |
| RecipeCard | kartu resep di Beranda, Jelajah, Bookmark |
| AppBottomNav | bottom nav Beranda/Jelajah/Komunitas/Profil |

Ikon pakai Lucide (`LucideIcons.namaIkon`), sama dengan ikon di Figma.
Daftar nama ikon: https://lucide.dev/icons
