import 'package:flutter/material.dart';

import '../../core/i18n/tr.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/theme/dark_mode.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/skeleton.dart';
import '../../data/merchant_store.dart';
import '../../data/mock_data.dart';
import '../../data/models.dart';
import '../../core/theme/icon_tones.dart';
import '../profile/profile_widgets.dart' show GroupCard, MenuRow, SheetTitleRow;
import '../shell/merchant_shell.dart';
import '../store/store.dart' show MockPhoto, MockPhotoView, PhotoSource, PhotoTarget, pickPhoto;
import 'order_widgets.dart';
import '../../core/utils/responsive.dart';

/// One order, rendered by its status:
/// pending (NN1 layout) · preparing (MO2 / MO2p) · ready (MO3) ·
/// picked up (MO8) · completed · rejected. Sheets: MO7 print ticket,
/// MO8h hand over, MO9 report a problem → MO9s report sent.
class OrderDetailScreen extends StatefulWidget {
  const OrderDetailScreen({super.key, required this.orderId});
  final String orderId;

  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends State<OrderDetailScreen> {
  final _store = MerchantStore.instance;
  static const _prepOptions = [10, 15, 20, 30];
  int _prep = 15;

  void _backToDashboard() => MerchantShell.go(context, 0);

  /// MO7: review the ticket → choose printer & copies → Print ticket
  /// (prints in the sheet, ~3 s) → toast with "View" to check what printed.
  Future<void> _print(MerchantOrder o) async {
    final r = await showCardSheet<(int, String)>(context, scroll: false, builder: (_) => _PrintTicketSheet(order: o, readyBy: readyBy(o, _prep)));
    if (r == null || !mounted) return;
    final (copies, printer) = r;
    _store.printTicket(o.id, copies: copies, at: nowHhmm(), printer: printer);
    final p = tr(context, printer);
    final msg = copies == 1 ? trn(context, 'Sent to {printer} · 1 copy', {'printer': p}) : trn(context, 'Sent to {printer} · {n} copies', {'printer': p, 'n': copies});
    showToast(context, msg, action: 'View', onAction: () {
      if (mounted) _viewTicket(o);
    });
  }

  /// Printed ticket, exactly as it came out (time, copies, REPRINT mark).
  Future<void> _viewTicket(MerchantOrder o) async {
    final reprint = await showCardSheet<bool>(context, scroll: false, builder: (_) => _TicketViewSheet(order: o, readyBy: readyBy(o, _prep)));
    if (reprint == true && mounted) _print(o);
  }

  Future<void> _handOver(MerchantOrder o) async {
    final ok = await showCardSheet<bool>(context, scroll: true, builder: (_) => _HandOverSheet(order: o));
    if (ok != true || !mounted) return;
    _store.handOver(o.id);
    showToast(context, trn(context, 'Handed over to {name}', {'name': firstName(riderOf(o))}));
  }

  Future<void> _report(MerchantOrder o) async {
    final reason = await showCardSheet<String>(context, scroll: true, builder: (_) => _ReportProblemSheet(order: o));
    if (reason == null || !mounted) return;
    _store.reportProblem(o.id, reason);
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ReportSentScreen(orderId: o.id, reason: reason)));
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: _store,
        builder: (context, _) {
          final o = _store.order(widget.orderId);
          return Scaffold(
            backgroundColor: AppColors.bgMuted,
            appBar: MerchantBar(trn(context, 'Order {id}', {'id': widget.orderId})),
            body: LoadingGate(
              id: 'order-detail',
              skeleton: const ListSkeleton(summary: true, rows: 4),
              child: o == null
                ? const Center(child: EmptyState(icon: Icons.receipt_long_outlined, title: 'Order not found'))
                : ListView(
                    // 16 px gutter on phones, 24 px on tablet (framed page ≥ 600).
                    padding: EdgeInsets.fromLTRB(Responsive.gutter(context), 16, Responsive.gutter(context), 32 + MediaQuery.paddingOf(context).bottom),
                    children: switch (o.status) {
                      OrderStatus.pending => <Widget>[NewOrderView(order: o, pushOnAccept: false)],
                      OrderStatus.preparing => _preparing(o),
                      OrderStatus.ready => _ready(o),
                      OrderStatus.pickedUp || OrderStatus.completed => _done(o),
                      OrderStatus.rejected => _rejected(o),
                    },
                  ),
            ),
          );
        },
      );

  // MO2 · Accepted · start preparing (MO2p after printing).
  List<Widget> _preparing(MerchantOrder o) {
    final by = readyBy(o, _prep);
    return spaced([
      StatusCard(
        icon: Icons.local_fire_department_outlined,
        fg: AppColors.actionPrimary,
        bg: AppColors.actionPrimarySubtle,
        title: tr(context, 'Accepted · start preparing'),
        subtitle: trn(context, 'Accepted at {t} · customer notified', {'t': acceptedAt(o)}),
        progress: 1,
      ),
      OverlineLabel(tr(context, 'Ready in')),
      ChoiceRow(
        labels: [for (final m in _prepOptions) trn(context, '{n} min', {'n': m})],
        selected: _prepOptions.indexOf(_prep),
        onSelected: (i) => setState(() => _prep = _prepOptions[i]),
      ),
      Text(trn(context, 'Customer sees “Ready by {t}”. Need longer? You can add time up to 2 times.', {'t': by}),
          style: AppText.caption.copyWith(fontWeight: FontWeight.w400)),
      RiderBanner(
        found: false,
        title: tr(context, 'Finding a rider…'),
        subtitle: tr(context, 'Usually under 3 minutes · you’ll be notified'),
      ),
      if (o.ticketPrinted) _PrintedBanner(order: o, onTap: () => _viewTicket(o)),
      // Same ticks as the New order step (stored on the order).
      ItemsHeader(order: o, onChanged: () => setState(() {})),
      ItemsCard(
        order: o,
        checked: o.packed,
        onToggle: (i) => setState(() => togglePacked(o, i)),
      ),
      if (o.note.isNotEmpty) InfoBanner(icon: Icons.chat_bubble_outline_rounded, text: trn(context, 'Customer note: {n}', {'n': o.note})),
      CustomerCard(order: o),
      AppButton(
        label: 'Mark as ready',
        onPressed: () {
          _store.markReady(o.id);
          showToast(context, 'Order is ready · rider notified');
        },
      ),
    ])
      ..addAll([const SizedBox(height: 12), AppButton(type: ButtonType.ghost, label: o.ticketPrinted ? 'Reprint kitchen ticket' : 'Print kitchen ticket', onPressed: () => _print(o))]);
  }

  // MO3 · Ready for pickup.
  List<Widget> _ready(MerchantOrder o) {
    final by = readyBy(o, _prep);
    final rider = firstName(riderOf(o));
    final collect = o.payment == 'Cash'
        ? trn(context, '{v} · collects {m} cash', {'v': riderVehicle, 'm': money(o.total)})
        : '$riderVehicle · ${tr(context, 'Paid online')}';
    return spaced([
      StatusCard(
        icon: Icons.inventory_2_outlined,
        fg: AppColors.success,
        bg: AppColors.successBg,
        title: tr(context, 'Ready for pickup'),
        subtitle: trn(context, 'Packed at {t} · waiting for the rider', {'t': addMinutes(by, -3)}),
        progress: 2,
      ),
      RiderBanner(title: trn(context, 'Rider {name} is 2 min away', {'name': rider}), subtitle: collect),
      OverlineLabel(trn(context, 'Items · {n}', {'n': o.lines.length})),
      ItemsCard(order: o, checked: o.packed), // read-only ticks
      if (o.note.isNotEmpty) InfoBanner(icon: Icons.chat_bubble_outline_rounded, text: trn(context, 'Customer note: {n}', {'n': o.note})),
      if (o.problem.isNotEmpty) _problemBanner(o),
      CustomerCard(order: o),
      AppButton(label: 'Hand over to rider', onPressed: () => _handOver(o)),
    ])
      ..addAll([const SizedBox(height: 12), AppButton(type: ButtonType.ghost, label: 'Report a problem', onPressed: () => _report(o))]);
  }

  // MO8 · Picked up · on the way (and completed).
  List<Widget> _done(MerchantOrder o) {
    final by = readyBy(o, _prep);
    final rider = firstName(riderOf(o));
    final handed = addMinutes(by, -1);
    final completed = o.status == OrderStatus.completed;
    return spaced([
      StatusCard(
        icon: completed ? Icons.check_circle_outline_rounded : Icons.inventory_2_outlined,
        fg: AppColors.success,
        bg: AppColors.successBg,
        title: tr(context, completed ? 'Delivered' : 'Picked up · on the way'),
        subtitle: completed
            ? trn(context, 'Delivered by {name} · order complete', {'name': rider})
            : trn(context, 'Handed to {name} at {t} · code matched', {'name': rider, 't': handed}),
        progress: 4,
      ),
      if (!completed)
        RiderBanner(
          title: trn(context, '{name} is on the way', {'name': rider}),
          subtitle: trn(context, 'Arriving ~{t} · {v}', {'t': addMinutes(handed, 12), 'v': riderVehicle}),
        ),
      OverlineLabel(trn(context, 'Items · {n}', {'n': o.lines.length})),
      ItemsCard(order: o, checked: o.packed), // read-only ticks
      if (o.note.isNotEmpty) InfoBanner(icon: Icons.chat_bubble_outline_rounded, text: trn(context, 'Customer note: {n}', {'n': o.note})),
      if (o.problem.isNotEmpty) _problemBanner(o),
      CustomerCard(order: o),
      AppButton(label: 'Back to dashboard', onPressed: _backToDashboard),
    ])
      ..addAll([const SizedBox(height: 12), AppButton(type: ButtonType.ghost, label: 'Report a problem', onPressed: () => _report(o))]);
  }

  List<Widget> _rejected(MerchantOrder o) => spaced([
        StatusCard(
          icon: Icons.cancel_outlined,
          fg: AppColors.danger,
          bg: AppColors.dangerBg,
          title: tr(context, 'Order rejected'),
          subtitle: trn(context, 'Reason: {r} · customer refunded', {'r': tr(context, o.rejectReason)}),
        ),
        OverlineLabel(trn(context, 'Items · {n}', {'n': o.lines.length})),
        ItemsCard(order: o, showChecks: false),
        AppButton(label: 'Back to dashboard', onPressed: _backToDashboard),
      ]);

  Widget _problemBanner(MerchantOrder o) => InfoBanner(
        icon: Icons.support_agent_rounded,
        fg: AppColors.info,
        bg: AppColors.infoBg,
        text: trn(context, 'Problem reported: {p} · support is reviewing', {'p': tr(context, o.problem)}),
      );
}

