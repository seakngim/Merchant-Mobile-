import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../core/i18n/tr.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/utils/responsive.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/skeleton.dart';
import '../../data/merchant_store.dart';
import 'profile_state.dart';
import 'profile_widgets.dart';

/// OH1 · Merchant — Opening hours (+ OH2 edit day sheet, OH3 add special day
/// sheet, OH1s / OH1d result toasts). Changes save as you go.
class OpeningHoursScreen extends StatelessWidget {
  const OpeningHoursScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgMuted,
      appBar: const MerchantBar('Opening hours'),
      body: LoadingGate(
        id: 'opening-hours',
        skeleton: const SectionsSkeleton(groups: [7]),
        child: ListenableBuilder(
        listenable: Listenable.merge([ProfileState.instance, MerchantStore.instance]),
        builder: (context, _) {
          final ps = ProfileState.instance;
          return ListView(
            padding: EdgeInsets.fromLTRB(Responsive.gutter(context), 14, Responsive.gutter(context), 32),
            children: [
              const _StatusCard(),
              const SizedBox(height: 12),
              GroupLabel('Weekly hours', color: AppColors.textSecondary),
              const SizedBox(height: 12),
              GroupCard(children: [
                for (final (i, d) in ps.days.indexed) _DayRow(index: i, day: d),
              ]),
              const SizedBox(height: 12),
              _boxed(SettingRow(
                title: 'Same hours every day',
                sub: 'Use Monday’s hours for the whole week',
                trailing: GreenSwitch(
                  value: ps.sameHours,
                  onChanged: (v) {
                    ps.sameHours = v;
                    if (v) ps.applySameHours();
                    ps.touch();
                    if (v) showToast(context, 'Monday’s hours now apply to every day');
                  },
                ),
              )),
              const SizedBox(height: 12),
              GroupLabel('Orders', color: AppColors.textSecondary),
              const SizedBox(height: 12),
              _boxed(SettingRow(
                title: 'Last order before closing',
                sub: 'New orders stop so the kitchen can finish',
                trailing: ValueStepper(
                  value: '${ps.lastOrderMin} ${tr(context, 'min')}',
                  onMinus: ps.lastOrderMin > 0
                      ? () {
                          ps.lastOrderMin -= 10;
                          ps.touch();
                        }
                      : null,
                  onPlus: ps.lastOrderMin < 90
                      ? () {
                          ps.lastOrderMin += 10;
                          ps.touch();
                        }
                      : null,
                ),
              )),
              const SizedBox(height: 12),
              GroupLabel('Special days', color: AppColors.textSecondary),
              const SizedBox(height: 12),
              GroupCard(children: [
                for (final s in ps.specials) _SpecialRow(day: s),
                InkWell(
                  onTap: () => _addSpecialDay(context),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(children: [
                      Container(
                        width: 34,
                        height: 30,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(color: AppColors.actionPrimarySubtle, borderRadius: BorderRadius.circular(10)),
                        child: Icon(Icons.add_rounded, size: 20, color: AppColors.textLink),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: T('Add holiday or special hours',
                            style: AppText.bodyLarge.copyWith(fontWeight: FontWeight.w600, color: AppColors.textLink)),
                      ),
                    ]),
                  ),
                ),
              ]),
              const SizedBox(height: 12),
              const InfoNote('Customers see these hours on your store page. Changes save as you go.'),
            ],
          );
        },
      ),
      ),
    );
  }

  static Widget _boxed(Widget child) => GroupCard(radius: 14, children: [child]);
}

// ── Status card ───────────────────────────────────────────────────
class _StatusCard extends StatelessWidget {
  const _StatusCard();

