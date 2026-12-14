import 'package:flutter/material.dart';

import '../../core/i18n/tr.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/theme/dark_mode.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/common.dart';
import '../../data/merchant_store.dart';
import '../../data/mock_data.dart';
import '../../data/models.dart';
import '../orders/order_detail_screen.dart';
import '../orders/order_widgets.dart';
import 'notifications_screen.dart' show noticeStyle, noticeTitle, noticeBody;
import '../../core/utils/memory_photos.dart';

/// Notification details, rendered by kind:
/// NN1 new order · NN2/NN2a/NN2b stock alert (+ NN2c/NN2d sheets) ·
/// NN3 order delivered (+ NN3r receipt) · NN4/NN4b/NN4c review ·
/// payment / store notices (simple detail).
class NotificationDetailScreen extends StatefulWidget {
  const NotificationDetailScreen({super.key, required this.noticeId});
  final String noticeId;

  @override
  State<NotificationDetailScreen> createState() => _NotificationDetailScreenState();
}

class _NotificationDetailScreenState extends State<NotificationDetailScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final n = MerchantStore.instance.notices.where((n) => n.id == widget.noticeId).firstOrNull;
      if (n != null && n.unread) MerchantStore.instance.markRead(n.id);
    });
  }

  @override
  Widget build(BuildContext context) {
    final store = MerchantStore.instance;
    final n = store.notices.where((n) => n.id == widget.noticeId).firstOrNull;
    if (n == null) {
      return const Scaffold(
        appBar: MerchantBar('Notification'),
        body: Center(child: EmptyState(icon: Icons.notifications_off_outlined, title: 'This notification is no longer available')),
      );
    }
    switch (n.kind) {
      case NoticeKind.order:
        if (n.title.endsWith('delivered')) return _DeliveredNotice(notice: n);
        final o = n.orderId == null ? null : store.order(n.orderId!);
        if (o == null) return _SimpleNotice(notice: n);
        if (o.status == OrderStatus.pending) return _NewOrderNotice(orderId: o.id);
        return OrderDetailScreen(orderId: o.id);
      case NoticeKind.stock:
        final p = n.productId == null ? null : store.product(n.productId!);
        if (p == null) return _SimpleNotice(notice: n);
        return _StockAlert(productId: p.id);
      case NoticeKind.review:
        return _ReviewNotice(notice: n);
      case NoticeKind.payment:
      case NoticeKind.store:
        return _SimpleNotice(notice: n);
    }
  }
}

// ── NN1 · New order ───────────────────────────────────────────────
class _NewOrderNotice extends StatelessWidget {
  const _NewOrderNotice({required this.orderId});
  final String orderId;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: MerchantStore.instance,
        builder: (context, _) {
          final o = MerchantStore.instance.order(orderId);
          if (o == null || o.status != OrderStatus.pending) return OrderDetailScreen(orderId: orderId);
          return Scaffold(
            backgroundColor: AppColors.bgMuted,
            appBar: const MerchantBar('New order'),
            body: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
              children: [NewOrderView(order: o, replaceOnAccept: true)],
            ),
          );
        },
      );
}

// ── NN2 · Stock alert (NN2a restocked · NN2b sold out) ────────────
class _StockAlert extends StatefulWidget {
  const _StockAlert({required this.productId});
  final String productId;

  @override
  State<_StockAlert> createState() => _StockAlertState();
}

class _StockAlertState extends State<_StockAlert> {
  static const _amounts = [12, 24, 36];
  static const _perHour = 9;
  int _pick = 1; // +24
  bool _auto = true;
  bool _restocked = false;
  int _before = 0;

  MerchantStore get _store => MerchantStore.instance;

  void _add(Product p, int n) {
    if (n <= 0) return;
    final next = p.stock + n;
    _store.setStock(p.id, next);
    setState(() => _restocked = true);
    showToast(context, trn(context, 'Stock updated · {n} {p}', {'n': next, 'p': p.name}));
  }

  Future<void> _sheet(Product p, {required bool custom}) async {
    final n = await showCardSheet<int>(context, scroll: true, builder: (_) => _AddStockSheet(product: p, custom: custom));
    if (n == null || !mounted) return;
    _add(p, n);
  }

