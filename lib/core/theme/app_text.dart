import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

/// Type scale — Brand Guidelines · 03 Typography (3.2 + 3.3).
///
/// Font STACK, not a font swap: Latin letters and numbers are always Inter;
/// Khmer letters come from Kantumruy Pro and Chinese from Noto Sans SC via
/// [fontFamilyFallback]. So mixed text ("Hera Co. Bakery · ហាងនំ", prices,
/// order numbers, store names) keeps the brand Latin font in every language.
/// Khmer gets a taller line height so its stacked vowels/subscripts fit.
abstract final class AppText {
  static bool khmer = false;
  static bool chinese = false;

  /// Bundled asset family (pubspec.yaml) with real 400/500/600/700/800 files.
  static String get _latin => 'Inter';
  static String get _khmer => GoogleFonts.getFont('Kantumruy Pro').fontFamily!;
  static String get _sc => GoogleFonts.getFont('Noto Sans SC').fontFamily!;

  /// Kantumruy is always in the stack (store names / addresses can be Khmer);
  /// the large Chinese font is only loaded when Chinese is selected.
  static List<String> get fallback => [_khmer, if (chinese) _sc];
  static String get family => _latin;

  /// Latin ratio + 0.3, kept between 1.45 and 1.7.
  static double _khmerHeight(double latin) {
    final h = latin + 0.3;
    return h < 1.45 ? 1.45 : (h > 1.7 ? 1.7 : h);
  }

  static TextStyle _s(double size, double line, FontWeight w,
      {double tracking = 0, Color? color}) {
    return TextStyle(
      fontFamily: _latin,
      fontFamilyFallback: fallback,
      fontSize: size,
      height: khmer ? _khmerHeight(line / size) : line / size,
      fontWeight: w,
      letterSpacing: khmer ? 0 : tracking,
      color: color ?? AppColors.textPrimary,
    );
  }

  static TextStyle get display => _s(32, 40, FontWeight.w800, tracking: -0.6);
  static TextStyle get h1 => _s(26, 32, FontWeight.w800, tracking: -0.4);
  static TextStyle get h2 => _s(22, 28, FontWeight.w800, tracking: -0.3);
  static TextStyle get h3 => _s(18, 24, FontWeight.w700, tracking: -0.2);
  static TextStyle get title => _s(16, 22, FontWeight.w700);
  static TextStyle get bodyLarge => _s(15, 22, FontWeight.w400, color: AppColors.textBody);
  static TextStyle get body => _s(14, 20, FontWeight.w400, color: AppColors.textBody);
  static TextStyle get bodyStrong => _s(14, 20, FontWeight.w600);
  static TextStyle get label => _s(13, 18, FontWeight.w600);
  static TextStyle get caption => _s(12, 16, FontWeight.w500, color: AppColors.textSecondary);

  /// 11px floor — nothing smaller (brand rule).
  static TextStyle get overline => _s(11, 14, FontWeight.w700, tracking: 1.4);
  static TextStyle get button => _s(16, 20, FontWeight.w700);
  static TextStyle get price => _s(16, 20, FontWeight.w800, color: AppColors.textLink)
      .copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
}
