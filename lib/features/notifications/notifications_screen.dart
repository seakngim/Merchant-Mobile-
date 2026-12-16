import 'package:flutter/material.dart';

import '../../core/i18n/tr.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/skeleton.dart';
import '../../data/merchant_store.dart';
import '../../data/mock_data.dart';
import '../../data/models.dart';
import 'notification_detail_screen.dart';

export 'notification_detail_screen.dart' show NotificationDetailScreen;

/// Icon + colours per notice kind (Figma "Notification item": override per type).
(IconData, Color, Color) noticeStyle(NoticeKind k) => switch (k) {
      NoticeKind.order => (Icons.inventory_2_outlined, AppColors.success, AppColors.successBg),
      NoticeKind.stock => (Icons.warning_amber_rounded, AppColors.warning, AppColors.warningBg),
      NoticeKind.payment => (Icons.account_balance_wallet_outlined, AppColors.violet, AppColors.violetBg),
      NoticeKind.review => (Icons.star_outline_rounded, AppColors.star, AppColors.warningBg),
      NoticeKind.store => (Icons.storefront_outlined, AppColors.info, AppColors.infoBg),
    };

/// Localised title for a mock notice (ids, names and prices stay as-is).
String noticeTitle(BuildContext context, MerchantNotice n) {
  final store = MerchantStore.instance;
  switch (n.kind) {
    case NoticeKind.order:
      final id = n.orderId ?? '';
      if (n.title.startsWith('New order')) return trn(context, 'New order {id}', {'id': id});
      if (n.title.endsWith('delivered')) return trn(context, 'Order {id} delivered', {'id': id});
      return tr(context, n.title);
    case NoticeKind.stock:
      final p = n.productId == null ? null : store.product(n.productId!);
      if (p == null) return tr(context, n.title);
      if (p.soldOut) return trn(context, '{p} is sold out', {'p': p.name});
      if (!p.lowStock) return trn(context, '{p} was restocked', {'p': p.name});
      return trn(context, '{p} is running low', {'p': p.name});
    case NoticeKind.payment:
      final m = RegExp(r'\$[\d,]+\.\d\d').firstMatch(n.title);
      return m == null ? tr(context, n.title) : trn(context, 'Payout sent {m}', {'m': m.group(0)!});
    case NoticeKind.review:
    case NoticeKind.store:
      return tr(context, n.title);
  }
}

/// Localised, live body text for a notice.
String noticeBody(BuildContext context, MerchantNotice n) {
  final store = MerchantStore.instance;
  switch (n.kind) {
    case NoticeKind.order:
      final o = n.orderId == null ? null : store.order(n.orderId!);
      if (o != null && o.status == OrderStatus.pending) {
        return trn(context, '{b} — accept within {t}', {'b': '${o.summary} · ${money(o.total)}', 't': mmss(o.acceptWithin)});
      }
      if (n.body.startsWith('Rider ')) return '${tr(context, 'Rider')} ${n.body.substring(6)}';
      return n.body;
    case NoticeKind.stock:
      final p = n.productId == null ? null : store.product(n.productId!);
      if (p == null) return tr(context, n.body);
      if (p.soldOut) return tr(context, 'Hidden from your menu until tomorrow 06:00');
      return trn(context, '{n} left. Mark it sold out or restock before the lunch rush.', {'n': p.stock});
    case NoticeKind.payment:
      return trn(context, 'To {acct} · for {range}. Arrives within 1 working day.', {'acct': Mock.payoutAccount, 'range': '14–20 Sep'});
    case NoticeKind.review:
      return n.body;
    case NoticeKind.store:
      return tr(context, n.body);
  }
}

/// Short action chip shown on actionable notices ("View order", "Update stock").
String? noticeAction(MerchantNotice n) {
  final store = MerchantStore.instance;
  switch (n.kind) {
    case NoticeKind.order:
      final o = n.orderId == null ? null : store.order(n.orderId!);
      return o != null && o.status == OrderStatus.pending ? 'View order' : null;
    case NoticeKind.stock:
      final p = n.productId == null ? null : store.product(n.productId!);
      return p != null && (p.lowStock || p.soldOut) ? 'Update stock' : null;
    case NoticeKind.review:
      return 'Reply';
    case NoticeKind.payment:
    case NoticeKind.store:
      return null;
  }
}

/// "now", "25m", "1h" → Today · "1d" → Yesterday · else Earlier.
int _section(String time) {
  if (time == 'now' || time.endsWith('m') || time.endsWith('h') || time.contains(':')) return 0;
  if (time == '1d') return 1;
  return 2;
}

String _timeLabel(BuildContext context, String t) => switch (t) {
      'now' => tr(context, 'now'),
      _ when t.endsWith('m') && int.tryParse(t.substring(0, t.length - 1)) != null => trn(context, '{n}m', {'n': t.substring(0, t.length - 1)}),
      _ when t.endsWith('h') && int.tryParse(t.substring(0, t.length - 1)) != null => trn(context, '{n}h', {'n': t.substring(0, t.length - 1)}),
      _ when t.endsWith('d') && int.tryParse(t.substring(0, t.length - 1)) != null => trn(context, '{n}d', {'n': t.substring(0, t.length - 1)}),
      _ => t,
    };

