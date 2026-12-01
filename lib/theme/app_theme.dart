import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppColors {
  static const seed = Color(0xFF2F6B5E); // calm green-teal
  static const sand = Color(0xFFF7F3EC);
}

/// The 5 highlight colors offered across both the formatted-text reader and
/// the PDF viewer, so a highlight looks the same regardless of which view
/// the user made it in. Each is used at full opacity as the PDF annotation
/// color (Syncfusion blends it itself) and at [kHighlightTextAlpha] as a
/// text-selection background.
const List<Color> kHighlightColors = [
  Color(0xFFFFD866), // أصفر دافئ
  Color(0xFF8BD3B0), // أخضر
  Color(0xFF8EC5F7), // أزرق فاتح
  Color(0xFFF2A6C6), // وردي
  Color(0xFFCBA6F0), // بنفسجي فاتح
];

const double kHighlightTextAlphaLight = 0.55;
const double kHighlightTextAlphaDark = 0.38;

/// Semantic text colors for the متون reader, so a page of plain body text
/// isn't monotone: honorific phrases (صلى الله عليه وسلم، رضي الله عنه...),
/// quoted hadith/matn text (داخل «»), and footnote/explanation text each
/// get their own hue, distinct from the primary accent used for headings
/// and defined terms.
Color kHonorificColor(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
        ? const Color(0xFFE0B868)
        : const Color(0xFFAD7F23);

Color kQuoteColor(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
        ? const Color(0xFF8FC1E8)
        : const Color(0xFF3E6B99);

Color kFootnoteColor(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
        ? const Color(0xFFCBAE8B)
        : const Color(0xFF8A6D4B);

class AppTheme {
  static TextStyle arabicDhikrStyle(BuildContext context, {double scale = 1.0}) {
    return GoogleFonts.amiri(
      fontSize: 26 * scale,
      height: 1.9,
      fontWeight: FontWeight.w500,
      color: Theme.of(context).colorScheme.onSurface,
    );
  }

  static ThemeData light() {
    final base = ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: AppColors.seed, brightness: Brightness.light),
      useMaterial3: true,
      scaffoldBackgroundColor: AppColors.sand,
    );
    return base.copyWith(
      textTheme: GoogleFonts.tajawalTextTheme(base.textTheme),
      appBarTheme: const AppBarTheme(centerTitle: true, elevation: 0),
    );
  }

  static ThemeData dark() {
    final base = ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: AppColors.seed, brightness: Brightness.dark),
      useMaterial3: true,
    );
    return base.copyWith(
      textTheme: GoogleFonts.tajawalTextTheme(base.textTheme),
      appBarTheme: const AppBarTheme(centerTitle: true, elevation: 0),
    );
  }
}