  void _soldOut(Product p) {
    _before = p.stock;
    _store.setStock(p.id, 0);
    setState(() => _restocked = false);
    showToast(context, trn(context, '{p} marked sold out for today', {'p': p.name}), action: 'Undo', onAction: () => _undo(p));
  }

  void _undo(Product p, {bool toast = false}) {
    _store.setStock(p.id, _before > 0 ? _before : p.lowStockAt);
    if (!mounted) return;
    setState(() {});
    if (toast) showToast(context, trn(context, '{p} is back on the menu', {'p': p.name}), icon: Icons.undo_rounded);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: _store,
        builder: (context, _) {
          final p = _store.product(widget.productId);
          if (p == null) {
            return const Scaffold(appBar: MerchantBar('Stock alert'), body: Center(child: EmptyState(icon: Icons.inventory_2_outlined, title: 'Product not found')));
          }
          final soldOut = p.soldOut;
          final restocked = !soldOut && (_restocked || !p.lowStock);
          final (String pill, Color pillFg, Color pillBg) = soldOut
              ? ('SOLD OUT', AppColors.danger, AppColors.dangerBg)
              : restocked
                  ? ('IN STOCK', AppColors.success, AppColors.successBg)
                  : ('LOW STOCK', AppColors.warning, AppColors.warningBg);
          final gaugeColor = soldOut ? AppColors.danger : (restocked ? AppColors.success : AppColors.warning);
          final runsOut = addMinutes('09:40', (p.stock * 60 / _perHour).round());
          final subtitle = soldOut
              ? tr(context, 'Hidden from your menu until tomorrow 06:00')
              : restocked
                  ? trn(context, 'Restocked just now · enough until ~{t}', {'t': runsOut})
                  : trn(context, 'Sells about {r} per hour · runs out ~{t}', {'r': _perHour, 't': runsOut});
          final big = soldOut
              ? tr(context, 'Sold out today')
              : restocked
                  ? trn(context, '{n} in stock', {'n': p.stock})
                  : trn(context, '{n} left', {'n': p.stock});
          final adding = _amounts[_pick < _amounts.length ? _pick : 0];

          return Scaffold(
            backgroundColor: AppColors.bgMuted,
            appBar: const MerchantBar('Stock alert'),
            body: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
              children: spaced([
                ReceivedLine(trn(context, 'Received today at {t}', {'t': '09:31'})),
                AppCard(
                  radius: 16,
                  child: Column(children: [
                    Row(children: [
                      _Thumb(product: p),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(p.name, style: AppText.title.copyWith(fontSize: 17)),
                          const SizedBox(height: 3),
                          Text(subtitle, style: AppText.caption.copyWith(fontWeight: FontWeight.w400)),
                        ]),
                      ),
                      const SizedBox(width: 8),
                      Pill(pill, fg: pillFg, bg: pillBg, radius: 6),
                    ]),
                    const SizedBox(height: 12),
                    Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                      Expanded(child: Text(big, style: AppText.h2.copyWith(color: gaugeColor))),
                      Text(trn(context, 'Usual daily stock: {n}', {'n': p.maxStock}), style: AppText.caption),
                    ]),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: p.maxStock == 0 ? 0 : (p.stock / p.maxStock).clamp(0.0, 1.0).toDouble(),
                        minHeight: 8,
                        backgroundColor: AppColors.bgSubtle,
                        color: gaugeColor,
                      ),
                    ),
                  ]),
                ),
                Row(children: [
                  Expanded(child: _Stat(value: '${p.soldToday}', label: 'Sold today')),
                  const SizedBox(width: 8),
                  const Expanded(child: _Stat(value: '58', label: 'Avg per day')),
                  const SizedBox(width: 8),
                  const Expanded(child: _Stat(value: '9:00', label: 'Usual rush')),
                ]),
                if (!restocked) ...[
                  OverlineLabel(tr(context, 'Add stock')),
                  ChoiceRow(
                    labels: [for (final a in _amounts) '+$a', tr(context, 'Custom')],
                    selected: _pick,
                    onSelected: (i) {
                      if (i == _amounts.length) {
                        _sheet(p, custom: true);
                      } else {
                        setState(() => _pick = i);
                      }
                    },
                  ),
                  Text(
                    trn(context, 'New stock will be {n} · usual daily stock is {m}', {'n': p.stock + adding, 'm': p.maxStock}),
                    style: AppText.caption.copyWith(color: AppColors.textBody),
                  ),
                ],
                AppCard(
                  radius: 16,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  child: Row(children: [
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        T('Auto sold out at 0', style: AppText.bodyLarge.copyWith(fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                        T('Hide it from the menu when stock runs out', style: AppText.caption.copyWith(fontWeight: FontWeight.w400)),
                      ]),
                    ),
                    Switch(
                      value: _auto,
                      onChanged: (v) => setState(() => _auto = v),
                      activeTrackColor: AppColors.success,
                      thumbColor: const WidgetStatePropertyAll(Colors.white),
                      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
                    ),
                  ]),
                ),
                // Primary: solid brand fill (colorScheme.primary = #C2410C,
                // #FFFFFF label) — same 52 px height / 12 px radius as below.
                if (restocked)
                  AppButton(
                    label: 'Add more stock',
                    color: Theme.of(context).colorScheme.primary,
                    onPressed: () => _sheet(p, custom: false),
                  )
                else
                  AppButton(
                    label: trn(context, 'Add {n} to stock', {'n': adding}),
                    color: Theme.of(context).colorScheme.primary,
                    onPressed: () => _add(p, adding),
                  ),
                // Secondary: full-width neutral outlined button (secondaryBtn
                // tokens — white / slate-300 border / slate-800 label in Light,
                // #1E293B / #334155 / #F8FAFC in Dark), 12 px below the primary.
                soldOut
                    ? AppButton(
                        type: ButtonType.ghost,
                        icon: Icons.undo_rounded,
                        label: 'Undo sold out',
                        onPressed: () => _undo(p, toast: true),
                      )
                    : AppButton(
                        type: ButtonType.ghost,
                        icon: Icons.remove_shopping_cart_outlined,
                        label: 'Mark as sold out today',
                        onPressed: () => _soldOut(p),
                      ),
              ]),
            ),
          );
        },
      );
}