  @override
  Widget build(BuildContext context) {
    final store = MerchantStore.instance;
    final ps = ProfileState.instance;
    final open = store.status.name == 'open';
    final today = ps.today;
    final String title, sub;
    if (open && today.enabled) {
      title = tr(context, 'Open now');
      sub = trn(context, 'Closes at {c} · last order {l}', {'c': today.close, 'l': minusMinutes(today.close, ps.lastOrderMin)});
    } else if (open) {
      title = tr(context, 'Closed today');
      sub = tr(context, 'Today is switched off in your weekly hours');
    } else if (store.status.name == 'paused') {
      title = tr(context, 'New orders paused');
      sub = trn(context, 'Paused for {t}', {'t': tr(context, store.pausedFor)});
    } else {
      title = tr(context, 'Store closed');
      sub = tr(context, 'Customers can’t order right now');
    }
    final good = open && today.enabled;
    return AppCard(
      padding: const EdgeInsets.all(14),
      radius: 16,
      child: Row(children: [
        IconTile(Icons.schedule_rounded,
            fg: good ? AppColors.success : AppColors.warning, bg: good ? AppColors.successBg : AppColors.warningBg, size: 40, iconSize: 20, radius: 12),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Container(width: 8, height: 8, decoration: BoxDecoration(color: good ? AppColors.success : AppColors.warning, shape: BoxShape.circle)),
              const SizedBox(width: 6),
              Flexible(child: Text(title, style: AppText.bodyLarge.copyWith(fontWeight: FontWeight.w700, color: AppColors.textPrimary))),
            ]),
            const SizedBox(height: 2),
            Text(sub, style: AppText.caption.copyWith(fontWeight: FontWeight.w400)),
          ]),
        ),
        const SizedBox(width: 8),
        Material(
          color: AppColors.bgMuted,
          borderRadius: BorderRadius.circular(10),
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () {
              if (open) {
                store.pauseOrders('30 min');
                showToast(context, 'New orders paused for 30 min', icon: Icons.pause_circle_outline_rounded);
              } else {
                store.reopen();
                showToast(context, 'Store is open for orders again');
              }
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: T(open ? 'Pause' : 'Resume', style: AppText.label.copyWith(color: AppColors.textBody)),
            ),
          ),
        ),
      ]),
    );
  }
}

// ── Weekly rows ───────────────────────────────────────────────────
class _DayRow extends StatelessWidget {
  const _DayRow({required this.index, required this.day});
  final int index;
  final DayHours day;

  @override
  Widget build(BuildContext context) {
    final ps = ProfileState.instance;
    final isToday = index == ps.todayIndex;
    return InkWell(
      onTap: () => _editDay(context, index),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(tr(context, day.day), style: AppText.bodyLarge.copyWith(fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
              const SizedBox(height: 2),
              Text(
                !day.enabled
                    ? tr(context, 'Closed')
                    : day.hasBreak
                        ? trn(context, '{h} · break {b}', {'h': day.label, 'b': day.breakLabel})
                        : day.label,
                style: AppText.label.copyWith(
                  fontWeight: FontWeight.w400,
                  color: !day.enabled ? AppColors.textDisabled : (isToday ? AppColors.success : AppColors.textSecondary),
                ),
              ),
            ]),
          ),
          if (isToday) ...[
            Pill('TODAY', fg: AppColors.success, bg: AppColors.successBg, radius: 6),
            const SizedBox(width: 10),
          ],
          GreenSwitch(
            value: day.enabled,
            onChanged: (v) {
              day.enabled = v;
              ps.sameHours = false;
              ps.touch();
              showToast(context, trn(context, v ? '{d} open' : '{d} closed', {'d': tr(context, day.day)}),
                  icon: v ? Icons.check_circle : Icons.do_not_disturb_on_outlined);
            },
          ),
          const SizedBox(width: 10),
          Icon(Icons.chevron_right_rounded, size: 18, color: AppColors.textDisabled),
        ]),
      ),
    );
  }
}

class _SpecialRow extends StatelessWidget {
  const _SpecialRow({required this.day});
  final SpecialDay day;