// ── MO7 · Kitchen ticket (paper) ─────────────────────────────────
/// The 58 mm kitchen ticket: no prices. [printedAt] null = preview (now).
class _KitchenTicket extends StatelessWidget {
  const _KitchenTicket({required this.order, required this.readyBy, this.printedAt, this.reprint = false});
  final MerchantOrder order;
  final String readyBy;
  final String? printedAt;
  final bool reprint;

  TextStyle _m(double size, [FontWeight w = FontWeight.w400]) =>
      mono(size, color: const Color(0xFF1A1A1F), weight: w).copyWith(fontFamilyFallback: AppText.fallback);

  @override
  Widget build(BuildContext context) {
    final o = order;
    const dash = '--------------------------------';
    Widget rule() => Text(dash, textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.clip, style: _m(11));
    return DarkExempt(
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: const Color(0xFFFCFCF7),
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: const Color(0xFFD9D9D1)),
          boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 8, offset: Offset(0, 2))],
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: spaced([
          Text('${Mock.storeName.toUpperCase()} · ${tr(context, 'Kitchen').toUpperCase()}', textAlign: TextAlign.center, style: _m(11, FontWeight.w700)),
          if (reprint) Text('** ${tr(context, 'REPRINT')} **', textAlign: TextAlign.center, style: _m(12, FontWeight.w700)),
          rule(),
          Text(o.id, textAlign: TextAlign.center, style: _m(22, FontWeight.w700)),
          Text('${tr(context, o.fulfilmentLabel).toUpperCase()} · ${o.customer}', textAlign: TextAlign.center, style: _m(11, FontWeight.w500)),
          Text(trn(context, 'READY BY {t}', {'t': readyBy}), textAlign: TextAlign.center, style: _m(14, FontWeight.w700)),
          rule(),
          for (final l in o.lines) ...[
            Text('${l.qty} x  ${l.name}', style: _m(15, FontWeight.w700)),
            if (l.option.isNotEmpty) Text('     - ${tr(context, l.option)}', style: _m(12, FontWeight.w500)),
          ],
          if (o.note.isNotEmpty) ...[
            rule(),
            Text(trn(context, 'NOTE: {n}', {'n': o.note}), style: _m(12, FontWeight.w700)),
          ],
          rule(),
          Text(trn(context, 'Accepted {a} · Printed {p}', {'a': acceptedAt(o), 'p': printedAt ?? nowHhmm()}), textAlign: TextAlign.center, style: _m(10)),
        ], 6)),
      ),
    );
  }
}

