import 'package:flutter/material.dart';

import '../../core/i18n/tr.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/common.dart';
import '../../data/merchant_store.dart';
import '../../data/models.dart';
import 'chat_screen.dart';
import 'order_detail_screen.dart';
import 'reject_order_sheet.dart';

/// Shared building blocks for the Orders + Notifications screens
/// (Figma MO1–MO9, OR1, NN1).

// ── Helpers ───────────────────────────────────────────────────────
/// "09:56" + 16 → "10:12".
String addMinutes(String hhmm, int minutes) {
  final p = hhmm.split(':');
  if (p.length != 2) return hhmm;
  final h = int.tryParse(p[0]) ?? 0;
  final m = int.tryParse(p[1]) ?? 0;
  final t = ((h * 60 + m + minutes) % (24 * 60) + 24 * 60) % (24 * 60);
  return '${(t ~/ 60).toString().padLeft(2, '0')}:${(t % 60).toString().padLeft(2, '0')}';
}

/// Current wall-clock time "10:01".
String nowHhmm() {
  final n = DateTime.now();
  return '${n.hour.toString().padLeft(2, '0')}:${n.minute.toString().padLeft(2, '0')}';
}

/// Rider assigned to the order (mock: Vuthy when none yet).
String riderOf(MerchantOrder o) => o.rider.isEmpty ? 'Vuthy P.' : o.rider;
String firstName(String n) => n.split(' ').first;
const riderVehicle = 'Honda Dream · 2AB-1234';

/// "Delivery · 1.2 km"
String fulfilLine(BuildContext context, MerchantOrder o) => '${tr(context, o.fulfilmentLabel)} · ${tr(context, o.distance)}';

/// Accepted / ready-by times derived from the order's placed time.
String acceptedAt(MerchantOrder o) => addMinutes(o.placedAt, 1);
String readyBy(MerchantOrder o, [int prep = 15]) => addMinutes(acceptedAt(o), prep);

/// Puts [gap] between children.
List<Widget> spaced(List<Widget> children, [double gap = 12]) => [
      for (var i = 0; i < children.length; i++) ...[if (i > 0) SizedBox(height: gap), children[i]],
    ];

// ── Shared flows ──────────────────────────────────────────────────
/// Accept flow everywhere: store.accept → toast → open the order (MO2).
void acceptOrder(BuildContext context, String id, {bool push = true, bool replace = false}) {
  final store = MerchantStore.instance;
  if (!store.accept(id)) {
    showToast(context, 'Nothing left to make · reject the order instead', icon: Icons.error_outline_rounded);
    return;
  }
  final o = store.order(id);
  if (o != null && o.refundRecorded > 0) {
    showToast(context, trn(context, 'Order accepted · {m} refunded for {items}', {'m': money(o.refundRecorded), 'items': o.outOfStockSummary}));
  } else {
    showToast(context, 'Order accepted · start preparing');
  }
  if (!push) return;
  final route = MaterialPageRoute<void>(builder: (_) => OrderDetailScreen(orderId: id));
  if (replace) {
    Navigator.of(context).pushReplacement(route);
  } else {
    Navigator.of(context).push(route);
  }
}

// ── Small widgets ─────────────────────────────────────────────────
/// "ITEMS · 2" grey overline. [text] must already be translated.
class OverlineLabel extends StatelessWidget {
  const OverlineLabel(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) =>
      Text(text.toUpperCase(), style: AppText.overline.copyWith(color: AppColors.textDisabled, letterSpacing: 0.6));
}

/// Tinted note / tip row (warning by default). [text] must already be translated.
class InfoBanner extends StatelessWidget {
  const InfoBanner({super.key, required this.icon, required this.text, Color? fg, Color? bg}) : _bg = bg, _fg = fg;
  final IconData icon;
  final String text;
  final Color? _bg;
  Color get bg => _bg ?? AppColors.warningBg;
  final Color? _fg;
  Color get fg => _fg ?? AppColors.warning;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(padding: const EdgeInsets.only(top: 1), child: Icon(icon, size: 16, color: fg)),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: AppText.caption.copyWith(color: AppColors.textBody))),
        ]),
      );
}