class _Thumb extends StatelessWidget {
  const _Thumb({required this.product});
  final Product product;

  @override
  Widget build(BuildContext context) => DarkExempt(
        child: Container(
          width: 56,
          height: 56,
          alignment: Alignment.center,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(color: product.tint, borderRadius: BorderRadius.circular(14)),
          child: product.asset != null
              ? assetOrMemoryImage(product.asset!, width: 56, height: 56)
              : Text(product.emoji, style: const TextStyle(fontSize: 28)),
        ),
      );
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});
  final String value, label;

  @override
  Widget build(BuildContext context) => AppCard(
        radius: 12,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(value, style: AppText.title),
          const SizedBox(height: 2),
          T(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.caption.copyWith(fontSize: 11, fontWeight: FontWeight.w400)),
        ]),
      );
}

/// NN2c custom amount / NN2d add more stock (card sheet). Returns the amount.
class _AddStockSheet extends StatefulWidget {
  const _AddStockSheet({required this.product, required this.custom});
  final Product product;
  final bool custom;

  @override
  State<_AddStockSheet> createState() => _AddStockSheetState();
}

class _AddStockSheetState extends State<_AddStockSheet> {
  late final List<int> _presets = widget.custom ? const [6, 12, 18, 48] : const [6, 12, 24, 48];
  late final _ctrl = TextEditingController(text: widget.custom ? '18' : '12');