/// Grey tray the paper ticket sits on.
Widget _ticketTray(Widget ticket) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 12),
      decoration: BoxDecoration(color: AppColors.bgSubtle, borderRadius: BorderRadius.circular(14)),
      child: ticket,
    );

/// MO2p · "Kitchen ticket printed" — tap to review the printed ticket.
class _PrintedBanner extends StatelessWidget {
  const _PrintedBanner({required this.order, required this.onTap});
  final MerchantOrder order;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final o = order;
    final copies = o.ticketCopies == 1 ? tr(context, '1 copy') : trn(context, '{n} copies', {'n': o.ticketCopies});
    return Material(
      color: AppColors.successBg,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(children: [
            Icon(Icons.print_outlined, size: 16, color: AppColors.success),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                o.ticketPrints > 1
                    ? trn(context, 'Kitchen ticket printed {n} times · last at {t} · {copies}', {'n': o.ticketPrints, 't': o.ticketPrintedAt, 'copies': copies})
                    : trn(context, 'Kitchen ticket printed at {t} · {copies}', {'t': o.ticketPrintedAt, 'copies': copies}),
                style: AppText.caption.copyWith(color: AppColors.textBody),
              ),
            ),
            const SizedBox(width: 8),
            T('View', style: AppText.caption.copyWith(color: AppColors.success, fontWeight: FontWeight.w700)),
            Icon(Icons.chevron_right_rounded, size: 18, color: AppColors.success),
          ]),
        ),
      ),
    );
  }
}

