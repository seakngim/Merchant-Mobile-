import 'package:flutter/material.dart';

import '../../core/i18n/tr.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/common.dart';
import '../../data/merchant_store.dart';
import 'promo_widgets.dart';
import 'promotions_state.dart';

/// Card sheets for Promotions: MQ4t Starts, MQ4e Ends, MQ4l Limit per customer,
/// MQ7 End promotion and Cancel promotion confirmations.

DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);
DateTime _at(DateTime day, int h, [int m = 0]) => DateTime(day.year, day.month, day.day, h, m);

/// Next given weekday (1 = Mon … 7 = Sun) strictly after [from]'s date, or the same date if [inclusive].
DateTime _nextWeekday(DateTime from, int weekday, {bool inclusive = false}) {
  var d = _dateOnly(from);
  if (!inclusive) d = d.add(const Duration(days: 1));
  while (d.weekday != weekday) {
    d = d.add(const Duration(days: 1));
  }
  return d;
}

/// Default start for a new promotion: the coming Saturday, 08:00.
DateTime defaultPromoStart() => _at(_nextWeekday(PromotionsState.now, DateTime.saturday), 8);

/// Default end: the Sunday after the start, 21:00.
DateTime defaultPromoEnd(DateTime start) => _at(_nextWeekday(start, DateTime.sunday, inclusive: true), 21);

// ── MQ4t · Starts ────────────────────────────────────────────────
Future<DateTime?> showPromoStartSheet(BuildContext context, DateTime current) =>
    showCardSheet<DateTime>(context, scroll: true, builder: (ctx) => _DateTimeSheet(start: true, initial: current));

/// Result of the Ends sheet: [value] null means "No end date".
class PromoEndPick {
  const PromoEndPick(this.value);
  final DateTime? value;
}

// ── MQ4e · Ends ──────────────────────────────────────────────────
Future<PromoEndPick?> showPromoEndSheet(BuildContext context, {required DateTime start, DateTime? current}) =>
    showCardSheet<PromoEndPick>(context,
        scroll: true, builder: (ctx) => _DateTimeSheet(start: false, initial: current, rangeStart: start));

class _DateTimeSheet extends StatefulWidget {
  const _DateTimeSheet({required this.start, this.initial, this.rangeStart});
  final bool start;
  final DateTime? initial;
  final DateTime? rangeStart;

  @override
  State<_DateTimeSheet> createState() => _DateTimeSheetState();
}

class _DateTimeSheetState extends State<_DateTimeSheet> {
  final now = PromotionsState.now;
  late DateTime _month;
  late DateTime _day;
  late int _h, _m;
  bool _now = false;
  bool _noEnd = false;

  List<int> get _hours => widget.start ? const [7, 8, 9, 10, 11] : const [18, 19, 20, 21, 22];

  @override
  void initState() {
    super.initState();
    final init = widget.initial ?? (widget.start ? defaultPromoStart() : null);
    _noEnd = !widget.start && init == null;
    final v = init ?? defaultPromoEnd(widget.rangeStart ?? now);
    _day = _dateOnly(v);
    _h = v.hour;
    _m = v.minute;
    _month = DateTime(v.year, v.month);
    _now = widget.start && !v.isAfter(now);
  }

  DateTime get _value => _now ? now : _at(_day, _h, _m);

  DateTime get _minDay => _dateOnly(widget.start ? now : (widget.rangeStart ?? now));

  void _set(DateTime v, {bool isNow = false, bool noEnd = false}) => setState(() {
        _day = _dateOnly(v);
        _h = v.hour;
        _m = v.minute;
        _month = DateTime(v.year, v.month);
        _now = isNow;
        _noEnd = noEnd;
      });

