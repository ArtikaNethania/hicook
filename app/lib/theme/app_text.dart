import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

// font di Figma: Nunito (logo), Fredoka (judul), Poppins (isi)
class AppText {
  AppText._();

  static TextStyle get brand => GoogleFonts.nunito(
      fontSize: 28, fontWeight: FontWeight.w900, color: AppColors.primary);

  static TextStyle get h1 => GoogleFonts.fredoka(
      fontSize: 24, fontWeight: FontWeight.w600, height: 1.15, color: AppColors.heading);

  static TextStyle get h2 => GoogleFonts.fredoka(
      fontSize: 22, fontWeight: FontWeight.w600, color: AppColors.heading);

  static TextStyle get h3 => GoogleFonts.fredoka(
      fontSize: 20, fontWeight: FontWeight.w600, color: AppColors.heading);

  static TextStyle get title => GoogleFonts.poppins(
      fontSize: 15, fontWeight: FontWeight.w700, height: 1.2, color: AppColors.heading);

  static TextStyle get body => GoogleFonts.poppins(
      fontSize: 13, fontWeight: FontWeight.w400, color: AppColors.text);

  static TextStyle get bodySmall => GoogleFonts.poppins(
      fontSize: 12, fontWeight: FontWeight.w400, height: 1.5, color: AppColors.text);

  static TextStyle get label => GoogleFonts.poppins(
      fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.primaryDark);

  static TextStyle get link => GoogleFonts.poppins(
      fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.primaryDark);

  static TextStyle get caption => GoogleFonts.poppins(
      fontSize: 11, fontWeight: FontWeight.w400, color: AppColors.muted);

  static TextStyle get tiny => GoogleFonts.poppins(
      fontSize: 10, fontWeight: FontWeight.w400, color: AppColors.muted);
}