  int get _n => int.tryParse(_ctrl.text.trim()) ?? 0;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.product;
    final n = _n;
    return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: spaced([
      Row(children: [
        const IconTile(Icons.inventory_2_outlined, size: 48, radius: 14),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            T(widget.custom ? 'Add a custom amount' : 'Add more stock', style: AppText.h3),
            Text(
              widget.custom
                  ? trn(context, '{p} · {n} left right now', {'p': p.name, 'n': p.stock})
                  : trn(context, '{p} · {n} in stock now', {'p': p.name, 'n': p.stock}),
              style: AppText.caption.copyWith(fontWeight: FontWeight.w400),
            ),
          ]),
        ),
      ]),
      AppTextField(
        label: 'How many are you adding?',
        controller: _ctrl,
        hint: '0',
        icon: Icons.inventory_2_outlined,
        keyboard: TextInputType.number,
        onChanged: (_) => setState(() {}),
      ),
      Text(
        trn(context, 'New stock will be {n} · usual daily stock is {m}', {'n': p.stock + n, 'm': p.maxStock}),
        style: AppText.caption.copyWith(color: AppColors.textBody),
      ),
      ChoiceRow(
        labels: [for (final a in _presets) '$a'],
        selected: _presets.indexOf(n),
        onSelected: (i) => setState(() => _ctrl.text = '${_presets[i]}'),
      ),
      AppButton(
        label: trn(context, 'Add {n} to stock', {'n': n}),
        onPressed: n > 0 && n <= 999 ? () => Navigator.of(context).pop(n) : null,
      ),
    ], 14)
      ..addAll([const SizedBox(height: 12), AppButton(type: ButtonType.ghost, label: 'Cancel', onPressed: () => Navigator.of(context).pop())]));
  }
}

// ── NN3 · Order delivered (+ NN3r receipt) ────────────────────────
class _Delivered {
  const _Delivered({
    required this.id,
    required this.customer,
    required this.rider,
    required this.minutes,
    required this.lines,
    required this.fee,
    required this.payment,
    required this.deliveredAt,
    required this.placedAt,
  });
  final String id, customer, rider, payment, deliveredAt, placedAt;
  final int minutes;
  final List<OrderLine> lines;
  final double fee;

  double get sales => lines.fold(0.0, (a, l) => a + l.total);
  double get commission => double.parse((sales * MerchantStore.commissionRate).toStringAsFixed(2));
  double get earn => sales - commission;
  double get customerPaid => sales + fee;

  static _Delivered of(MerchantNotice n) {
    final o = n.orderId == null ? null : MerchantStore.instance.order(n.orderId!);
    if (o != null) {
      return _Delivered(
        id: o.id,
        customer: o.customer,
        rider: firstName(riderOf(o)),
        minutes: 18,
        lines: o.lines,
        fee: o.fulfilment == Fulfilment.delivery ? 2.60 : 0,
        payment: o.payment,
        deliveredAt: addMinutes(o.placedAt, 36),
        placedAt: o.placedAt,
      );
    }
    // Mock order behind the "#RA-48220 delivered" notice (Figma NN3).
    return _Delivered(
      id: n.orderId ?? '#RA-48220',
      customer: 'Bopha L.',
      rider: 'Vuthy',
      minutes: 18,
      lines: const [OrderLine('Chocolate croissant', 1, 3.80), OrderLine('Cinnamon roll', 2, 3.20), OrderLine('Hot latte', 1, 2.80)],
      fee: 2.60,
      payment: 'ABA Pay',
      deliveredAt: '09:20',
      placedAt: '09:02',
    );
  }
}

class _DeliveredNotice extends StatelessWidget {
  const _DeliveredNotice({required this.notice});
  final MerchantNotice notice;