  @override
  Widget build(BuildContext context) {
    final wd = tr(context, kDaysLong[day.date.weekday - 1]);
    final title = day.closed ? trn(context, '{d} · Closed all day', {'d': wd}) : trn(context, '{d} · Special hours {h}', {'d': wd, 'h': day.hours});
    final sub = day.closed ? trn(context, '{r} · customers see “Closed today”', {'r': tr(context, day.reason)}) : tr(context, day.reason);
    return InkWell(
      onTap: () => _removeSpecial(context, day),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(children: [
          Container(
            width: 42,
            padding: const EdgeInsets.symmetric(vertical: 5),
            decoration: BoxDecoration(color: AppColors.actionPrimarySubtle, borderRadius: BorderRadius.circular(10)),
            child: Column(children: [
              Text(tr(context, kMonthsShort[day.date.month - 1]).toUpperCase(),
                  style: AppText.overline.copyWith(fontSize: 11, letterSpacing: 0, color: AppColors.textLink)),
              Text('${day.date.day}', style: AppText.title.copyWith(color: AppColors.textLink)),
            ]),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: AppText.bodyLarge.copyWith(fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
              Text(sub, style: AppText.caption.copyWith(fontWeight: FontWeight.w400)),
            ]),
          ),
          Icon(Icons.chevron_right_rounded, size: 18, color: AppColors.textDisabled),
        ]),
      ),
    );
  }
}

String _dateLabel(BuildContext context, DateTime d) =>
    '${tr(context, kDaysShort[d.weekday - 1])} ${d.day} ${tr(context, kMonthsShort[d.month - 1])}';

Future<void> _removeSpecial(BuildContext context, SpecialDay day) async {
  final remove = await showCardSheet<bool>(
    context,
    builder: (ctx) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SheetTitleRow(
        _dateLabel(ctx, day.date),
        subtitle: day.closed ? 'Closed all day' : day.hours,
        icon: Icons.event_busy_outlined,
        translateSubtitle: day.closed,
      ),
      const SizedBox(height: 18),
      AppButton(label: 'Remove special day', type: ButtonType.destructive, icon: Icons.delete_outline_rounded, onPressed: () => Navigator.pop(ctx, true)),
      const SizedBox(height: 8),
      const SheetTextButton('Cancel'),
    ]),
  );
  if (remove == true && context.mounted) {
    final ps = ProfileState.instance;
    ps.specials.remove(day);
    ps.touch();
    showToast(context, 'Special day removed', icon: Icons.delete_outline_rounded);
  }
}

// ── OH2 · Edit day sheet ─────────────────────────────────────────
Future<void> _editDay(BuildContext context, int index) async {
  final saved = await showCardSheet<int>(context, scroll: true, builder: (ctx) => _EditDaySheet(index: index));
  if (saved != null && context.mounted) {
    final d = ProfileState.instance.days[index];
    showToast(
      context,
      saved == 1 ? trn(context, '{d} hours saved', {'d': tr(context, d.day)}) : trn(context, 'Hours saved for {n} days', {'n': saved}),
    );
  }
}

class _EditDaySheet extends StatefulWidget {
  const _EditDaySheet({required this.index});
  final int index;

  @override
  State<_EditDaySheet> createState() => _EditDaySheetState();
}

enum _Field { open, close, breakStart, breakEnd }

class _EditDaySheetState extends State<_EditDaySheet> {
  final ps = ProfileState.instance;
  late final DayHours day = ps.days[widget.index];
  late String _open = day.open;
  late String _close = day.close;
  late String? _bStart = day.breakStart;
  late String? _bEnd = day.breakEnd;
  late bool _enabled = day.enabled;
  _Field _field = _Field.open;
  late final Set<int> _apply = {widget.index};
  late FixedExtentScrollController _h;
  late FixedExtentScrollController _m;

  static const _minutes = [0, 15, 30, 45];

  bool get _hasBreak => _bStart != null && _bEnd != null;

  String _get(_Field f) => switch (f) {
        _Field.open => _open,
        _Field.close => _close,
        _Field.breakStart => _bStart ?? '14:00',
        _Field.breakEnd => _bEnd ?? '15:00',
      };

  @override
  void initState() {
    super.initState();
    _makeControllers();
  }

  void _makeControllers() {
    final p = _get(_field).split(':');
    final mi = _minutes.indexOf(int.parse(p[1]));
    _h = FixedExtentScrollController(initialItem: int.parse(p[0]));
    _m = FixedExtentScrollController(initialItem: mi < 0 ? 0 : mi);
  }

  @override
  void dispose() {
    _h.dispose();
    _m.dispose();
    super.dispose();
  }

