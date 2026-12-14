import 'package:flutter/material.dart';

/// Red Ant colour tokens — mirrors the Figma "Semantic" variable collection
/// (Brand Guidelines · 02 Colour · 2.7 Semantic tokens). Build with these,
/// never raw hex.
///
/// Every token is a getter that resolves against the Figma Light / Dark
/// modes. [dark] is set from Profile › Dark mode in `main.dart` before the
/// MaterialApp builds; the whole tree is reassembled when it flips, so
/// colours are read fresh at build time. Because they are getters, tokens
/// can't be used in `const` expressions.
abstract final class AppColors {
  /// Figma variable mode: false = Light, true = Dark.
  static bool dark = false;

  // ── Brand / action ─────────────────────────────────────────────
  /// brand/logo · brand/red-600 — logo, brand moments.
  static Color get brandLogo => const Color(0xFFAC2125);

  /// action/primary · brand/orange-800 — e-commerce terracotta, same value
  /// as Customer & Driver. Filled CTAs, badges, active fills. Mode-invariant:
  /// white on it is 5.18:1 in both modes.
  static Color get primary => const Color(0xFFC2410C);

  /// action/primary-pressed · brand/orange-900 — white on it 7.31:1.
  static Color get primaryPressed => const Color(0xFF9A3412);

  /// action/primary-subtle — tinted buttons, tags, selected rows.
  static Color get primarySubtle => dark ? const Color(0xFF2C222D) : const Color(0xFFFFEEE8);

  /// action/on-primary — text/icons on any [primary] fill.
  static Color get onPrimary => const Color(0xFFFFFFFF);