// ── MO7v · Printed ticket (review after printing) ─────────────────
class _TicketViewSheet extends StatelessWidget {
  const _TicketViewSheet({required this.order, required this.readyBy});
  final MerchantOrder order;
  final String readyBy;

  @override
  Widget build(BuildContext context) {
    final o = order;
    final copies = o.ticketCopies == 1 ? tr(context, '1 copy') : trn(context, '{n} copies', {'n': o.ticketCopies});
    return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: spaced([
      Row(children: [
        IconTile(Icons.print_outlined, fg: AppColors.success, bg: AppColors.successBg, size: 44, radius: 13),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            T('Kitchen ticket', style: AppText.h3),
            Text(trn(context, 'Printed at {t} · {printer} · {copies}', {'t': o.ticketPrintedAt, 'printer': tr(context, o.ticketPrinter), 'copies': copies}),
                style: AppText.caption.copyWith(fontWeight: FontWeight.w400)),
          ]),
        ),
      ]),
      // The ticket scrolls on short screens; Close / Reprint stay visible.
      Flexible(
        child: SingleChildScrollView(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: spaced([
            _ticketTray(_KitchenTicket(order: o, readyBy: readyBy, printedAt: o.ticketPrintedAt, reprint: o.ticketPrints > 1)),
            if (o.ticketPrints > 1)
              InfoBanner(
                icon: Icons.info_outline_rounded,
                fg: AppColors.info,
                bg: AppColors.infoBg,
                text: trn(context, 'Printed {n} times · reprints are marked REPRINT so the kitchen doesn’t make it twice.', {'n': o.ticketPrints}),
              ),
          ], 14)),
        ),
      ),
      Row(children: [
        Expanded(child: AppButton(label: 'Close', type: ButtonType.ghost, onPressed: () => Navigator.of(context).pop())),
        const SizedBox(width: 10),
        Expanded(child: AppButton(label: 'Reprint', icon: Icons.print_outlined, onPressed: () => Navigator.of(context).pop(true))),
      ]),
    ], 14));
  }
}

// ── MO7 · Printers (mock, kept while the app runs) ──────────────────
class _Printer {
  _Printer(this.name, this.model, {required this.online, this.lastSeen = ''});
  final String name, model; // English keys, translated on screen
  bool online;
  final String lastSeen;
}

abstract final class _Printers {
  static final list = [
    _Printer('Kitchen printer', 'XP-58 · Bluetooth', online: true),
    _Printer('Counter printer', 'TM-T82 · Wi-Fi', online: false, lastSeen: 'Offline · last seen yesterday'),
  ];

  /// Last printer used — the next ticket goes there too.
  static int selected = 0;
}

// ── MO7 · Print kitchen ticket sheet ─────────────────────────────
class _PrintTicketSheet extends StatefulWidget {
  const _PrintTicketSheet({required this.order, required this.readyBy});
  final MerchantOrder order;
  final String readyBy;

  @override
  State<_PrintTicketSheet> createState() => _PrintTicketSheetState();
}

class _PrintTicketSheetState extends State<_PrintTicketSheet> {
  int _copies = 1;
  int _sel = _Printers.selected;

  /// Printer being connected (offline → tap → connects in ~2 s), or null.
  int? _connecting;

  _Printer get _printer => _Printers.list[_sel];

  /// Online printer → select it. Offline → connect it (mock), then select.
  Future<void> _choose(int i) async {
    if (_busy || _connecting != null) return;
    final p = _Printers.list[i];
    if (p.online) {
      setState(() => _sel = i);
      return;
    }
    setState(() => _connecting = i);
    await Future.delayed(const Duration(milliseconds: 1800));
    if (!mounted) return;
    p.online = true;
    setState(() {
      _connecting = null;
      _sel = i;
    });
    showToast(context, trn(context, '{printer} connected', {'printer': tr(context, p.name)}), icon: Icons.print_outlined);
  }

  /// 0 = review · 1..copies = printing that copy · copies+1 = done.
  int _printing = 0;
  bool get _busy => _printing > 0;

  /// Mock printer: ~3 s for the first copy, ~1.5 s for each extra one.
  Future<void> _start() async {
    for (var i = 1; i <= _copies; i++) {
      setState(() => _printing = i);
      await Future.delayed(Duration(milliseconds: i == 1 ? 3000 : 1500));
      if (!mounted) return;
    }
    setState(() => _printing = _copies + 1);
    await Future.delayed(const Duration(milliseconds: 700));
    if (!mounted) return;
    _Printers.selected = _sel;
    Navigator.of(context).pop((_copies, _printer.name));
  }