/// Figma "Ghost (text)" button: red bold label, no fill, 54 high.
class LinkButton extends StatelessWidget {
  const LinkButton(this.label, {super.key, this.onPressed, Color? color}) : _color = color;
  final String label;
  final VoidCallback? onPressed;
  final Color? _color;
  Color get color => _color ?? AppColors.textLink;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: double.infinity,
        height: 54,
        child: TextButton(
          onPressed: onPressed,
          style: TextButton.styleFrom(
            foregroundColor: color,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
          child: Text(tr(context, label), style: AppText.button.copyWith(color: color)),
        ),
      );
}

/// 22×22 red checkbox (Figma Checkbox box).
class CheckSquare extends StatelessWidget {
  const CheckSquare({super.key, required this.checked, this.onTap, this.partial = false});
  final bool checked;
  final VoidCallback? onTap;

  /// Master checkbox with some (not all) rows ticked → filled with a dash.
  final bool partial;

  @override
  Widget build(BuildContext context) {
    final on = checked || partial;
    // 22 px box inside a 40 px hit area (touch target) without changing layout much.
    return Semantics(
      checked: checked,
      mixed: partial && !checked,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          // 22 px box in a 40 px hit area (easy to tap on phones).
          padding: const EdgeInsets.all(9),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              color: on ? AppColors.actionPrimary : AppColors.bgCanvas,
              borderRadius: BorderRadius.circular(6),
              border: on ? null : Border.all(color: AppColors.borderStrong, width: 2),
            ),
            child: checked
                ? const Icon(Icons.check_rounded, size: 16, color: Colors.white)
                : partial
                    ? const Icon(Icons.remove_rounded, size: 16, color: Colors.white)
                    : null,
          ),
        ),
      ),
    );
  }
}

/// 20px radio circle.
class RadioDot extends StatelessWidget {
  const RadioDot({super.key, required this.selected, this.enabled = true});
  final bool selected, enabled;

  @override
  Widget build(BuildContext context) => Container(
        width: 20,
        height: 20,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppColors.bgCanvas,
          shape: BoxShape.circle,
          border: Border.all(color: selected ? AppColors.actionPrimary : AppColors.borderStrong, width: 2),
        ),
        child: selected
            ? Container(width: 10, height: 10, decoration: BoxDecoration(color: AppColors.actionPrimary, shape: BoxShape.circle))
            : null,
      );
}

/// Bordered group of radio rows (reject reasons, problem reasons, printers).
class OptionBox extends StatelessWidget {
  const OptionBox({super.key, required this.children, this.radius = 16});
  final List<Widget> children;
  final double radius;

  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(
          color: AppColors.bgCanvas,
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(color: AppColors.borderDefault),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) const Divider(height: 1),
            children[i],
          ],
        ]),
      );
}

/// One radio row; [title]/[sub] are English (translated here).
class RadioRow extends StatelessWidget {
  const RadioRow({
    super.key,
    required this.title,
    required this.selected,
    required this.onTap,
    this.sub,
    this.subColor,
    this.enabled = true,
    this.trailing,
    this.dense = false,
  });
  final String title;
  final String? sub;
  final bool selected, enabled, dense;
  final VoidCallback onTap;
  final Color? subColor;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Material(
        color: selected ? AppColors.actionPrimarySubtle : AppColors.bgCanvas,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: dense ? 12 : 14, vertical: dense ? 9 : 11),
            child: Row(children: [
              RadioDot(selected: selected, enabled: enabled),
              SizedBox(width: dense ? 10 : 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(tr(context, title),
                      style: (dense ? AppText.bodyStrong : AppText.bodyLarge.copyWith(fontWeight: FontWeight.w600))
                          .copyWith(color: enabled ? AppColors.textPrimary : AppColors.textDisabled)),
                  if (sub != null)
                    Text(tr(context, sub!),
                        style: AppText.caption.copyWith(
                          fontSize: dense ? 11 : 12,
                          fontWeight: FontWeight.w400,
                          color: !enabled ? AppColors.textDisabled : (subColor ?? AppColors.textSecondary),
                        )),
                ]),
              ),
              ?trailing,
            ]),
          ),
        ),
      );
}