/// MD2 · Notifications (filters: All / Orders / Payments / Store).
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  int _filter = 0;
  static const _filters = ['All', 'Orders', 'Payments', 'Store'];

  bool _inFilter(MerchantNotice n, int f) => switch (f) {
        1 => n.kind == NoticeKind.order,
        2 => n.kind == NoticeKind.payment,
        3 => n.kind == NoticeKind.stock || n.kind == NoticeKind.store || n.kind == NoticeKind.review,
        _ => true,
      };

  void _open(MerchantNotice n) {
    MerchantStore.instance.markRead(n.id);
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => NotificationDetailScreen(noticeId: n.id)));
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: MerchantStore.instance,
        builder: (context, _) {
          final store = MerchantStore.instance;
          final all = store.notices;
          final unread = [for (var f = 0; f < 4; f++) all.where((n) => n.unread && _inFilter(n, f)).length];
          final list = all.where((n) => _inFilter(n, _filter)).toList();
          const sections = ['Today', 'Yesterday', 'Earlier'];
          return Scaffold(
            backgroundColor: AppColors.bgMuted,
            appBar: MerchantBar(
              'Notifications',
              actions: [
                TextButton.icon(
                  onPressed: store.unreadCount == 0
                      ? null
                      : () {
                          store.markAllRead();
                          showToast(context, 'All notifications marked as read');
                        },
                  icon: const Icon(Icons.done_all_rounded, size: 16),
                  label: Text(tr(context, 'Mark all read'), style: AppText.label.copyWith(color: store.unreadCount == 0 ? AppColors.textDisabled : AppColors.textLink)),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.textLink,
                    disabledForegroundColor: AppColors.textDisabled,
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                  ),
                ),
              ],
              bottom: PreferredSize(
                preferredSize: const Size.fromHeight(52),
                child: SizedBox(
                  height: 52,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
                    itemCount: _filters.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 6),
                    itemBuilder: (context, i) => _FilterPill(
                      label: _filters[i],
                      count: unread[i],
                      selected: i == _filter,
                      onTap: () => setState(() => _filter = i),
                    ),
                  ),
                ),
              ),
            ),
            body: LoadingGate(
              id: 'notifications',
              skeleton: const ListSkeleton(rows: 7),
              child: list.isEmpty
                ? const Center(
                    child: EmptyState(icon: Icons.notifications_none_rounded, title: 'You’re all caught up', body: 'No notifications here yet.'),
                  )
                : ListView(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
                    children: [
                      for (var s = 0; s < 3; s++)
                        if (list.any((n) => _section(n.time) == s)) ...[
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Text(tr(context, sections[s]).toUpperCase(),
                                style: AppText.caption.copyWith(fontWeight: FontWeight.w700, letterSpacing: 1)),
                          ),
                          for (final n in list.where((n) => _section(n.time) == s))
                            Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: NoticeTile(notice: n, onTap: () => _open(n)),
                            ),
                        ],
                    ],
                  ),
            ),
          );
        },
      );
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({required this.label, required this.count, required this.selected, required this.onTap});
  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: selected ? AppColors.bgInverse : AppColors.bgMuted,
        shape: const StadiumBorder(),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Text(tr(context, label), style: AppText.label.copyWith(color: selected ? Colors.white : AppColors.textBody)),
              if (count > 0) ...[
                const SizedBox(width: 5),
                Container(
                  constraints: const BoxConstraints(minWidth: 18),
                  height: 18,
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: AppColors.actionPrimary, borderRadius: BorderRadius.circular(9)),
                  child: Text('$count', style: AppText.overline.copyWith(color: Colors.white, letterSpacing: 0, height: 1)),
                ),
              ],
            ]),
          ),
        ),
      );
}

/// Figma "Notification item". No unread dot: unread rows read as unread by
/// surface + weight — canvas card with a soft shadow, bold primary title and
/// a darker timestamp; read rows sit on bg/subtle with a regular-weight
/// title and muted time.
class NoticeTile extends StatelessWidget {
  const NoticeTile({super.key, required this.notice, required this.onTap});
  final MerchantNotice notice;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final n = notice;
    final (icon, fg, bg) = noticeStyle(n.kind);
    final action = noticeAction(n);
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        boxShadow: n.unread ? const [BoxShadow(color: Color(0x0A0F1729), blurRadius: 4, offset: Offset(0, 2))] : null,
      ),
      child: AppCard(
        radius: 16,
        color: n.unread ? AppColors.bgCanvas : AppColors.bgSubtle,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        onTap: onTap,
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          IconTile(icon, fg: fg, bg: bg, size: 40, radius: 12, iconSize: 19),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(
                  child: Text(noticeTitle(context, n),
                      style: AppText.bodyStrong.copyWith(
                          fontWeight: n.unread ? FontWeight.w700 : FontWeight.w500,
                          color: n.unread ? AppColors.textPrimary : AppColors.textBody)),
                ),
                const SizedBox(width: 8),
                Text(_timeLabel(context, n.time),
                    style: AppText.caption.copyWith(
                        fontSize: 11,
                        fontWeight: n.unread ? FontWeight.w600 : FontWeight.w400,
                        color: n.unread ? AppColors.textSecondary : AppColors.textDisabled)),
              ]),
              const SizedBox(height: 3),
              Text(noticeBody(context, n), style: AppText.label.copyWith(color: AppColors.textSecondary, fontWeight: FontWeight.w400)),
              if (action != null) ...[
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(color: AppColors.actionPrimarySubtle, borderRadius: BorderRadius.circular(10)),
                  child: Text(tr(context, action), style: AppText.caption.copyWith(color: AppColors.textLink, fontWeight: FontWeight.w700)),
                ),
              ],
            ]),
          ),
        ]),
      ),
    );
  }
}