  void _switchField(_Field f) {
    if (f == _field) return;
    final oldH = _h, oldM = _m;
    setState(() {
      _field = f;
      _makeControllers();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      oldH.dispose();
      oldM.dispose();
    });
  }

  void _setPart({int? hour, int? minute}) {
    final cur = _get(_field).split(':');
    final h = hour ?? int.parse(cur[0]);
    final m = minute ?? int.parse(cur[1]);
    final v = '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';
    setState(() {
      switch (_field) {
        case _Field.open:
          _open = v;
        case _Field.close:
          _close = v;
        case _Field.breakStart:
          _bStart = v;
        case _Field.breakEnd:
          _bEnd = v;
      }
    });
  }

  /// Adds a 1-hour break: 14:00 – 15:00 when it fits, otherwise in the
  /// middle of the day. Needs at least 2 h of opening hours.
  void _addBreak() {
    final o = toMinutes(_open), c = toMinutes(_close);
    if (c - o < 120) {
      showToast(context, 'Opening hours are too short for a break', icon: Icons.info_outline_rounded);
      return;
    }
    var start = 14 * 60;
    if (start - o < 30 || c - (start + 60) < 30) start = ((o + (c - o) ~/ 2 - 30) ~/ 15) * 15;
    setState(() {
      _bStart = fromMinutes(start);
      _bEnd = fromMinutes(start + 60);
    });
    _switchField(_Field.breakStart);
  }

  void _removeBreak() {
    setState(() {
      _bStart = null;
      _bEnd = null;
    });
    if (_field == _Field.breakStart || _field == _Field.breakEnd) _switchField(_Field.open);
  }

  /// English key of what's wrong with the times, or null.
  String? get _error {
    if (!_enabled) return null;
    final o = toMinutes(_open), c = toMinutes(_close);
    if (c <= o) return 'Closing time must be after opening time';
    if (_hasBreak) {
      final bs = toMinutes(_bStart!), be = toMinutes(_bEnd!);
      if (be <= bs) return 'Break must end after it starts';
      if (bs <= o || be >= c) return 'Break must be inside opening hours';
    }
    return null;
  }

  String _saveLabel(BuildContext context) {
    final s = _apply.toList()..sort();
    if (s.length == 1) return trn(context, 'Save for {d}', {'d': tr(context, kDaysShort[s.first])});
    final contiguous = s.last - s.first == s.length - 1;
    if (contiguous) {
      return trn(context, 'Save for {a} – {b}', {'a': tr(context, kDaysShort[s.first]), 'b': tr(context, kDaysShort[s.last])});
    }
    return trn(context, 'Save for {n} days', {'n': s.length});
  }

  void _save() {
    for (final i in _apply) {
      ps.days[i]
        ..open = _open
        ..close = _close
        ..breakStart = _bStart
        ..breakEnd = _bEnd
        ..enabled = _enabled;
    }
    if (_apply.length < 7) ps.sameHours = false;
    ps.touch();
    Navigator.pop(context, _apply.length);
  }