/// Equal-width choice chips (prep time, stock amounts).
class ChoiceRow extends StatelessWidget {
  const ChoiceRow({super.key, required this.labels, required this.selected, required this.onSelected});
  final List<String> labels; // already translated
  final int selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) => Row(children: [
        for (var i = 0; i < labels.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(
            child: Material(
              color: i == selected ? AppColors.actionPrimarySubtle : AppColors.bgCanvas,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: i == selected ? AppColors.textLink : AppColors.borderDefault),
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => onSelected(i),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Text(labels[i],
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.label.copyWith(color: i == selected ? AppColors.textLink : AppColors.textPrimary)),
                ),
              ),
            ),
          ),
        ],
      ]);
}

/// 44 px round tinted icon button (chat / call on the customer card) — 44 is
/// the minimum touch target on phone and tablet.
class RoundTintButton extends StatelessWidget {
  const RoundTintButton({super.key, required this.icon, required this.onTap, this.tooltip, this.size = 44});
  final IconData icon;
  final VoidCallback onTap;
  final String? tooltip;
  final double size;

  @override
  Widget build(BuildContext context) => Tooltip(
        message: tooltip == null ? '' : tr(context, tooltip!),
        child: Material(
          color: AppColors.actionPrimarySubtle,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox(width: size, height: size, child: Icon(icon, size: 18, color: AppColors.textLink)),
          ),
        ),
      );
}

/// "Received today at 09:56" line with a small clock. [text] translated.
class ReceivedLine extends StatelessWidget {
  const ReceivedLine(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Row(children: [
        Icon(Icons.schedule_rounded, size: 14, color: AppColors.textDisabled),
        const SizedBox(width: 6),
        Expanded(child: Text(text, style: AppText.caption.copyWith(color: AppColors.textDisabled))),
      ]);
}

// ── Order detail pieces (MO2 / MO3 / MO8) ─────────────────────────
/// Accepted → Preparing → Ready → Picked up. [current] 0–3; 4 = all done.
class OrderProgress extends StatelessWidget {
  const OrderProgress({super.key, required this.current, this.currentDone = false});
  final int current;

  /// Current step drawn as a terracotta circle with a white check (MO1:
  /// "Accepted" is the step the merchant is about to complete).
  final bool currentDone;
  static const steps = ['Accepted', 'Preparing', 'Ready', 'Picked up'];

  @override
  Widget build(BuildContext context) => Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        for (final (i, s) in steps.indexed)
          Expanded(
            child: Column(children: [
              Container(
                width: 24,
                height: 24,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: i < current ? AppColors.success : (i == current ? AppColors.actionPrimary : AppColors.bgSubtle),
                  border: i > current ? Border.all(color: AppColors.borderDefault) : null,
                ),
                child: i < current || (currentDone && i == current)
                    ? const Icon(Icons.check_rounded, size: 15, color: Colors.white)
                    : Text('${i + 1}',
                        style: AppText.overline.copyWith(
                            letterSpacing: 0, color: i == current ? Colors.white : AppColors.textSecondary)),
              ),
              const SizedBox(height: 6),
              Text(tr(context, s),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.caption.copyWith(
                    fontSize: 11,
                    fontWeight: i == current ? FontWeight.w700 : FontWeight.w500,
                    // textLink = #C2410C light / #FF8A65 dark (≥ 4.5:1 on the card);
                    // upcoming steps use textSecondary, not the 2.5:1 disabled grey.
                    color: i == current ? AppColors.textLink : (i < current ? AppColors.textPrimary : AppColors.textSecondary),
                  )),
            ]),
          ),
      ]);
}

/// White status card: tinted icon, title, subtitle and optional progress.
/// [title]/[subtitle] must already be translated.
class StatusCard extends StatelessWidget {
  const StatusCard({super.key, required this.icon, required this.fg, required this.bg, required this.title, required this.subtitle, this.progress, this.progressDone = false});
  final IconData icon;
  final Color fg, bg;
  final String title, subtitle;
  final int? progress;
  final bool progressDone;