  Future<void> _custom() async {
    final t = await showTimePicker(context: context, initialTime: TimeOfDay(hour: _h, minute: _m));
    if (t != null && mounted) {
      setState(() {
        _h = t.hour;
        _m = t.minute;
        _now = false;
        _noEnd = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final start = widget.rangeStart ?? now;
    final v = _value;
    final List<(String, DateTime?, bool)> presets = widget.start
        ? [
            ('Now', now, true),
            ('Tomorrow 08:00', _at(_dateOnly(now).add(const Duration(days: 1)), 8), false),
            ('Sat 08:00', defaultPromoStart(), false),
          ]
        : [
            ('End of day', _at(_dateOnly(start), 23, 59), false),
            ('Sun 21:00', defaultPromoEnd(start), false),
            ('In 7 days', start.add(const Duration(days: 7)), false),
            ('No end date', null, false),
          ];
    final invalid = !widget.start && !_noEnd && !v.isAfter(start);
    final customTime = !_hours.contains(_h) || _m != 0;

    final label = widget.start
        ? '${tr(context, 'Set start')} · ${_now ? tr(context, 'Now') : fmtDayTimeComma(context, v)}'
        : '${tr(context, 'Set end')} · ${_noEnd ? tr(context, 'No end date') : fmtDayTimeComma(context, v)}';

    return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      PromoSheetTitle(
        title: widget.start ? 'Starts' : 'Ends',
        subtitle: widget.start ? 'When customers can start using the deal.' : 'The deal switches off automatically at this time.',
        icon: Icons.calendar_today_outlined,
      ),
      const SizedBox(height: 14),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final (l, d, isNow) in presets)
          PromoChip(
            l,
            small: true,
            selected: d == null ? _noEnd : (isNow ? _now : (!_now && !_noEnd && d == v)),
            onTap: () => d == null ? setState(() => _noEnd = true) : _set(d, isNow: isNow),
          ),
      ]),
      const SizedBox(height: 14),
      _Calendar(
        month: _month,
        selected: _noEnd ? null : _dateOnly(v),
        rangeStart: widget.start ? null : _dateOnly(start),
        minDay: _minDay,
        today: _dateOnly(now),
        onMonth: (m) => setState(() => _month = m),
        onPick: (d) => setState(() {
          _day = d;
          _now = false;
          _noEnd = false;
        }),
      ),
      const SizedBox(height: 14),
      if (widget.start) ...[
        Text(tr(context, 'Time').toUpperCase(), style: AppText.overline.copyWith(color: AppColors.textDisabled, letterSpacing: 0.6)),
        const SizedBox(height: 10),
      ],
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final h in _hours)
          PromoChip(
            '${h.toString().padLeft(2, '0')}:00',
            translate: false,
            small: true,
            selected: !_now && !_noEnd && _h == h && _m == 0,
            onTap: () => setState(() {
              _h = h;
              _m = 0;
              _now = false;
              _noEnd = false;
            }),
          ),
        PromoChip(
          customTime && !_now && !_noEnd ? fmtTime(v) : tr(context, 'Custom…'),
          translate: false,
          small: true,
          selected: customTime && !_now && !_noEnd,
          onTap: _custom,
        ),
      ]),
      if (!widget.start) ...[
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(color: AppColors.bgSubtle, borderRadius: BorderRadius.circular(12)),
          child: Row(children: [
            Icon(Icons.schedule_rounded, size: 18, color: AppColors.textSecondary),
            const SizedBox(width: 8),
            T('Runs for', style: AppText.label.copyWith(color: AppColors.textSecondary, fontWeight: FontWeight.w500)),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                _noEnd
                    ? tr(context, 'Until you end it')
                    : invalid
                        ? tr(context, 'Pick a time after the start')
                        : _runsFor(context, start, v),
                textAlign: TextAlign.right,
                style: AppText.label.copyWith(color: invalid ? AppColors.danger : AppColors.textPrimary),
              ),
            ),
          ]),
        ),
      ],
      const SizedBox(height: 16),
      AppButton(
        label: label,
        onPressed: invalid
            ? null
            : () => Navigator.pop(context, widget.start ? v : PromoEndPick(_noEnd ? null : v)),
      ),
    ]);
  }

  String _runsFor(BuildContext c, DateTime a, DateTime b) {
    final d = b.difference(a);
    final len = d.inHours < 72
        ? trn(c, '{n} hours', {'n': d.inHours})
        : trn(c, '{n} days', {'n': (d.inHours / 24).round()});
    return '$len · ${weekdayShort(c, a)} ${fmtTime(a)} → ${weekdayShort(c, b)} ${fmtTime(b)}';
  }
}

/// Month calendar (Figma "Calendar": 7 columns, 40-high days, red selected circle).
class _Calendar extends StatelessWidget {
  const _Calendar({
    required this.month,
    required this.selected,
    required this.minDay,
    required this.today,
    required this.onMonth,
    required this.onPick,
    this.rangeStart,
  });
  final DateTime month;
  final DateTime? selected, rangeStart;
  final DateTime minDay, today;
  final ValueChanged<DateTime> onMonth, onPick;