  Widget _timeBox(String label, _Field f, {bool compact = false}) {
    final active = _field == f;
    return Expanded(
      child: Material(
        color: AppColors.bgCanvas,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(compact ? 12 : 14),
          side: BorderSide(color: active ? AppColors.textLink : AppColors.borderDefault, width: active ? 1.5 : 1),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(compact ? 12 : 14),
          onTap: () => _switchField(f),
          child: Padding(
            padding: compact ? const EdgeInsets.fromLTRB(12, 8, 12, 8) : const EdgeInsets.fromLTRB(14, 10, 14, 10),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              T(label, style: AppText.caption.copyWith(color: AppColors.textBody)),
              Text(_get(f),
                  style: AppText.h2.copyWith(fontSize: compact ? 17 : 20, color: active ? AppColors.textLink : AppColors.textPrimary)),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _wheel(FixedExtentScrollController c, List<String> items, ValueChanged<int> onChanged, {Key? key}) => SizedBox(
        key: key,
        width: 90,
        child: CupertinoPicker(
          scrollController: c,
          itemExtent: 38,
          useMagnifier: false,
          backgroundColor: Colors.transparent,
          selectionOverlay: const SizedBox.shrink(),
          onSelectedItemChanged: onChanged,
          children: [
            for (final t in items) Center(child: Text(t, style: AppText.h2.copyWith(fontSize: 21))),
          ],
        ),
      );

  /// "+ Add a break" link, or the break card once one is added.
  Widget _breakSection(BuildContext context) {
    if (!_hasBreak) {
      return Row(children: [
        TextButton(
          onPressed: _addBreak,
          style: TextButton.styleFrom(
            foregroundColor: AppColors.actionPrimary,
            padding: const EdgeInsets.symmetric(horizontal: 4),
            minimumSize: const Size(0, 36),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: T('+ Add a break', style: AppText.label.copyWith(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.textLink)),
        ),
        const SizedBox(width: 6),
        Flexible(child: T('e.g. 14:00 – 15:00', style: AppText.label.copyWith(fontWeight: FontWeight.w400, color: AppColors.textSecondary))),
      ]);
    }
    final len = toMinutes(_bEnd!) - toMinutes(_bStart!);
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 6, 12),
      decoration: BoxDecoration(
        color: AppColors.bgSubtle,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderDefault),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Icon(Icons.free_breakfast_outlined, size: 18, color: AppColors.warning),
          const SizedBox(width: 8),
          T('Break', style: AppText.bodyStrong.copyWith(fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
          const SizedBox(width: 8),
          if (len > 0) Pill(trn(context, '{n} min', {'n': len}), fg: AppColors.warning, bg: AppColors.warningBg, radius: 6),
          const Spacer(),
          IconButton(
            tooltip: tr(context, 'Remove break'),
            onPressed: _removeBreak,
            visualDensity: VisualDensity.compact,
            icon: Icon(Icons.delete_outline_rounded, size: 20, color: AppColors.textSecondary),
          ),
        ]),
        Padding(
          padding: const EdgeInsets.only(right: 6),
          child: Row(children: [
            _timeBox('Starts', _Field.breakStart, compact: true),
            const SizedBox(width: 10),
            _timeBox('Ends', _Field.breakEnd, compact: true),
          ]),
        ),
        const SizedBox(height: 8),
        T('Customers can’t order during the break', style: AppText.caption.copyWith(fontWeight: FontWeight.w400)),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final en = Localizations.localeOf(context).languageCode == 'en';
    final error = _error;
    final lastOrder = minusMinutes(_close, ps.lastOrderMin);
    return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(tr(context, day.day), style: AppText.h3.copyWith(fontWeight: FontWeight.w800)),
            Text(
              !_enabled
                  ? tr(context, 'Closed all day')
                  : _hasBreak
                      ? trn(context, 'Customers can order {a} – {b} · break {c} – {d}', {'a': _open, 'b': lastOrder, 'c': _bStart!, 'd': _bEnd!})
                      : trn(context, 'Customers can order {a} – {b}', {'a': _open, 'b': lastOrder}),
              style: AppText.label.copyWith(fontWeight: FontWeight.w400, color: AppColors.textSecondary),
            ),
          ]),
        ),
        const SizedBox(width: 10),
        GreenSwitch(value: _enabled, onChanged: (v) => setState(() => _enabled = v)),
      ]),
      const SizedBox(height: 14),
      AnimatedOpacity(
        duration: const Duration(milliseconds: 150),
        opacity: _enabled ? 1 : 0.4,
        child: IgnorePointer(
          ignoring: !_enabled,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              _timeBox('Opens', _Field.open),
              const SizedBox(width: 10),
              _timeBox('Closes', _Field.close),
            ]),
            const SizedBox(height: 14),
            Container(
              height: 130,
              decoration: BoxDecoration(color: AppColors.bgMuted, borderRadius: BorderRadius.circular(16)),
              child: Stack(alignment: Alignment.center, children: [
                Container(
                  height: 38,
                  margin: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(color: AppColors.bgCanvas, borderRadius: BorderRadius.circular(10)),
                ),
                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  _wheel(
                    _h,
                    key: ValueKey('h${_field.name}'),
                    [for (var i = 0; i < 24; i++) i.toString().padLeft(2, '0')],
                    (i) => _setPart(hour: i),
                  ),
                  Text(':', style: AppText.h2),
                  _wheel(
                    _m,
                    key: ValueKey('m${_field.name}'),
                    [for (final m in _minutes) m.toString().padLeft(2, '0')],
                    (i) => _setPart(minute: _minutes[i]),
                  ),
                ]),
              ]),
            ),
            const SizedBox(height: 10),
            AnimatedSize(
              duration: const Duration(milliseconds: 180),
              alignment: Alignment.topCenter,
              child: _breakSection(context),
            ),
            if (error != null) ...[
              const SizedBox(height: 8),
              Row(children: [
                Icon(Icons.error_outline_rounded, size: 16, color: AppColors.textLink),
                const SizedBox(width: 6),
                Expanded(child: T(error, style: AppText.caption.copyWith(color: AppColors.textLink, fontWeight: FontWeight.w500))),
              ]),
            ],
          ]),
        ),
      ),
      const SizedBox(height: 10),
      GroupLabel('Also apply to', color: AppColors.textSecondary),
      const SizedBox(height: 10),
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        for (var i = 0; i < 7; i++)
          _DayDot(
            label: en ? kDaysShort[i][0] : tr(context, kDaysShort[i]),
            current: i == widget.index,
            selected: _apply.contains(i),
            onTap: i == widget.index
                ? null
                : () => setState(() {
                      if (!_apply.remove(i)) _apply.add(i);
                    }),
          ),
      ]),
      const SizedBox(height: 16),
      AppButton(label: _saveLabel(context), onPressed: error == null ? _save : null),
      const SizedBox(height: 8),
      const SheetTextButton('Cancel'),
    ]);
  }
}