  @override
  Widget build(BuildContext context) {
    final d = _Delivered.of(notice);
    return Scaffold(
      backgroundColor: AppColors.bgMuted,
      appBar: const MerchantBar('Order delivered'),
      body: ListView(
        // Bottom: 24 px + the home-indicator inset so the last button never sits on it.
        padding: EdgeInsets.fromLTRB(16, 16, 16, 24 + MediaQuery.paddingOf(context).bottom),
        children: spaced([
          ReceivedLine(trn(context, 'Today at {t}', {'t': d.deliveredAt})),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: AppColors.successBg, borderRadius: BorderRadius.circular(16)),
            child: Row(children: [
              IconTile(Icons.check_circle_outline_rounded, fg: AppColors.success, bg: AppColors.bgCanvas, size: 44, radius: 22),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(trn(context, '{id} delivered', {'id': d.id}), style: AppText.h3),
                  const SizedBox(height: 2),
                  Text(trn(context, 'Delivered by {r} in {m} min · {c}', {'r': d.rider, 'm': d.minutes, 'c': d.customer}),
                      style: AppText.caption.copyWith(color: AppColors.textBody, fontWeight: FontWeight.w400)),
                ]),
              ),
            ]),
          ),
          AppCard(
            radius: 16,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(children: [
              Expanded(child: T('Customer rated', style: AppText.label.copyWith(color: AppColors.textBody, fontWeight: FontWeight.w500))),
              for (var i = 0; i < 5; i++) Icon(Icons.star_rounded, size: 20, color: AppColors.star),
            ]),
          ),
          OverlineLabel(trn(context, 'Items · {n}', {'n': d.lines.length})),
          _RowsCard(rows: [
            for (final l in d.lines) _R('${l.qty}× ${l.name}', money(l.total)),
            if (d.fee > 0) _R(tr(context, 'Delivery fee (paid by customer)'), money(d.fee)),
          ]),
          OverlineLabel(tr(context, 'Your earnings')),
          _RowsCard(rows: [
            _R(tr(context, 'Order total'), money(d.sales)),
            _R(trn(context, 'Red Ant commission ({p}%)', {'p': (MerchantStore.commissionRate * 100).round()}), money(-d.commission),
                valueColor: AppColors.danger),
            _R(tr(context, 'You earn'), money(d.earn), bold: true, valueColor: AppColors.success),
          ]),
          // Primary: solid brand fill (colorScheme.primary = #C2410C, #FFFFFF label).
          AppButton(
            label: 'Done',
            color: Theme.of(context).colorScheme.primary,
            onPressed: () => Navigator.of(context).maybePop(),
          ),
          // Secondary: same 52 px / 12 px radius, neutral outlined (secondaryBtn
          // tokens, readable in Light & Dark), 12 px below Done — non-destructive.
          AppButton(
            type: ButtonType.ghost,
            icon: Icons.receipt_long_outlined,
            label: 'View receipt',
            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => _ReceiptScreen(data: d))),
          ),
        ]),
      ),
    );
  }
}

class _R {
  const _R(this.label, this.value, {this.bold = false, this.valueColor});
  final String label, value;
  final bool bold;
  final Color? valueColor;
}

class _RowsCard extends StatelessWidget {
  const _RowsCard({required this.rows});
  final List<_R> rows;

  @override
  Widget build(BuildContext context) => AppCard(
        radius: 16,
        padding: EdgeInsets.zero,
        child: Column(children: [
          for (final (i, r) in rows.indexed)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              decoration: BoxDecoration(
                border: i == rows.length - 1 ? null : Border(bottom: BorderSide(color: AppColors.borderDefault)),
              ),
              child: Row(children: [
                Expanded(
                  child: Text(r.label,
                      style: r.bold
                          ? AppText.label.copyWith(fontWeight: FontWeight.w700)
                          : AppText.label.copyWith(color: AppColors.textSecondary, fontWeight: FontWeight.w400)),
                ),
                const SizedBox(width: 12),
                Text(r.value,
                    style: (r.bold ? AppText.title.copyWith(fontSize: 15) : AppText.label).copyWith(color: r.valueColor ?? AppColors.textPrimary)),
              ]),
            ),
        ]),
      );
}

class _Dashed extends StatelessWidget {
  const _Dashed();

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: LayoutBuilder(builder: (context, box) {
          final n = (box.maxWidth / 7).floor().clamp(1, 200);
          return Row(children: [
            for (var i = 0; i < n; i++)
              Expanded(child: Container(height: 1, margin: const EdgeInsets.symmetric(horizontal: 1.5), color: AppColors.borderStrong)),
          ]);
        }),
      );
}

/// NN3r · Receipt.
class _ReceiptScreen extends StatelessWidget {
  const _ReceiptScreen({required this.data});
  final _Delivered data;