  @override
  Widget build(BuildContext context) => AppCard(
        radius: 16,
        padding: const EdgeInsets.all(14),
        child: Column(children: [
          Row(children: [
            IconTile(icon, fg: fg, bg: bg, size: 40, radius: 12),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: AppText.title),
                const SizedBox(height: 2),
                Text(subtitle, style: AppText.caption.copyWith(fontWeight: FontWeight.w400)),
              ]),
            ),
          ]),
          if (progress != null) ...[const SizedBox(height: 14), OrderProgress(current: progress!, currentDone: progressDone)],
        ]),
      );
}

/// Rider strip (info while finding, green once assigned). Texts translated.
class RiderBanner extends StatelessWidget {
  const RiderBanner({super.key, required this.title, required this.subtitle, this.found = true});
  final String title, subtitle;
  final bool found;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(color: found ? AppColors.successBg : AppColors.infoBg, borderRadius: BorderRadius.circular(14)),
        child: Row(children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(color: AppColors.bgCanvas, shape: BoxShape.circle),
            child: Icon(Icons.pedal_bike_rounded, size: 20, color: found ? AppColors.success : AppColors.info),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: AppText.bodyStrong.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 2),
              Text(subtitle, style: AppText.caption.copyWith(color: AppColors.textBody, fontWeight: FontWeight.w400)),
            ]),
          ),
        ]),
      );
}

/// Item list with optional pack-checkboxes and totals.
class ItemsCard extends StatelessWidget {
  const ItemsCard({super.key, required this.order, this.checked, this.onToggle, this.showChecks = true});
  final MerchantOrder order;

  /// null = all ticked.
  final Set<int>? checked;
  final ValueChanged<int>? onToggle;
  final bool showChecks;

  @override
  Widget build(BuildContext context) {
    final o = order;
    return AppCard(
      radius: 16,
      padding: EdgeInsets.zero,
      child: Column(children: [
        for (final (i, l) in o.lines.indexed)
          Builder(builder: (context) {
            // OUT OF STOCK: muted name, red badge, struck-through red amount;
            // the box stays empty (tap it to put the item back while pending).
            final oos = o.outOfStock.contains(i);
            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.borderDefault))),
              child: Row(children: [
                if (showChecks) ...[
                  Semantics(
                    label: oos ? tr(context, 'Out of stock · tap to put it back') : null,
                    child: CheckSquare(
                      checked: !oos && (checked == null || checked!.contains(i)),
                      onTap: onToggle == null ? null : () => onToggle!(i),
                    ),
                  ),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Wrap(crossAxisAlignment: WrapCrossAlignment.center, spacing: 8, runSpacing: 2, children: [
                      Text('${l.qty}× ${l.name}',
                          style: AppText.bodyLarge.copyWith(fontWeight: FontWeight.w600, color: oos ? AppColors.textSecondary : AppColors.textPrimary)),
                      if (oos) Pill('OUT OF STOCK', fg: AppColors.danger, bg: AppColors.dangerBg, radius: 6),
                    ]),
                    if (l.option.isNotEmpty)
                      Text(tr(context, l.option),
                          style: AppText.caption.copyWith(color: oos ? AppColors.textSecondary : AppColors.warning, fontWeight: FontWeight.w400)),
                  ]),
                ),
                const SizedBox(width: 8),
                Text(
                  money(l.total),
                  style: oos
                      ? AppText.bodyStrong.copyWith(
                          color: AppColors.danger, decoration: TextDecoration.lineThrough, decorationColor: AppColors.danger)
                      : AppText.bodyStrong,
                ),
              ]),
            );
          }),
        Container(
          color: AppColors.bgSubtle,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Column(children: [
            if (o.partial)
              _FeeRow(trn(context, 'Subtotal · {a} of {n} items', {'a': o.availableLines, 'n': o.lines.length}), o.subtotal, translate: false)
            else
              _FeeRow('Subtotal', o.subtotal),
            if (o.deliveryFee > 0) _FeeRow('Delivery fee', o.deliveryFee),
            if (o.packagingFee > 0) _FeeRow('Packaging', o.packagingFee),
            const SizedBox(height: 2),
            Row(children: [
              Expanded(
                child: Text(trn(context, 'Total · {p}', {'p': tr(context, o.payment)}),
                    style: AppText.bodyStrong.copyWith(fontWeight: FontWeight.w700)),
              ),
              Text(money(o.total), style: AppText.title),
            ]),
            if (o.partial) ...[
              const SizedBox(height: 4),
              Row(children: [
                Expanded(
                  child: Text(trn(context, 'Refund to customer · {items}', {'items': o.outOfStockSummary}),
                      style: AppText.caption.copyWith(color: AppColors.danger, fontWeight: FontWeight.w500)),
                ),
                Text('−${money(o.refund)}', style: AppText.caption.copyWith(color: AppColors.danger, fontWeight: FontWeight.w700)),
              ]),
            ],
          ]),
        ),
      ]),
    );
  }
}