  @override
  Widget build(BuildContext context) {
    final first = DateTime(month.year, month.month);
    final daysIn = DateTime(month.year, month.month + 1, 0).day;
    final lead = first.weekday - 1;
    final cells = <DateTime?>[
      for (var i = 0; i < lead; i++) null,
      for (var d = 1; d <= daysIn; d++) DateTime(month.year, month.month, d),
    ];
    while (cells.length % 7 != 0) {
      cells.add(null);
    }
    final canPrev = DateTime(month.year, month.month).isAfter(DateTime(minDay.year, minDay.month));

    Widget cell(DateTime? d) {
      if (d == null) return const Expanded(child: SizedBox(height: 40));
      final disabled = d.isBefore(minDay);
      final isSel = selected != null && d == selected;
      final inRange = rangeStart != null && selected != null && !d.isBefore(rangeStart!) && !d.isAfter(selected!) && rangeStart != selected;
      final isRangeStart = inRange && d == rangeStart;
      final style = AppText.bodyStrong.copyWith(
        fontWeight: isSel || d == today ? FontWeight.w700 : FontWeight.w500,
        color: isSel
            ? Colors.white
            : disabled
                ? AppColors.textDisabled
                : isRangeStart
                    ? AppColors.actionPrimary
                    : AppColors.textPrimary,
      );
      return Expanded(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: disabled ? null : () => onPick(d),
          child: SizedBox(
            height: 40,
            child: Stack(alignment: Alignment.center, children: [
              if (inRange)
                Positioned.fill(
                  top: 2,
                  bottom: 2,
                  child: Container(
                    decoration: BoxDecoration(
                      color: AppColors.actionPrimarySubtle,
                      borderRadius: BorderRadius.horizontal(
                        left: Radius.circular(isRangeStart ? 18 : 0),
                        right: Radius.circular(isSel ? 18 : 0),
                      ),
                    ),
                  ),
                ),
              if (isSel)
                Container(width: 36, height: 36, decoration: BoxDecoration(color: AppColors.actionPrimary, shape: BoxShape.circle)),
              Text('${d.day}', style: style),
            ]),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(8, 10, 8, 10),
      decoration: BoxDecoration(border: Border.all(color: AppColors.borderDefault), borderRadius: BorderRadius.circular(16)),
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 0, 0, 6),
          child: Row(children: [
            Expanded(child: Text(monthYear(context, month), style: AppText.bodyStrong.copyWith(fontSize: 15, fontWeight: FontWeight.w700))),
            IconButton(
              tooltip: tr(context, 'Previous month'),
              visualDensity: VisualDensity.compact,
              onPressed: canPrev ? () => onMonth(DateTime(month.year, month.month - 1)) : null,
              icon: Icon(Icons.chevron_left_rounded, color: canPrev ? AppColors.textPrimary : AppColors.textDisabled),
            ),
            IconButton(
              tooltip: tr(context, 'Next month'),
              visualDensity: VisualDensity.compact,
              onPressed: () => onMonth(DateTime(month.year, month.month + 1)),
              icon: Icon(Icons.chevron_right_rounded, color: AppColors.textPrimary),
            ),
          ]),
        ),
        Row(children: [
          for (var i = 0; i < 7; i++)
            Expanded(
              child: SizedBox(
                height: 26,
                child: Center(
                  child: Text(weekdayLetter(context, i), style: AppText.overline.copyWith(color: AppColors.textDisabled, letterSpacing: 0)),
                ),
              ),
            ),
        ]),
        for (var r = 0; r < cells.length / 7; r++) Row(children: [for (var c = 0; c < 7; c++) cell(cells[r * 7 + c])]),
      ]),
    );
  }
}

// ── MQ4l · Limit per customer ────────────────────────────────────
Future<(int, bool)?> showPromoLimitSheet(BuildContext context, {required int limit, required bool cap}) =>
    showCardSheet<(int, bool)>(context, scroll: true, builder: (ctx) => _LimitSheet(limit: limit, cap: cap));

class _LimitSheet extends StatefulWidget {
  const _LimitSheet({required this.limit, required this.cap});
  final int limit;
  final bool cap;

  @override
  State<_LimitSheet> createState() => _LimitSheetState();
}

class _LimitSheetState extends State<_LimitSheet> {
  late int _limit = widget.limit;
  late bool _cap = widget.cap;

  static const _options = [
    (1, '1 use', 'Best for first-order or big discounts'),
    (2, '2 uses', 'e.g. once each day of the weekend'),
    (5, '5 uses', 'For regulars during the whole promotion'),
    (0, 'Unlimited', 'Any order that qualifies gets the deal'),
  ];

