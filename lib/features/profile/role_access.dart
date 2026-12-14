import 'package:flutter/material.dart';

import '../../core/i18n/tr.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/common.dart';
import 'profile_state.dart';

/// What a team role may open (same matrix as Staff & roles › "What each role
/// can do"): Staff = orders only · Manager = + menu & stock, promotions ·
/// Owner = everything (reports & payouts, bank account & staff, branches).
enum Perm { orders, menu, promotions, reports, bank, staff }

abstract final class RoleAccess {
  static StaffRole get role => ProfileState.instance.currentRole;
  static bool get isOwner => role == StaffRole.owner;

  static bool can(Perm p) => switch (role) {
        StaffRole.owner => true,
        StaffRole.manager => p == Perm.orders || p == Perm.menu || p == Perm.promotions,
        StaffRole.staff => p == Perm.orders,
      };

  /// Who may open [p] — for the "locked" message.
  static String whoCan(Perm p) => switch (p) {
        Perm.orders => 'Everyone on the team can open this',
        Perm.menu || Perm.promotions => 'Only managers and the owner can open this',
        _ => 'Only the store owner can open this',
      };

  /// Runs [action] if the signed-in role may open [p]; otherwise explains why
  /// not. Returns whether it ran.
  static bool guard(BuildContext context, Perm? p, VoidCallback action) {
    if (p == null || can(p)) {
      action();
      return true;
    }
    showToast(context, whoCan(p), icon: Icons.lock_outline_rounded);
    return false;
  }

  /// Trailing lock for rows the role can't open (null = open).
  static Widget? lockFor(Perm? p, {double size = 16}) =>
      p == null || can(p) ? null : Icon(Icons.lock_outline_rounded, size: size, color: AppColors.textDisabled);

  /// Shell tabs: 0 Home · 1 Orders · 2 Menu · 3 Reports · 4 Profile.
  static Perm? tabPerm(int tab) => switch (tab) {
        2 => Perm.menu,
        3 => Perm.reports,
        _ => null,
      };

  /// "Staff · Vanna Nhem" banner text, or null for the owner.
  static String? banner(BuildContext context) {
    if (isOwner) return null;
    final name = ProfileState.instance.memberName;
    final r = tr(context, role.name1);
    return name == null ? r : '$r · $name';
  }
}
