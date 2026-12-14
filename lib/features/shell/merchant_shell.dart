import 'package:flutter/material.dart';

import '../../core/utils/responsive.dart';
import '../../core/i18n/tr.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/common.dart';
import '../../data/merchant_store.dart';
import '../dashboard/dashboard_screen.dart';
import '../orders/orders_screen.dart';
import '../products/menu_screen.dart';
import '../profile/profile_screen.dart';
import '../profile/role_access.dart';
import '../profile/side_menu.dart';
import '../reports/reports_screen.dart';
import '../../data/app_settings.dart';

/// Main app after sign-in: 5 tabs with the floating Merchant tab bar
/// (Figma C/Tab bar (Merchant) · Home / Orders / Menu / Reports / Profile).
class MerchantShell extends StatefulWidget {
  const MerchantShell({super.key, this.initialTab = 0});
  final int initialTab;

  static _MerchantShellState? _current;

  /// True while the tabs are on screen (after sign-in).
  static bool get isActive => _current != null;

  /// Switch tab from anywhere — also from pushed screens and the side menu:
  /// closes the drawer and any pushed routes, then selects [tab].
  static void go(BuildContext context, int tab) {
    final s = _current;
    if (s == null) {
      Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(MaterialPageRoute<void>(builder: (_) => MerchantShell(initialTab: tab)), (_) => false);
      return;
    }
    s._scaffold.currentState?.closeDrawer();
    Navigator.of(s.context, rootNavigator: true).popUntil((r) => r.isFirst);
    s._select(tab);
  }

  /// Back arrow on the Orders / Menu / Reports / Profile tabs (Figma: the
  /// chevron returns to the Dashboard). If the screen was pushed on top of
  /// something (e.g. Menu opened from Profile), it just pops instead.
  static void backToHome(BuildContext context) {
    final nav = Navigator.of(context);
    if (nav.canPop()) {
      nav.pop();
    } else {
      go(context, 0);
    }
  }

  /// Opens the side menu (MM1) over the whole app, tab bar included.
  static void openDrawer() => _current?._scaffold.currentState?.openDrawer();

  @override
  State<MerchantShell> createState() => _MerchantShellState();
}

class _MerchantShellState extends State<MerchantShell> {
  /// A role that can't open the requested tab starts on Home instead.
  late int _tab = RoleAccess.tabPerm(widget.initialTab) == null || RoleAccess.can(RoleAccess.tabPerm(widget.initialTab)!) ? widget.initialTab : 0;

  /// Tabs are built the first time they're opened (then kept alive), so each
  /// shows its skeleton loading on first visit, not hidden in the background.
  late final _visited = <int>{_tab};
  final _scaffold = GlobalKey<ScaffoldState>();

  @override
  void initState() {
    super.initState();
    MerchantShell._current = this;
  }

  @override
  void dispose() {
    if (MerchantShell._current == this) MerchantShell._current = null;
    super.dispose();
  }

  void _select(int i) {
    // Role gate: Staff can't open Menu / Reports; Manager can't open Reports.
    final p = RoleAccess.tabPerm(i);
    if (p != null && !RoleAccess.can(p)) {
      showToast(context, RoleAccess.whoCan(p), icon: Icons.lock_outline_rounded);
      return;
    }
    setState(() {
      _tab = i;
      _visited.add(i);
    });
    AppSettings.instance.saveTab(i); // a reload reopens this tab
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _tab == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _tab != 0) _select(0);
      },
      child: Scaffold(
        key: _scaffold,
        extendBody: true,
        // Side menu lives on the shell so it covers the floating tab bar.
        drawer: const MerchantSideMenu(),
        backgroundColor: AppColors.bgMuted,
        body: IndexedStack(
          index: _tab,
          children: [
            // Only the visible tab animates (timers / tickers).
            for (final (i, w) in const [DashboardScreen(), OrdersScreen(), MenuScreen(), ReportsScreen(), ProfileScreen()].indexed)
              TickerMode(enabled: i == _tab, child: _visited.contains(i) ? w : const SizedBox.shrink()),
          ],
        ),
        bottomNavigationBar: MerchantTabBar(current: _tab, onTap: _select),
      ),
    );
  }
}