  @override
  Widget build(BuildContext context) {
    final d = data;
    final vat = d.sales / 11; // VAT 10 % included in the item prices
    final digits = d.id.replaceAll(RegExp(r'\D'), '');
    Widget kv(String k, String v, {Color? color, bool strong = false, bool monoValue = false}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Row(children: [
            Expanded(
              child: Text(k,
                  style: strong ? AppText.bodyStrong.copyWith(fontWeight: FontWeight.w700) : AppText.label.copyWith(color: AppColors.textSecondary, fontWeight: FontWeight.w400)),
            ),
            Text(v,
                style: monoValue
                    ? mono(13)
                    : (strong ? AppText.h3 : AppText.label).copyWith(color: color ?? AppColors.textPrimary)),
          ]),
        );
    return Scaffold(
      backgroundColor: AppColors.bgMuted,
      appBar: const MerchantBar('Receipt'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          AppCard(
            radius: 18,
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const Center(child: IconTile(Icons.storefront_outlined, size: 44, radius: 22)),
              const SizedBox(height: 10),
              Text(Mock.storeName, textAlign: TextAlign.center, style: AppText.title.copyWith(fontSize: 17)),
              const SizedBox(height: 2),
              Text(trn(context, '{a} · VAT TIN {t}', {'a': 'St. 278, BKK1, Phnom Penh', 't': 'K009-901234567'}),
                  textAlign: TextAlign.center, style: AppText.caption.copyWith(fontSize: 11, fontWeight: FontWeight.w400)),
              const _Dashed(),
              kv(tr(context, 'Order'), d.id, monoValue: true),
              kv(tr(context, 'Date'), '${Mock.today} · ${d.placedAt}'),
              kv(tr(context, 'Delivered'), trn(context, '{t} by {r}', {'t': d.deliveredAt, 'r': d.rider})),
              kv(tr(context, 'Customer'), d.customer),
              const _Dashed(),
              for (final l in d.lines)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Row(children: [
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(l.name, style: AppText.bodyStrong.copyWith(fontWeight: FontWeight.w700)),
                        Text('${l.qty} × ${money(l.price)}', style: AppText.caption.copyWith(fontSize: 11, fontWeight: FontWeight.w400)),
                      ]),
                    ),
                    Text(money(l.total), style: AppText.bodyStrong),
                  ]),
                ),
              const _Dashed(),
              kv(tr(context, 'Subtotal'), money(d.sales)),
              if (d.fee > 0) kv(tr(context, 'Delivery fee (customer)'), money(d.fee)),
              kv(tr(context, 'VAT 10% (included)'), money(vat)),
              kv(trn(context, 'Customer paid · {p}', {'p': tr(context, d.payment)}), money(d.customerPaid), strong: true),
              const _Dashed(),
              kv(tr(context, 'Your sales'), money(d.sales)),
              kv(trn(context, 'Red Ant commission ({p}%)', {'p': (MerchantStore.commissionRate * 100).round()}), money(-d.commission),
                  color: AppColors.danger),
              kv(trn(context, 'Paid to you on {d}', {'d': 'Mon 5 Oct'}), money(d.earn), color: AppColors.success),
              const SizedBox(height: 10),
              Text(trn(context, 'Receipt no. {n} · Thank you!', {'n': 'RC-2026-0923-$digits'}),
                  textAlign: TextAlign.center, style: AppText.caption.copyWith(fontSize: 11, color: AppColors.textDisabled)),
            ]),
          ),
          const SizedBox(height: 14),
          Row(children: [
            Expanded(
              child: AppButton(
                label: 'Share',
                type: ButtonType.ghost,
                icon: Icons.ios_share_rounded,
                onPressed: () => showToast(context, 'Receipt link copied'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: AppButton(
                label: 'Download PDF',
                icon: Icons.download_rounded,
                onPressed: () => showToast(context, 'Receipt saved as PDF'),
              ),
            ),
          ]),
        ],
      ),
    );
  }
}

// ── NN4 · New 5-star review (NN4b replied · NN4c edit reply) ──────
/// Replies survive leaving the screen (mock, per session).
final Map<String, String> _replies = {};