/// "☐ ITEMS · 2   Select all" row (Figma MO1 / MO2). The master box is ticked
/// only when every row is ticked; tapping it or the text ticks all rows, or
/// clears them all when everything is already ticked ("Deselect all").
class ItemsHeader extends StatelessWidget {
  const ItemsHeader({super.key, required this.order, required this.onChanged});
  final MerchantOrder order;

  /// Called after [MerchantOrder.packed] changed, so the screen can rebuild.
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final n = order.lines.length;
    // Only lines still being made can be ticked (out-of-stock ones are skipped).
    final avail = order.availableIdx;
    final all = avail.isNotEmpty && avail.every(order.packed.contains);
    void toggleAll() {
      if (all) {
        order.packed.removeAll(avail);
      } else {
        order.packed.addAll(avail);
      }
      onChanged();
    }

    return Row(children: [
      CheckSquare(checked: all, onTap: avail.isEmpty ? null : toggleAll),
      const SizedBox(width: 8),
      OverlineLabel(order.partial
          ? trn(context, 'Items · {a} of {n}', {'a': order.availableLines, 'n': n})
          : trn(context, 'Items · {n}', {'n': n})),
      const SizedBox(width: 16),
      TextButton(
        onPressed: n == 0 ? null : toggleAll,
        style: TextButton.styleFrom(
          foregroundColor: AppColors.textLink,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          minimumSize: const Size(0, 40),
        ),
        child: Text(tr(context, all ? 'Deselect all' : 'Select all'),
            style: AppText.label.copyWith(color: AppColors.textLink, fontWeight: FontWeight.w600)),
      ),
    ]);
  }
}

/// Toggles one row in [MerchantOrder.packed].
void togglePacked(MerchantOrder o, int i) {
  if (o.outOfStock.contains(i)) return; // out-of-stock lines can't be ticked
  o.packed.contains(i) ? o.packed.remove(i) : o.packed.add(i);
}

/// "Subtotal / Delivery fee / Packaging" line in the items card. [label] English.
class _FeeRow extends StatelessWidget {
  const _FeeRow(this.label, this.amount, {this.translate = true});
  final String label;
  final double amount;
  final bool translate;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Row(children: [
          Expanded(child: Text(translate ? tr(context, label) : label, style: AppText.caption.copyWith(fontWeight: FontWeight.w400))),
          Text(money(amount), style: AppText.caption.copyWith(color: AppColors.textBody)),
        ]),
      );
}

/// Customer row with chat + call buttons.
class CustomerCard extends StatelessWidget {
  const CustomerCard({super.key, required this.order});
  final MerchantOrder order;

  @override
  Widget build(BuildContext context) => AppCard(
        radius: 16,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(children: [
          InitialsAvatar(order.initials, size: 36),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(order.customer, style: AppText.bodyLarge.copyWith(fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
              Text(fulfilLine(context, order), style: AppText.caption.copyWith(fontWeight: FontWeight.w400)),
            ]),
          ),
          RoundTintButton(
            icon: Icons.chat_bubble_outline_rounded,
            tooltip: 'Chat with customer',
            onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => CustomerChatScreen(orderId: order.id))),
          ),
          const SizedBox(width: 12),
          RoundTintButton(
            icon: Icons.call_outlined,
            tooltip: 'Call customer',
            onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => CallingScreen(orderId: order.id))),
          ),
        ]),
      );
}