/// Floating white pill tab bar, active tab = red icon pill + bold red label.
class MerchantTabBar extends StatelessWidget {
  const MerchantTabBar({super.key, required this.current, required this.onTap});
  final int current;
  final ValueChanged<int> onTap;

  static const _tabs = <(IconData, IconData, String)>[
    (Icons.home_outlined, Icons.home_rounded, 'Home'),
    (Icons.assignment_outlined, Icons.assignment_rounded, 'Orders'),
    (Icons.storefront_outlined, Icons.storefront_rounded, 'Menu'),
    (Icons.trending_up_rounded, Icons.trending_up_rounded, 'Reports'),
    (Icons.person_outline_rounded, Icons.person_rounded, 'Profile'),
  ];

  /// Bottom padding a tab screen's scroll view needs so its last card can
  /// scroll clear of this floating bar (bar + gaps + home indicator + air).
  static double clearance(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    // Inside the shell (extendBody: true) Flutter already reports the bar's
    // real height as bottom padding — just add a little air.
    if (bottom >= 40) return bottom + 16;
    final compact = Responsive.compactHeight(context);
    // Normal ≈ 6 + 8 + 32 + 4 + 14 + 8 = 72; compact (icons only) ≈ 4 + 32 + 4 + 4 = 44.
    final bar = compact ? 44.0 : 72.0;
    final gap = bottom > 8 ? bottom : 8.0;
    return bar + gap + (compact ? 8 : 24);
  }

  @override
  Widget build(BuildContext context) {
    // Landscape / short windows: icon-only bar (labels stay in Semantics)
    // so it covers far less of the content.
    final compact = Responsive.compactHeight(context);
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: EdgeInsets.fromLTRB(14, compact ? 4 : 6, 14, 0),
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 6, vertical: compact ? 4 : 8),
          decoration: BoxDecoration(
            color: AppColors.bgCanvas,
            borderRadius: BorderRadius.circular(32),
            boxShadow: const [BoxShadow(color: Color(0x240F1729), blurRadius: 30, spreadRadius: -6, offset: Offset(0, 10))],
          ),
          child: ListenableBuilder(
            listenable: MerchantStore.instance,
            builder: (context, _) {
              final pending = MerchantStore.instance.pending.length;
              return Row(
                children: [
                  for (final (i, t) in _tabs.indexed)
                    Expanded(
                      child: Semantics(
                        selected: i == current,
                        button: true,
                        label: tr(context, t.$3),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () => onTap(i),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Stack(
                                clipBehavior: Clip.none,
                                children: [
                                  AnimatedContainer(
                                    duration: const Duration(milliseconds: 180),
                                    width: 56,
                                    height: 32,
                                    decoration: BoxDecoration(
                                      color: i == current ? AppColors.tabActive : Colors.transparent,
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                    child: Icon(i == current ? t.$2 : t.$1, size: 22, color: i == current ? AppColors.textLink : AppColors.textSecondary),
                                  ),
                                  if (RoleAccess.tabPerm(i) != null && !RoleAccess.can(RoleAccess.tabPerm(i)!))
                                    Positioned(
                                      right: 10,
                                      top: -2,
                                      child: Icon(Icons.lock_rounded, size: 12, color: AppColors.textDisabled),
                                    ),
                                  if (i == 1 && pending > 0)
                                    Positioned(
                                      right: 6,
                                      top: -4,
                                      child: Container(
                                        constraints: const BoxConstraints(minWidth: 18),
                                        height: 18,
                                        alignment: Alignment.center,
                                        padding: const EdgeInsets.symmetric(horizontal: 4),
                                        decoration: BoxDecoration(
                                          color: AppColors.actionPrimary,
                                          borderRadius: BorderRadius.circular(9),
                                          border: Border.all(color: AppColors.bgCanvas, width: 2),
                                        ),
                                        child: Text('$pending', style: AppText.overline.copyWith(color: Colors.white, letterSpacing: 0, height: 1)),
                                      ),
                                    ),
                                ],
                              ),
                              if (!compact) ...[
                                const SizedBox(height: 4),
                                Text(
                                  tr(context, t.$3),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppText.caption.copyWith(
                                    fontSize: 11,
                                    fontWeight: i == current ? FontWeight.w700 : FontWeight.w500,
                                    color: i == current ? AppColors.textLink : AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