  @override
  Widget build(BuildContext context) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const PromoSheetTitle(
          title: 'Limit per customer',
          subtitle: 'How many times one customer can use this deal.',
          icon: Icons.person_outline_rounded,
        ),
        const SizedBox(height: 14),
        AppCard(
          radius: 16,
          padding: EdgeInsets.zero,
          child: Column(children: [
            for (var i = 0; i < _options.length; i++)
              _radioRow(_options[i], last: i == _options.length - 1),
          ]),
        ),
        const SizedBox(height: 14),
        AppCard(
          radius: 16,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          onTap: () => setState(() => _cap = !_cap),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                T('Stop after 100 redemptions', style: AppText.bodyStrong.copyWith(fontSize: 15)),
                const SizedBox(height: 2),
                T('Caps what the promotion can cost you', style: AppText.caption.copyWith(fontWeight: FontWeight.w400)),
              ]),
            ),
            const SizedBox(width: 12),
            Switch(
              value: _cap,
              onChanged: (v) => setState(() => _cap = v),
              activeTrackColor: AppColors.success,
              inactiveTrackColor: AppColors.borderStrong,
              inactiveThumbColor: Colors.white,
              trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
            ),
          ]),
        ),
        const SizedBox(height: 16),
        AppButton(label: 'Done', onPressed: () => Navigator.pop(context, (_limit, _cap))),
      ]);

  Widget _radioRow((int, String, String) o, {required bool last}) {
    final on = _limit == o.$1;
    return Material(
      color: on ? AppColors.actionPrimarySubtle : AppColors.bgCanvas,
      child: InkWell(
        onTap: () => setState(() => _limit = o.$1),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(border: last ? null : Border(bottom: BorderSide(color: AppColors.borderDefault))),
          child: Row(children: [
            Icon(on ? Icons.radio_button_checked : Icons.radio_button_off,
                size: 22, color: on ? AppColors.actionPrimary : AppColors.borderStrong),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                T(o.$2, style: AppText.bodyStrong.copyWith(fontSize: 15)),
                const SizedBox(height: 2),
                T(o.$3, style: AppText.caption.copyWith(fontWeight: FontWeight.w400)),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

// ── MQ7 · End promotion (card) ───────────────────────────────────
Future<bool> showEndPromotionSheet(BuildContext context, Promotion p) async {
  final today = p.startedNow ? 'So far today: {o} orders · {s} sales · {d}' : 'So far: {o} orders · {s} sales · {d}';
  final third = p.type == PromoType.freeDelivery
      ? '{v} delivery covered'
      : p.type == PromoType.buyXGetY
          ? '{v} given free'
          : '{v} discount given';
  final r = await showCardSheet<bool>(
    context,
    builder: (ctx) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      PromoSheetTitle(
        title: trn(ctx, 'End “{name}”?', {'name': p.name}),
        translateTitle: false,
        subtitle: 'It stops right away and moves to Ended. You can run it again later.',
        icon: Icons.cancel_outlined,
      ),
      const SizedBox(height: 14),
      PromoNote(
        text: trn(ctx, today, {
          'o': p.orders,
          's': money(p.sales),
          'd': trn(ctx, third, {'v': money(p.discount)}),
        }),
        icon: Icons.info_outline_rounded,
        fg: AppColors.textSecondary,
        bg: AppColors.bgSubtle,
      ),
      const SizedBox(height: 16),
      AppButton(label: 'End promotion', onPressed: () => Navigator.pop(ctx, true)),
      const SizedBox(height: 6),
      PromoLinkButton('Keep running', height: 48, onTap: () => Navigator.pop(ctx, false)),
    ]),
  );
  return r ?? false;
}

// ── MQ7 · Cancel promotion (card) ────────────────────────────────
Future<bool> showCancelPromotionSheet(BuildContext context, Promotion p) async {
  final r = await showCardSheet<bool>(
    context,
    builder: (ctx) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      PromoSheetTitle(
        title: trn(ctx, 'Cancel “{name}”?', {'name': p.name}),
        translateTitle: false,
        subtitle: 'It won’t start and customers won’t see it.',
        icon: Icons.cancel_outlined,
      ),
      const SizedBox(height: 16),
      AppButton(label: 'Cancel promotion', onPressed: () => Navigator.pop(ctx, true)),
      const SizedBox(height: 6),
      PromoLinkButton('Keep it', height: 48, onTap: () => Navigator.pop(ctx, false)),
    ]),
  );
  return r ?? false;
}