// ── New order (NN1 · MO1 — also the pending state of the order detail) ──
/// Figma MO1: status card with the 4-step tracker, selectable items with a
/// master checkbox, price breakdown, customer note, customer card and
/// stacked Accept / Reject.
class NewOrderView extends StatefulWidget {
  const NewOrderView({super.key, required this.order, this.replaceOnAccept = false, this.pushOnAccept = true});
  final MerchantOrder order;

  /// Accept → replace this route with the order detail (from a notification).
  final bool replaceOnAccept;

  /// false = the current screen re-renders itself (order detail).
  final bool pushOnAccept;

  @override
  State<NewOrderView> createState() => _NewOrderViewState();
}

class _NewOrderViewState extends State<NewOrderView> {
  /// Accept with partial-fulfilment checks:
  /// · nothing ticked → "No items selected" (Select all / Reject) — 0 items
  ///   can never be accepted;
  /// · some lines unticked → "Fulfil {a} of {n} items?" — Continue marks them
  ///   OUT OF STOCK and closes the sheet (total updates); tap Accept again;
  /// · all remaining lines ticked → accept (refund recorded) → Preparing.
  Future<void> _onAccept(MerchantOrder o) async {
    final avail = o.availableIdx;
    final ticked = avail.where(o.packed.contains).toList();
    final unticked = avail.where((i) => !o.packed.contains(i)).toList();
    if (ticked.isEmpty) {
      final r = await showCardSheet<String>(context, builder: (ctx) => _NoItemsSheet(order: o));
      if (!mounted) return;
      if (r == 'all') {
        setState(() => o.packed.addAll(avail));
      } else if (r == 'reject') {
        final nav = Navigator.of(context);
        final done = await showRejectOrderSheet(context, o.id);
        if (done == true && widget.replaceOnAccept) nav.maybePop();
      }
      return;
    }
    if (unticked.isNotEmpty) {
      final go = await showCardSheet<bool>(context, builder: (ctx) => _FulfilPartialSheet(order: o, missing: unticked));
      if (go != true || !mounted) return;
      MerchantStore.instance.markOutOfStock(o.id, unticked);
      setState(() {});
      showToast(context, trn(context, 'Order updated · {a} of {n} items · new total {m}', {'a': o.availableLines, 'n': o.lines.length, 'm': money(o.total)}));
      return;
    }
    acceptOrder(context, o.id, push: widget.pushOnAccept, replace: widget.replaceOnAccept);
  }

  @override
  Widget build(BuildContext context) {
    final o = widget.order;
    // First time this new order is shown: every line starts ticked, so the
    // ticks match the total ($38.90) — untick what you can't make.
    if (!o.ticksSeeded) {
      o.ticksSeeded = true;
      o.packed.addAll(o.availableIdx);
    }
    final timeUp = o.acceptWithin <= 0;

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: spaced([
      StatusCard(
        icon: timeUp ? Icons.timer_off_outlined : Icons.local_fire_department_rounded,
        fg: timeUp ? AppColors.danger : AppColors.textLink,
        bg: timeUp ? AppColors.dangerBg : AppColors.actionPrimarySubtle,
        title: timeUp ? tr(context, 'Time’s up · accept now or it will be cancelled') : trn(context, 'New order · respond in {t}', {'t': mmss(o.acceptWithin)}),
        subtitle: trn(context, 'Received {t} · auto-cancels if not accepted', {'t': o.placedAt}),
        progress: 0,
        progressDone: true,
      ),
      // ITEMS · 2 with master checkbox + Select all / Deselect all.
      ItemsHeader(order: o, onChanged: () => setState(() {})),
      ItemsCard(
        order: o,
        checked: o.packed,
        onToggle: (i) {
          if (o.outOfStock.contains(i)) {
            MerchantStore.instance.backInStock(o.id, i); // put it back
            showToast(context, trn(context, '{item} is back in this order', {'item': '${o.lines[i].qty}× ${o.lines[i].name}'}));
          } else {
            setState(() => togglePacked(o, i));
          }
        },
      ),
      if (o.note.isNotEmpty) InfoBanner(icon: Icons.chat_bubble_outline_rounded, text: trn(context, 'Customer note: {n}', {'n': o.note})),
      CustomerCard(order: o),
      // Stacked full-width actions: Accept (primary) on top, Reject below.
      AppButton(
        label: 'Accept order',
        color: Theme.of(context).colorScheme.primary,
        onPressed: () => _onAccept(o),
      ),
      AppButton(
        label: 'Reject',
        type: ButtonType.ghost,
        onPressed: () async {
          final nav = Navigator.of(context);
          final done = await showRejectOrderSheet(context, o.id);
          if (done == true && widget.replaceOnAccept) nav.maybePop();
        },
      ),
    ]));
  }
}