class _ReviewNotice extends StatefulWidget {
  const _ReviewNotice({required this.notice});
  final MerchantNotice notice;

  @override
  State<_ReviewNotice> createState() => _ReviewNoticeState();
}

class _ReviewNoticeState extends State<_ReviewNotice> {
  final _ctrl = TextEditingController();
  bool _editing = false;
  int? _quick;

  static const _quicks = ['Thank you!', 'See you again soon', 'Glad you enjoyed it'];
  static const _tags = ['Tasty', 'Well packed', 'Fast'];

  String get _reviewer {
    final parts = widget.notice.body.split('— ');
    return parts.length > 1 ? parts.last.trim() : 'Channy P.';
  }

  String get _quote {
    final q = widget.notice.body.split(' — ').first.trim();
    final core = q.replaceAll('“', '').replaceAll('”', '');
    return '“$core Still warm when it arrived and the rider was super polite.”';
  }

  String? get _reply => _replies[widget.notice.id];

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  String _quickText(int i) {
    final name = firstName(_reviewer);
    return switch (i) {
      0 => trn(context, 'Thank you, {name}!', {'name': name}),
      1 => trn(context, 'Thank you, {name}! See you again soon.', {'name': name}),
      _ => trn(context, 'So glad you enjoyed it, {name}!', {'name': name}),
    };
  }

  void _post() {
    final t = _ctrl.text.trim();
    if (t.isEmpty) return;
    final edited = _reply != null;
    setState(() {
      _replies[widget.notice.id] = t;
      _editing = false;
    });
    FocusScope.of(context).unfocus();
    showToast(context, edited ? tr(context, 'Reply updated') : trn(context, 'Reply posted · {name} will be notified', {'name': firstName(_reviewer)}));
  }

  void _delete() {
    setState(() {
      _replies.remove(widget.notice.id);
      _editing = false;
      _ctrl.clear();
      _quick = null;
    });
    showToast(context, 'Reply deleted');
  }

  @override
  Widget build(BuildContext context) {
    final name = _reviewer;
    final initials = name.split(' ').where((w) => w.isNotEmpty).map((w) => w[0]).join().toUpperCase();
    final reply = _reply;
    final writing = reply == null || _editing;

    final field = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      TextField(
        controller: _ctrl,
        maxLines: 3,
        minLines: 1,
        maxLength: 300,
        onChanged: (_) => setState(() => _quick = null),
        style: AppText.bodyLarge.copyWith(color: AppColors.textPrimary, fontWeight: FontWeight.w500),
        decoration: InputDecoration(hintText: tr(context, 'Write a public reply…'), counterText: ''),
      ),
      const SizedBox(height: 6),
      Text(
        reply == null
            ? trn(context, '{n}/300 · shown under the review in the customer app', {'n': _ctrl.text.length})
            : trn(context, '{n}/300 · edited replies show “Edited”', {'n': _ctrl.text.length}),
        style: AppText.caption,
      ),
    ]);

    return Scaffold(
      backgroundColor: AppColors.bgMuted,
      appBar: const MerchantBar('Review'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: spaced([
          ReceivedLine(trn(context, 'Today at {t} · Order {id}', {'t': '08:42', 'id': '#RA-48211'})),
          AppCard(
            radius: 16,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                InitialsAvatar(initials, size: 40, bg: AppColors.infoBg, fg: AppColors.info),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(name, style: AppText.bodyLarge.copyWith(fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                    const SizedBox(height: 3),
                    Row(children: [for (var i = 0; i < 5; i++) Icon(Icons.star_rounded, size: 16, color: AppColors.star)]),
                  ]),
                ),
              ]),
              const SizedBox(height: 10),
              Text(_quote, style: AppText.body.copyWith(color: AppColors.textBody)),
              const SizedBox(height: 10),
              Wrap(spacing: 6, runSpacing: 6, children: [for (final t in _tags) Pill.success(t)]),
            ]),
          ),
          InfoBanner(
            icon: Icons.star_rounded,
            text: tr(context, 'Your rating: 4.8 from 326 reviews · top 10% in BKK1'),
          ),
          if (writing) ...[
            OverlineLabel(tr(context, reply == null ? 'Reply publicly' : 'Edit your reply')),
            if (reply == null)
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final (i, q) in _quicks.indexed)
                  Material(
                    color: _quick == i ? AppColors.actionPrimarySubtle : AppColors.bgCanvas,
                    shape: StadiumBorder(side: BorderSide(color: _quick == i ? AppColors.textLink : AppColors.borderDefault)),
                    child: InkWell(
                      customBorder: const StadiumBorder(),
                      onTap: () => setState(() {
                        _quick = i;
                        _ctrl.text = _quickText(i);
                      }),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                        child: T(q, style: AppText.caption.copyWith(fontWeight: FontWeight.w600, color: _quick == i ? AppColors.textLink : AppColors.textPrimary)),
                      ),
                    ),
                  ),
              ]),
            field,
            AppButton(
              label: reply == null ? 'Post reply' : 'Save changes',
              onPressed: _ctrl.text.trim().isEmpty ? null : _post,
            ),
            if (reply != null) ...[
              LinkButton('Cancel', onPressed: () => setState(() => _editing = false)),
              LinkButton('Delete reply', onPressed: _delete),
            ],
          ] else ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.bgSubtle,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.borderDefault),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Icon(Icons.storefront_outlined, size: 16, color: AppColors.textLink),
                  const SizedBox(width: 6),
                  Expanded(child: Text(trn(context, '{store} replied', {'store': Mock.storeName}), style: AppText.label)),
                  T('just now', style: AppText.caption.copyWith(fontSize: 11, color: AppColors.textDisabled)),
                ]),
                const SizedBox(height: 4),
                Text(reply, style: AppText.body.copyWith(color: AppColors.textBody)),
              ]),
            ),
            AppButton(
              label: 'Edit reply',
              type: ButtonType.ghost,
              onPressed: () => setState(() {
                _editing = true;
                _ctrl.text = reply;
              }),
            ),
          ],
        ]),
      ),
    );
  }
}