class _DayDot extends StatelessWidget {
  const _DayDot({required this.label, required this.current, required this.selected, this.onTap});
  final String label;
  final bool current, selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final (Color bg, Color fg, Color border) = current
        ? (AppColors.bgInverse, Colors.white, AppColors.bgInverse)
        : selected
            ? (AppColors.actionPrimary, Colors.white, AppColors.actionPrimary)
            : (AppColors.bgCanvas, AppColors.textPrimary, AppColors.borderDefault);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: bg, shape: BoxShape.circle, border: Border.all(color: border)),
        child: Text(label, maxLines: 1, style: AppText.label.copyWith(fontSize: label.length > 2 ? 10 : 13, fontWeight: FontWeight.w700, color: fg)),
      ),
    );
  }
}

// ── OH3 · Add special day sheet ──────────────────────────────────
Future<void> _addSpecialDay(BuildContext context) async {
  final added = await showCardSheet<SpecialDay>(context, scroll: true, builder: (ctx) => const _AddSpecialSheet());
  if (added != null && context.mounted) {
    final ps = ProfileState.instance;
    ps.specials
      ..removeWhere((s) => DateUtils.isSameDay(s.date, added.date))
      ..add(added)
      ..sort((a, b) => a.date.compareTo(b.date));
    ps.touch();
    showToast(context, trn(context, 'Special day added · {d}', {'d': _dateLabel(context, added.date)}));
  }
}

class _AddSpecialSheet extends StatefulWidget {
  const _AddSpecialSheet();

  @override
  State<_AddSpecialSheet> createState() => _AddSpecialSheetState();
}

class _AddSpecialSheetState extends State<_AddSpecialSheet> {
  DateTime _month = DateTime(2026, 10);
  DateTime? _picked = DateTime(2026, 10, 26);
  bool _closed = true;
  String _reason = 'Holiday';

  static final _today = DateTime(2026, 9, 23);
  static const _reasons = ['Holiday', 'Staff training', 'Private event', 'Other'];
  static const _weekHead = ['Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa', 'Su'];

  void _shift(int months) => setState(() => _month = DateTime(_month.year, _month.month + months));