  @override
  Widget build(BuildContext context) {
    final o = widget.order;
    final reprint = o.ticketPrinted;
    final done = _printing > _copies;

    final status = !_busy
        ? InfoBanner(
            icon: Icons.check_circle_outline_rounded,
            fg: AppColors.success,
            bg: AppColors.successBg,
            text: trn(context, '{printer} is ready. The ticket prints in about 3 seconds.', {'printer': tr(context, _printer.name)}),
          )
        : Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(color: done ? AppColors.successBg : AppColors.infoBg, borderRadius: BorderRadius.circular(12)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                done
                    ? Icon(Icons.check_circle_rounded, size: 16, color: AppColors.success)
                    : SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.info)),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    done
                        ? tr(context, 'Printed · take the ticket from the printer')
                        : trn(context, 'Printing copy {i} of {n} on {printer}…', {'i': _printing, 'n': _copies, 'printer': tr(context, _printer.name)}),
                    style: AppText.caption.copyWith(color: AppColors.textBody, fontWeight: FontWeight.w600),
                  ),
                ),
              ]),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: LinearProgressIndicator(
                  value: done ? 1 : (_printing - 1) / _copies,
                  minHeight: 5,
                  backgroundColor: AppColors.bgCanvas,
                  color: done ? AppColors.success : AppColors.info,
                ),
              ),
            ]),
          );

    return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: spaced([
      Row(children: [
        const IconTile(Icons.description_outlined, size: 44, radius: 13),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            T(reprint ? 'Reprint kitchen ticket' : 'Print kitchen ticket', style: AppText.h3),
            Text(trn(context, 'Order {id} · for the kitchen, no prices', {'id': o.id}), style: AppText.caption.copyWith(fontWeight: FontWeight.w400)),
          ]),
        ),
      ]),
      // Ticket + printer choice scroll on short screens; the print status,
      // copies and the Cancel / Print buttons stay pinned at the bottom.
      Flexible(
        child: SingleChildScrollView(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: spaced([
            OverlineLabel(tr(context, 'Review ticket')),
            _ticketTray(_KitchenTicket(order: o, readyBy: widget.readyBy, reprint: reprint)),
            OptionBox(radius: 14, children: [
              for (final (i, p) in _Printers.list.indexed)
                RadioRow(
                  dense: true,
                  title: p.name,
                  sub: _connecting == i
                      ? 'Connecting…'
                      : p.online
                          ? '${p.model} · connected'
                          : 'Offline · tap to connect',
                  subColor: _connecting == i ? AppColors.info : (p.online ? AppColors.success : null),
                  selected: _sel == i,
                  enabled: !_busy,
                  onTap: () => _choose(i),
                  trailing: _connecting == i
                      ? SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.info))
                      : Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(color: p.online ? AppColors.success : AppColors.borderStrong, shape: BoxShape.circle),
                        ),
                ),
            ]),
          ], 14)),
        ),
      ),
      status,
      Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            T('Copies', style: AppText.bodyStrong),
            T('Auto-print new orders is off', style: AppText.caption.copyWith(fontSize: 11, fontWeight: FontWeight.w400)),
          ]),
        ),
        _Stepper(
          value: _copies,
          onMinus: !_busy && _copies > 1 ? () => setState(() => _copies--) : null,
          onPlus: !_busy && _copies < 5 ? () => setState(() => _copies++) : null,
        ),
      ]),
      Row(children: [
        Expanded(child: AppButton(label: 'Cancel', type: ButtonType.ghost, onPressed: _busy ? null : () => Navigator.of(context).pop())),
        const SizedBox(width: 10),
        Expanded(
          child: AppButton(
            label: _busy ? (done ? 'Printed' : 'Printing…') : (reprint ? 'Reprint ticket' : 'Print ticket'),
            icon: done ? Icons.check_rounded : Icons.print_outlined,
            onPressed: _busy || _connecting != null ? null : _start,
          ),
        ),
      ]),
    ], 14));
  }
}

class _Stepper extends StatelessWidget {
  const _Stepper({required this.value, this.onMinus, this.onPlus});
  final int value;
  final VoidCallback? onMinus, onPlus;

  Widget _btn(IconData icon, VoidCallback? onTap, Color color) => Material(
        color: AppColors.bgCanvas,
        borderRadius: BorderRadius.circular(9),
        child: InkWell(
          borderRadius: BorderRadius.circular(9),
          onTap: onTap,
          child: SizedBox(width: 30, height: 30, child: Icon(icon, size: 16, color: onTap == null ? AppColors.textDisabled : color)),
        ),
      );

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: AppColors.bgSubtle,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.borderDefault),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          _btn(Icons.remove_rounded, onMinus, AppColors.textPrimary),
          SizedBox(width: 28, child: Text('$value', textAlign: TextAlign.center, style: AppText.title.copyWith(fontSize: 15))),
          _btn(Icons.add_rounded, onPlus, AppColors.actionPrimary),
        ]),
      );
}

// ── MO8h · Hand over sheet ────────────────────────────────────────
class _HandOverSheet extends StatefulWidget {
  const _HandOverSheet({required this.order});
  final MerchantOrder order;