// ── Payment / store notices ───────────────────────────────────────
class _SimpleNotice extends StatelessWidget {
  const _SimpleNotice({required this.notice});
  final MerchantNotice notice;

  @override
  Widget build(BuildContext context) {
    final n = notice;
    final (icon, fg, bg) = noticeStyle(n.kind);
    final amount = RegExp(r'\$[\d,]+\.\d\d').firstMatch(n.title)?.group(0);
    final title = switch (n.kind) {
      NoticeKind.payment => 'Payout',
      NoticeKind.store => 'Store update',
      NoticeKind.order => 'Order update',
      NoticeKind.stock => 'Stock alert',
      NoticeKind.review => 'Review',
    };
    return Scaffold(
      backgroundColor: AppColors.bgMuted,
      appBar: MerchantBar(title),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: spaced([
          AppCard(
            radius: 18,
            padding: const EdgeInsets.all(18),
            child: Column(children: [
              IconTile(icon, fg: fg, bg: bg, size: 56, radius: 18),
              const SizedBox(height: 12),
              Text(noticeTitle(context, n), textAlign: TextAlign.center, style: AppText.h3),
              const SizedBox(height: 6),
              Text(noticeBody(context, n), textAlign: TextAlign.center, style: AppText.body.copyWith(color: AppColors.textSecondary)),
            ]),
          ),
          if (n.kind == NoticeKind.payment)
            _RowsCard(rows: [
              _R(tr(context, 'Amount'), amount ?? '—', bold: true),
              _R(tr(context, 'Paid to'), Mock.payoutAccount),
              _R(tr(context, 'Period'), '14–20 Sep'),
              _R(tr(context, 'Status'), tr(context, 'Sent'), valueColor: AppColors.success),
            ]),
          if (n.kind == NoticeKind.store)
            _RowsCard(rows: [
              _R(tr(context, 'Store'), Mock.storeName),
              _R(tr(context, 'Opening hours'), Mock.hours),
              _R(tr(context, 'Updated by'), Mock.ownerName),
            ]),
          AppButton(label: 'Done', onPressed: () => Navigator.of(context).maybePop()),
        ]),
      ),
    );
  }
}