  /// Aliases kept so existing call sites compile.
  static Color get actionPrimary => primary;
  static Color get actionPrimaryPressed => primaryPressed;
  static Color get actionPrimarySubtle => primarySubtle;
  static Color get actionDisabled => dark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0);
  static Color get buttonPrimary => primary;
  static Color get buttonPrimaryPressed => primaryPressed;

  // ── Backgrounds ────────────────────────────────────────────────
  static Color get bgCanvas => dark ? const Color(0xFF0F172A) : const Color(0xFFFFFFFF);
  static Color get bgSubtle => dark ? const Color(0xFF0B1222) : const Color(0xFFF8FAFC);
  static Color get bgMuted => dark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9);
  static Color get bgInverse => dark ? const Color(0xFF1E293B) : const Color(0xFF0F172A);
  /// bg/inverse-raised — cards on the dark dashboard header.
  static Color get bgInverseRaised => dark ? const Color(0xFF3B4A61) : const Color(0xFF1E293B);
  /// bg/emphasis — strongest contrast surface (dark chip / toast in dark mode).
  static Color get bgEmphasis => dark ? const Color(0xFFF1F5F9) : const Color(0xFF0F172A);
  static Color get slate700 => const Color(0xFF334155);
  static Color get slate400 => const Color(0xFF94A3B8);
  static Color get sky300 => const Color(0xFF7DD3FC);
  static Color get green400 => const Color(0xFF50CD89);
  static Color get green900 => const Color(0xFF14532D);
  static Color get red400 => const Color(0xFFF87171);
  static Color get red300 => const Color(0xFFFCA5A5);
  /// accent/violet — payouts.
  static Color get violet => dark ? const Color(0xFFA78BFA) : const Color(0xFF7C3AED);
  static Color get violetBg => dark ? const Color(0xFF2B214D) : const Color(0xFFEDE9FE);
  /// alpha/tab-active.
  static Color get tabActive => dark ? const Color(0x2EFF8A65) : const Color(0x1FC2410C);
  static Color get brandTint => dark ? const Color(0xFF2A1A14) : const Color(0xFFFFF7F3);
  static Color get brandTint2 => primarySubtle;

  // ── Neutral outlined (secondary) button — Figma "Print kitchen ticket" ──
  /// Surface: white / dark card.
  static Color get secondaryBtnBg => dark ? const Color(0xFF1E293B) : const Color(0xFFFFFFFF);

  /// Border: slate-300 / slate-700.
  static Color get secondaryBtnBorder => dark ? const Color(0xFF334155) : const Color(0xFFCBD5E1);

  /// Label: slate-800 / slate-50 (15.1:1 / 13.6:1 on the surface).
  static Color get secondaryBtnText => dark ? const Color(0xFFF8FAFC) : const Color(0xFF1E293B);

  // ── Text ───────────────────────────────────────────────────────
  static Color get textPrimary => dark ? const Color(0xFFF8FAFC) : const Color(0xFF0F172A);
  static Color get textBody => dark ? const Color(0xFFCBD5E1) : const Color(0xFF334155);
  static Color get textSecondary => dark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);

  /// Placeholder only — fails AA (2.56:1) for anything users must read.
  static Color get textDisabled => dark ? const Color(0xFF475569) : const Color(0xFF94A3B8);
  static Color get textOnColor => const Color(0xFFFFFFFF);
  /// text/link — accent text, icons and outlines ON a surface.
  /// #C2410C light / #FF8A65 dark (#C2410C on dark fails: 2.82).
  static Color get textLink => dark ? const Color(0xFFFF8A65) : primary;

  // ── Borders ────────────────────────────────────────────────────
  /// border/default — Figma dark is #1E293B; #243247 keeps cards visible on
  /// both #0F172A and #1E293B.
  static Color get borderDefault => dark ? const Color(0xFF243247) : const Color(0xFFE2E8F0);
  static Color get borderStrong => dark ? const Color(0xFF334155) : const Color(0xFFCBD5E1);

  /// border/control — neutral button outline; 4.71 on white, 3.73 on #0F172A.
  static Color get borderControl => const Color(0xFF64748B);

  // ── Status (strong / tint / text-on-tint 800) ─────────────────
  static Color get success => dark ? const Color(0xFF50CD89) : const Color(0xFF16A34A);
  static Color get successBg => dark ? const Color(0xFF0F2E1F) : const Color(0xFFDCFCE7);
  static Color get successText => dark ? const Color(0xFF86EFAC) : const Color(0xFF166534);
  static Color get warning => dark ? const Color(0xFFFBBF24) : const Color(0xFFD97706);
  static Color get warningBg => dark ? const Color(0xFF35260B) : const Color(0xFFFEF3C7);
  static Color get warningText => dark ? const Color(0xFFFCD34D) : const Color(0xFF92400E);
  static Color get danger => dark ? const Color(0xFFF87171) : const Color(0xFFDC2626);
  static Color get dangerBg => dark ? const Color(0xFF3A1216) : const Color(0xFFFEF2F2);
  static Color get dangerText => dark ? const Color(0xFFFCA5A5) : const Color(0xFF991B1B);
  static Color get info => dark ? const Color(0xFF7DD3FC) : const Color(0xFF0EA5E9);
  static Color get infoBg => dark ? const Color(0xFF0B2A3F) : const Color(0xFFE0F2FE);
  static Color get infoText => dark ? const Color(0xFFBAE6FD) : const Color(0xFF075985);

  static Color get star => const Color(0xFFF59E0B);

  // ── Categories — same pairs as the Customer app's Home tiles ────
  static const catFood = CategoryTone(Color(0xFFFFF1EB), Color(0xFFC2410C), Color(0xFF3A1E14), Color(0xFFFF8A65));
  static const catGrocery = CategoryTone(Color(0xFFEAF6EE), Color(0xFF2E7D32), Color(0xFF12301C), Color(0xFF6FCF8A));
  static const catDrinks = CategoryTone(Color(0xFFEAF2FA), Color(0xFF2563EB), Color(0xFF14243D), Color(0xFF7AA7FF));
  static const catBeauty = CategoryTone(Color(0xFFFCECF3), Color(0xFFC2185B), Color(0xFF3A1428), Color(0xFFF48FB1));
  static const catElectronics = CategoryTone(Color(0xFFF1ECFA), Color(0xFF6D28D9), Color(0xFF251B3D), Color(0xFFB69CFF));
  static const catFashion = CategoryTone(Color(0xFFF7EFE6), Color(0xFFA16207), Color(0xFF33260F), Color(0xFFF2C14E));
  static const catHousehold = CategoryTone(Color(0xFFE8F4F2), Color(0xFF0F766E), Color(0xFF0E2E2B), Color(0xFF4FD1C5));
  static const catMore = CategoryTone(Color(0xFFEEF0F3), Color(0xFF374151), Color(0xFF1F2937), Color(0xFFCBD5E1));

  /// Tone for a category / store-type label. Food-service types (Bakery,
  /// Restaurant) use Food; Café uses Drinks; unknown → [catMore].
  static CategoryTone categoryTone(String label) => switch (label) {
        'Food' || 'Bakery' || 'Restaurant' => catFood,
        'Grocery' => catGrocery,
        'Drinks' || 'Café' => catDrinks,
        'Beauty' => catBeauty,
        'Electronics' => catElectronics,
        'Fashion' => catFashion,
        'Household' => catHousehold,
        _ => catMore,
      };
}

/// Category colour pair: pastel [bg] + saturated [icon] (Light),
/// deep-tinted [bgDark] + bright [iconDark] (Dark). Read through
/// [surface] / [foreground], which follow [AppColors.dark].
class CategoryTone {
  const CategoryTone(this.bg, this.icon, this.bgDark, this.iconDark);
  final Color bg, icon, bgDark, iconDark;

  Color get surface => AppColors.dark ? bgDark : bg;
  Color get foreground => AppColors.dark ? iconDark : icon;
}