  @override
  State<_HandOverSheet> createState() => _HandOverSheetState();
}

class _HandOverSheetState extends State<_HandOverSheet> {
  final _checks = [true, true, true];
  static const _code = '5130';

  @override
  Widget build(BuildContext context) {
    final o = widget.order;
    final rider = riderOf(o);
    final initials = rider.split(' ').map((w) => w.isEmpty ? '' : w[0]).join().toUpperCase();
    final items = [
      trn(context, 'All {n} items packed and sealed', {'n': o.itemCount}),
      tr(context, o.note.isEmpty ? 'Order checked against the ticket' : 'Customer note handled'),
      o.payment == 'Cash'
          ? trn(context, 'Rider collects {m} cash from the customer', {'m': money(o.total)})
          : tr(context, 'Paid online · nothing to collect'),
    ];
    return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: spaced([
      Row(children: [
        IconTile(Icons.pedal_bike_rounded, fg: AppColors.success, bg: AppColors.successBg, size: 44, radius: 13),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(trn(context, 'Hand over to {name}', {'name': firstName(rider)}), style: AppText.h3),
            T('Match the pickup code shown in the rider’s app.', style: AppText.caption.copyWith(fontWeight: FontWeight.w400)),
          ]),
        ),
      ]),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(color: AppColors.bgSubtle, borderRadius: BorderRadius.circular(14)),
        child: Row(children: [
          InitialsAvatar(initials, size: 40, bg: AppColors.infoBg, fg: AppColors.info),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${firstName(rider)} · ${tr(context, 'Red Ant rider')}', style: AppText.bodyStrong.copyWith(fontWeight: FontWeight.w700)),
              Text('$riderVehicle · ★ 4.9', style: AppText.caption.copyWith(fontWeight: FontWeight.w400)),
            ]),
          ),
        ]),
      ),
      OverlineLabel(tr(context, 'Pickup code')),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        for (var i = 0; i < _code.length; i++) ...[
          if (i > 0) const SizedBox(width: 10),
          Container(
            width: 56,
            height: 60,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.successBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.success, width: 1.5),
            ),
            child: Text(_code[i], style: mono(26, color: AppColors.success, weight: FontWeight.w700)),
          ),
        ],
      ]),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        Icon(Icons.check_circle_outline_rounded, size: 14, color: AppColors.success),
        const SizedBox(width: 6),
        Text(trn(context, 'Code matches order {id}', {'id': o.id}), style: AppText.caption.copyWith(color: AppColors.success, fontWeight: FontWeight.w600)),
      ]),
      Container(
        padding: const EdgeInsets.symmetric(vertical: 4),
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.borderDefault)),
        child: Column(children: [
          for (final (i, t) in items.indexed)
            InkWell(
              onTap: () => setState(() => _checks[i] = !_checks[i]),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Row(children: [
                  CheckSquare(checked: _checks[i]),
                  const SizedBox(width: 10),
                  Expanded(child: Text(t, style: AppText.label.copyWith(color: AppColors.textBody, fontWeight: FontWeight.w500))),
                ]),
              ),
            ),
        ]),
      ),
      AppButton(
        label: 'Confirm hand over',
        onPressed: _checks.every((c) => c) ? () => Navigator.of(context).pop(true) : null,
      ),
    ], 14)
      ..addAll([const SizedBox(height: 12), AppButton(type: ButtonType.ghost, label: 'Cancel', onPressed: () => Navigator.of(context).pop())]));
  }
}

// ── MO9 · Report a problem sheet ─────────────────────────────────
class _ReportProblemSheet extends StatefulWidget {
  const _ReportProblemSheet({required this.order});
  final MerchantOrder order;

  @override
  State<_ReportProblemSheet> createState() => _ReportProblemSheetState();
}

class _ReportProblemSheetState extends State<_ReportProblemSheet> {
  static const _reasons = <(String, String)>[
    ('Rider is late or not here', 'We’ll find another rider if needed'),
    ('Item damaged or spilled', 'We can help you remake or refund it'),
    ('Rider asked to cancel', 'Tell us what the rider said'),
    ('Customer issue', 'Wrong address, unreachable, or other'),
    ('Something else', 'Describe the problem below'),
  ];
  int _reason = 0;

  /// Attached photo (camera / gallery). In the browser it's the real picked
  /// image; on phones / desktop the app's built-in mock camera & gallery.
  MockPhoto? _photo;
  bool _picking = false;
  final _details = TextEditingController();