/// "Fulfil 1 of 2 items?" — partial fulfilment confirm (Figma MO1 sheet).
class _FulfilPartialSheet extends StatelessWidget {
  const _FulfilPartialSheet({required this.order, required this.missing});
  final MerchantOrder order;
  final List<int> missing;

  @override
  Widget build(BuildContext context) {
    final o = order;
    final keep = [for (final i in o.availableIdx) if (!missing.contains(i)) i];
    final names = [for (final i in missing) '${o.lines[i].qty}× ${o.lines[i].name}'].join(' · ');
    final refund = missing.fold(0.0, (a, i) => a + o.lines[i].total);
    final newTotal = o.total - refund;
    final keepNames = [for (final i in keep) '${o.lines[i].qty}× ${o.lines[i].name}'].join(' · ');
    return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(trn(context, 'Fulfil {a} of {n} items?', {'a': keep.length, 'n': o.lines.length}), style: AppText.h3.copyWith(fontSize: 20, fontWeight: FontWeight.w600)),
      const SizedBox(height: 6),
      Text(
        trn(context, '{items} is not checked. Continue and the customer is told it is out of stock and refunded {m}.', {'items': names, 'm': money(refund)}),
        style: AppText.body.copyWith(color: AppColors.textSecondary),
      ),
      const SizedBox(height: 14),
      Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: AppColors.bgSubtle, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.borderDefault)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          for (final i in missing)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(children: [
                Flexible(
                  child: Text('${o.lines[i].qty}× ${o.lines[i].name}',
                      style: AppText.bodyStrong.copyWith(
                          color: AppColors.textSecondary, decoration: TextDecoration.lineThrough, decorationColor: AppColors.textSecondary)),
                ),
                const SizedBox(width: 8),
                Pill('OUT OF STOCK', fg: AppColors.danger, bg: AppColors.dangerBg, radius: 6),
                const Spacer(),
                Text('−${money(o.lines[i].total)}', style: AppText.bodyStrong.copyWith(color: AppColors.danger)),
              ]),
            ),
          Text(trn(context, 'Customer keeps {items} · new total {m}', {'items': keepNames, 'm': money(newTotal)}),
              style: AppText.caption.copyWith(fontWeight: FontWeight.w400, color: AppColors.textBody)),
        ]),
      ),
      const SizedBox(height: 16),
      AppButton(
        label: keep.length == 1 ? 'Continue with 1 item' : trn(context, 'Continue with {n} items', {'n': keep.length}),
        trailingIcon: Icons.arrow_forward_rounded,
        color: Theme.of(context).colorScheme.primary,
        onPressed: () => Navigator.pop(context, true),
      ),
      const SizedBox(height: 10),
      AppButton(type: ButtonType.ghost, label: 'Go back', onPressed: () => Navigator.pop(context, false)),
    ]);
  }
}

/// Accept with nothing ticked — 0 items can't be accepted.
class _NoItemsSheet extends StatelessWidget {
  const _NoItemsSheet({required this.order});
  final MerchantOrder order;

  @override
  Widget build(BuildContext context) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        T('No items selected', style: AppText.h3.copyWith(fontSize: 20, fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        T('Tick the items you can make. If you can’t make any of them, reject the order so the customer is refunded in full.',
            style: AppText.body.copyWith(color: AppColors.textSecondary)),
        const SizedBox(height: 16),
        AppButton(
          label: trn(context, 'Select all {n} items', {'n': order.availableLines}),
          color: Theme.of(context).colorScheme.primary,
          onPressed: () => Navigator.pop(context, 'all'),
        ),
        const SizedBox(height: 10),
        AppButton(type: ButtonType.ghost, label: 'Reject order', onPressed: () => Navigator.pop(context, 'reject')),
      ]);
}
