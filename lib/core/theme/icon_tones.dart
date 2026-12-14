import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Multi-colour icon badge tones (Figma Profile PF1 / Side menu MM1).
///
/// Each tone is a glyph colour for Light and Dark. The tile behind it is a
/// soft pastel of the same hue: 12 % (Light) / 16 % (Dark) of the glyph,
/// pre-blended onto the card surface so it stays opaque and exact in both
/// modes. Read through [fg] / [bg]; both follow [AppColors.dark].
class IconTone {
  const IconTone(this.light, this.dark, [this.lightBg]);
  final Color light, dark;

  /// Optional fixed Light-mode pastel (Tailwind 50 shade). null = 12 % tint.
  /// Dark mode always uses a 16 % tint of [dark].
  final Color? lightBg;

  Color get fg => AppColors.dark ? dark : light;
  Color get bg => !AppColors.dark && lightBg != null
      ? lightBg!
      : Color.alphaBlend(fg.withValues(alpha: AppColors.dark ? 0.16 : 0.12), AppColors.bgCanvas);

  static const terracotta = IconTone(Color(0xFFC2410C), Color(0xFFFF8A65));
  static const red = IconTone(Color(0xFFDC2626), Color(0xFFF87171));
  static const orange = IconTone(Color(0xFFEA580C), Color(0xFFFB923C));
  static const amber = IconTone(Color(0xFFD97706), Color(0xFFFBBF24));
  static const green = IconTone(Color(0xFF16A34A), Color(0xFF4ADE80));
  static const teal = IconTone(Color(0xFF0D9488), Color(0xFF2DD4BF));
  static const sky = IconTone(Color(0xFF0284C7), Color(0xFF38BDF8));
  static const blue = IconTone(Color(0xFF2563EB), Color(0xFF60A5FA));
  static const purple = IconTone(Color(0xFF7C3AED), Color(0xFFA78BFA));

  // ── Profile › ACCOUNT / SUPPORT (Figma PF1): glyph + Tailwind-50 tile ──
  static const staff = IconTone(Color(0xFFC2410C), Color(0xFFFF8A65), Color(0xFFFFF7ED));
  static const notifications = IconTone(Color(0xFF2563EB), Color(0xFF60A5FA), Color(0xFFEFF6FF));
  static const language = IconTone(Color(0xFF059669), Color(0xFF34D399), Color(0xFFECFDF5));
  static const darkMode = IconTone(Color(0xFF7C3AED), Color(0xFFA78BFA), Color(0xFFF5F3FF));
  static const help = IconTone(Color(0xFFDC2626), Color(0xFFF87171), Color(0xFFFEF2F2));
  static const contact = IconTone(Color(0xFF0284C7), Color(0xFF38BDF8), Color(0xFFF0F9FF));
  static const terms = IconTone(Color(0xFF16A34A), Color(0xFF4ADE80), Color(0xFFF0FDF4));

  // ── Terms & privacy (Figma TP1): glyph + Tailwind-50 tile, 16 % tint in Dark ──
  static const tpTerms = IconTone(Color(0xFF2563EB), Color(0xFF60A5FA), Color(0xFFEFF6FF));
  static const tpPrivacy = IconTone(Color(0xFF4F46E5), Color(0xFF818CF8), Color(0xFFEEF2FF));
  static const tpFees = IconTone(Color(0xFFD97706), Color(0xFFFBBF24), Color(0xFFFFFBEB));
  static const tpFood = IconTone(Color(0xFF059669), Color(0xFF34D399), Color(0xFFECFDF5));
  static const tpCommunity = IconTone(Color(0xFF0D9488), Color(0xFF2DD4BF), Color(0xFFF0FDFA));
  static const tpData = IconTone(Color(0xFF0284C7), Color(0xFF38BDF8), Color(0xFFF0F9FF));
  static const tpMarketing = IconTone(Color(0xFFC2410C), Color(0xFFFF8A65), Color(0xFFFFF7ED));
  static const tpClose = IconTone(Color(0xFFDC2626), Color(0xFFF87171), Color(0xFFFEF2F2));
}