  /// Add photo → Take photo / Choose from gallery → (crop) → thumbnail.
  Future<void> _addPhoto({bool replace = false}) async {
    if (_picking) return;
    final source = await showCardSheet<PhotoSource>(
      context,
      builder: (ctx) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SheetTitleRow(
          replace ? 'Replace photo' : 'Add a photo',
          subtitle: 'Show support what happened — e.g. a spilled drink or damaged bag.',
          icon: Icons.photo_camera_outlined,
        ),
        const SizedBox(height: 16),
        GroupCard(children: [
          MenuRow(
            icon: Icons.photo_camera_outlined,
            label: 'Take photo',
            sub: 'Use your camera',
            iconFg: IconTone.terracotta.fg,
            iconBg: IconTone.terracotta.bg,
            onTap: () => Navigator.pop(ctx, PhotoSource.camera),
          ),
          MenuRow(
            icon: Icons.photo_library_outlined,
            label: 'Choose from gallery',
            sub: 'Pick a photo from your device',
            iconFg: IconTone.blue.fg,
            iconBg: IconTone.blue.bg,
            onTap: () => Navigator.pop(ctx, PhotoSource.gallery),
          ),
        ]),
        const SizedBox(height: 14),
        AppButton(type: ButtonType.ghost, label: 'Cancel', onPressed: () => Navigator.pop(ctx)),
      ]),
    );
    if (source == null || !mounted) return;
    setState(() => _picking = true);
    final p = await pickPhoto(context, target: PhotoTarget.product, source: source);
    if (!mounted) return;
    setState(() {
      _picking = false;
      if (p != null) _photo = p;
    });
    if (p != null) showToast(context, replace ? 'Photo replaced' : 'Photo added');
  }

  void _removePhoto() {
    setState(() => _photo = null);
    showToast(context, 'Photo removed', icon: Icons.delete_outline_rounded);
  }

  /// Tap the thumbnail: larger preview with Replace / Remove.
  Future<void> _viewPhoto() async {
    final photo = _photo;
    if (photo == null) return;
    final action = await showCardSheet<String>(
      context,
      builder: (ctx) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const SheetTitleRow('Attached photo', subtitle: 'Check it shows the problem clearly before you send.', icon: Icons.image_outlined),
        const SizedBox(height: 14),
        LayoutBuilder(
          builder: (ctx, box) => Center(child: MockPhotoView(photo, size: box.maxWidth.clamp(120.0, 320.0), radius: 16)),
        ),
        const SizedBox(height: 16),
        Row(children: [
          Expanded(child: AppButton(type: ButtonType.ghost, label: 'Remove', icon: Icons.delete_outline_rounded, onPressed: () => Navigator.pop(ctx, 'remove'))),
          const SizedBox(width: 10),
          Expanded(child: AppButton(label: 'Replace', icon: Icons.sync_rounded, onPressed: () => Navigator.pop(ctx, 'replace'))),
        ]),
      ]),
    );
    if (!mounted) return;
    if (action == 'remove') _removePhoto();
    if (action == 'replace') _addPhoto(replace: true);
  }

  Widget _attachment(BuildContext context) {
    final photo = _photo;
    if (photo == null) {
      return Row(children: [
        Semantics(
          button: true,
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: _picking ? null : () => _addPhoto(),
            child: Container(
              constraints: const BoxConstraints(minHeight: 36),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: AppColors.bgCanvas,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.textLink),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                _picking
                    ? SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.textLink))
                    : Icon(Icons.photo_camera_outlined, size: 14, color: AppColors.textLink),
                const SizedBox(width: 6),
                T('Add photo', style: AppText.caption.copyWith(color: AppColors.textLink, fontWeight: FontWeight.w600)),
              ]),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(child: T('Helpful for damaged items', style: AppText.caption.copyWith(fontSize: 11, fontWeight: FontWeight.w400))),
      ]);
    }
    // Thumbnail (tap = view / replace) with a remove × badge.
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: AppColors.bgSubtle,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderDefault),
      ),
      child: Row(children: [
        SizedBox(
          width: 64,
          height: 64,
          child: Stack(clipBehavior: Clip.none, children: [
            Positioned.fill(
              child: Semantics(
                button: true,
                label: tr(context, 'View attached photo'),
                child: GestureDetector(onTap: _viewPhoto, child: MockPhotoView(photo, size: 64, radius: 12)),
              ),
            ),
            Positioned(
              top: -6,
              right: -6,
              child: Tooltip(
                message: tr(context, 'Remove photo'),
                child: Material(
                  color: AppColors.bgEmphasis,
                  shape: CircleBorder(side: BorderSide(color: AppColors.bgCanvas, width: 2)),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: _removePhoto,
                    child: SizedBox(width: 24, height: 24, child: Icon(Icons.close_rounded, size: 14, color: AppColors.bgCanvas)),
                  ),
                ),
              ),
            ),
          ]),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Icon(Icons.check_circle_rounded, size: 15, color: AppColors.success),
              const SizedBox(width: 6),
              Flexible(child: T('Photo attached', style: AppText.label.copyWith(fontWeight: FontWeight.w700, color: AppColors.textPrimary))),
            ]),
            const SizedBox(height: 2),
            T('Tap the photo to check it', style: AppText.caption.copyWith(fontSize: 11, fontWeight: FontWeight.w400)),
          ]),
        ),
        TextButton.icon(
          onPressed: _picking ? null : () => _addPhoto(replace: true),
          style: TextButton.styleFrom(foregroundColor: AppColors.textLink, minimumSize: const Size(0, 40)),
          icon: const Icon(Icons.sync_rounded, size: 16),
          label: T('Replace', style: AppText.caption.copyWith(color: AppColors.textLink, fontWeight: FontWeight.w700)),
        ),
      ]),
    );
  }

  @override
  void dispose() {
    _details.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: spaced([
        Row(children: [
          IconTile(Icons.warning_amber_rounded, fg: AppColors.warning, bg: AppColors.warningBg, size: 44, radius: 13),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              T('Report a problem', style: AppText.h3),
              Text(trn(context, 'Order {id} · Red Ant support will help right away.', {'id': widget.order.id}),
                  style: AppText.caption.copyWith(fontWeight: FontWeight.w400)),
            ]),
          ),
        ]),
        OptionBox(radius: 14, children: [
          for (final (i, r) in _reasons.indexed)
            RadioRow(dense: true, title: r.$1, sub: r.$2, selected: _reason == i, onTap: () => setState(() => _reason = i)),
        ]),
        TextField(
          controller: _details,
          maxLines: 2,
          style: AppText.body.copyWith(color: AppColors.textPrimary),
          decoration: InputDecoration(
            hintText: tr(context, 'Add details (optional) — e.g. rider hasn’t moved for 10 min'),
            fillColor: AppColors.bgSubtle,
          ),
        ),
        _attachment(context),
        AppButton(label: 'Send report', onPressed: () => Navigator.of(context).pop(_reasons[_reason].$1)),
      ], 14)
        ..addAll([const SizedBox(height: 12), AppButton(type: ButtonType.ghost, label: 'Cancel', onPressed: () => Navigator.of(context).pop())]));
}