  Widget _cell(int day) {
    final date = DateTime(_month.year, _month.month, day);
    final past = date.isBefore(_today);
    final selected = _picked != null && DateUtils.isSameDay(_picked, date);
    final marked = ProfileState.instance.specials.any((s) => DateUtils.isSameDay(s.date, date));
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: past ? null : () => setState(() => _picked = date),
      child: Container(
        height: 36,
        alignment: Alignment.center,
        decoration: selected ? BoxDecoration(color: AppColors.actionPrimary, borderRadius: BorderRadius.circular(18)) : null,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('$day',
              style: AppText.body.copyWith(
                fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                color: selected ? Colors.white : (past ? AppColors.textDisabled : AppColors.textPrimary),
              )),
          if (marked && !selected)
            Container(width: 5, height: 5, decoration: BoxDecoration(color: AppColors.actionPrimary, shape: BoxShape.circle)),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lead = DateTime(_month.year, _month.month, 1).weekday - 1;
    final count = DateUtils.getDaysInMonth(_month.year, _month.month);
    final cells = <Widget>[
      for (var i = 0; i < lead; i++) const SizedBox(height: 36),
      for (var d = 1; d <= count; d++) _cell(d),
    ];
    while (cells.length % 7 != 0) {
      cells.add(const SizedBox(height: 36));
    }
    final picked = _picked;
    return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        Expanded(child: T('Add special day', style: AppText.h3.copyWith(fontWeight: FontWeight.w800))),
        _arrow(Icons.chevron_left_rounded, 'Previous month', _month.isAfter(DateTime(_today.year, _today.month)) ? () => _shift(-1) : null),
        Text('${tr(context, kMonthsLong[_month.month - 1])} ${_month.year}', style: AppText.bodyStrong),
        _arrow(Icons.chevron_right_rounded, 'Next month', () => _shift(1)),
      ]),
      const SizedBox(height: 8),
      Row(children: [
        for (final h in _weekHead)
          Expanded(child: Center(child: Text(tr(context, h), style: AppText.caption.copyWith(fontSize: 11)))),
      ]),
      const SizedBox(height: 6),
      for (var r = 0; r < cells.length ~/ 7; r++)
        Padding(
          padding: const EdgeInsets.only(bottom: 2),
          child: Row(children: [for (var c = 0; c < 7; c++) Expanded(child: cells[r * 7 + c])]),
        ),
      const SizedBox(height: 10),
      GroupCard(children: [
        _radio(
          'Closed all day',
          picked == null
              ? tr(context, 'Customers see “Closed today”')
              : trn(context, 'Customers see “Closed today” on {d}', {'d': _dateLabel(context, picked)}),
          _closed,
          () => setState(() => _closed = true),
        ),
        _radio('Special hours', tr(context, 'e.g. open 10:00 – 16:00'), !_closed, () => setState(() => _closed = false)),
      ]),
      const SizedBox(height: 14),
      GroupLabel('Reason', color: AppColors.textSecondary),
      const SizedBox(height: 10),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final r in _reasons) ToggleChip(label: r, selected: _reason == r, check: false, onTap: () => setState(() => _reason = r)),
      ]),
      const SizedBox(height: 16),
      AppButton(
        label: picked == null ? 'Pick a date' : trn(context, 'Add {d}', {'d': _dateLabel(context, picked)}),
        onPressed: picked == null ? null : () => Navigator.pop(context, SpecialDay(date: picked, closed: _closed, reason: _reason)),
      ),
      const SizedBox(height: 8),
      const SheetTextButton('Cancel'),
    ]);
  }

  Widget _arrow(IconData icon, String tip, VoidCallback? onTap) => IconButton(
        onPressed: onTap,
        tooltip: tr(context, tip),
        visualDensity: VisualDensity.compact,
        icon: Icon(icon, size: 20, color: onTap == null ? AppColors.textDisabled : AppColors.textBody),
      );

  Widget _radio(String title, String sub, bool on, VoidCallback onTap) => Material(
        color: AppColors.bgCanvas,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(children: [
              Icon(on ? Icons.radio_button_checked : Icons.radio_button_off, size: 22, color: on ? AppColors.textLink : AppColors.borderStrong),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  T(title, style: AppText.bodyLarge.copyWith(fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                  Text(sub, style: AppText.caption.copyWith(fontWeight: FontWeight.w400)),
                ]),
              ),
            ]),
          ),
        ),
      );
}