// ── MO9s · Report sent ────────────────────────────────────────────
class ReportSentScreen extends StatelessWidget {
  const ReportSentScreen({super.key, required this.orderId, required this.reason});
  final String orderId, reason;

  @override
  Widget build(BuildContext context) {
    final steps = <(IconData?, Color, String, String)>[
      (Icons.check_rounded, AppColors.success, 'Report received', trn(context, '{t} · just now', {'t': nowHhmm()})),
      (Icons.schedule_rounded, AppColors.actionPrimary, 'Support is reviewing', tr(context, 'Usually replies in about 5 minutes')),
      (null, AppColors.borderDefault, 'We’ll update you here', tr(context, 'You’ll get a notification and a chat message')),
    ];
    return Scaffold(
      backgroundColor: AppColors.bgMuted,
      appBar: const MerchantBar('Report sent'),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 32), children: spaced([
        AppCard(
          radius: 18,
          padding: const EdgeInsets.all(20),
          child: Column(children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(color: AppColors.successBg, shape: BoxShape.circle),
              child: Icon(Icons.support_agent_rounded, size: 28, color: AppColors.success),
            ),
            const SizedBox(height: 12),
            T('We’re on it', style: AppText.h2, textAlign: TextAlign.center),
            const SizedBox(height: 6),
            Text(tr(context, reason), textAlign: TextAlign.center, style: AppText.label.copyWith(color: AppColors.textLink)),
            const SizedBox(height: 6),
            Text(trn(context, 'Ticket {t} · Order {id}', {'t': '#SUP-20931', 'id': orderId}),
                textAlign: TextAlign.center, style: AppText.caption.copyWith(fontWeight: FontWeight.w400)),
          ]),
        ),
        AppCard(
          radius: 18,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          child: Column(children: [
            for (final s in steps)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(children: [
                  Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: s.$1 == null ? AppColors.bgSubtle : s.$2,
                      shape: BoxShape.circle,
                      border: s.$1 == null ? Border.all(color: AppColors.borderDefault) : null,
                    ),
                    child: s.$1 == null ? null : Icon(s.$1, size: 15, color: Colors.white),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      T(s.$3, style: AppText.bodyStrong),
                      Text(s.$4, style: AppText.caption.copyWith(fontWeight: FontWeight.w400)),
                    ]),
                  ),
                ]),
              ),
          ]),
        ),
        InfoBanner(
          icon: Icons.info_outline_rounded,
          fg: AppColors.info,
          bg: AppColors.infoBg,
          text: tr(context, 'The order stays open while we sort it out. You won’t be charged for problems caused by the rider.'),
        ),
        AppButton(label: 'Back to order', onPressed: () => Navigator.of(context).pop()),
      ])
        ..addAll([const SizedBox(height: 12), AppButton(type: ButtonType.ghost, label: 'Chat with support', onPressed: () => showToast(context, 'Connecting you to Red Ant support…', icon: Icons.support_agent_rounded))])),
    );
  }
}
