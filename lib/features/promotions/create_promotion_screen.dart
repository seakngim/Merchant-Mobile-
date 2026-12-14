import 'package:flutter/material.dart';

import '../../core/i18n/tr.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/common.dart';
import '../../data/merchant_store.dart';
import 'choose_items_screen.dart';
import 'promo_sheets.dart';
import 'promo_widgets.dart';
import 'promotions_screen.dart';
import 'promotions_state.dart';

/// MQ4 · Create promotion — % off (default), $ off (MQ4b), Free delivery (MQ4c),
/// Buy X get Y (MQ4d); Choose items (MQ4i → MQ4k); Starts / Ends / Limit sheets.
///
/// [editId] edits an existing promotion ("Edit promotion" on MQ7).
/// [copyFromId] pre-fills from an ended one ("Run again").
/// [openListOnPublish]: when pushed from outside MQ3 (dashboard quick action),
/// publishing replaces this screen with [PromotionsScreen]; otherwise it pops back to MQ3.
class CreatePromotionScreen extends StatefulWidget {
  const CreatePromotionScreen({super.key, this.editId, this.copyFromId, this.openListOnPublish = false});
  final String? editId, copyFromId;
  final bool openListOnPublish;

  @override
  State<CreatePromotionScreen> createState() => _CreatePromotionScreenState();
}

class _CreatePromotionScreenState extends State<CreatePromotionScreen> {
  final _name = TextEditingController();
  final _value = TextEditingController();
  final _min = TextEditingController();

  PromoType _type = PromoType.percent;
  String _scope = 'Cakes';
  Set<String> _items = {};
  int _buy = 2, _get = 1;
  PromoReward _reward = PromoReward.cheapestFree;
  late DateTime _start;
  DateTime? _end;
  int _limit = 1;
  bool _cap = false;
  bool _tried = false;
  String _defaultName = '';

  Promotion? get _editing => widget.editId == null ? null : PromotionsState.instance.byId(widget.editId!);

  @override
  void initState() {
    super.initState();
    _start = defaultPromoStart();
    _end = defaultPromoEnd(_start);
    final src = _editing ?? (widget.copyFromId == null ? null : PromotionsState.instance.byId(widget.copyFromId!));
    if (src != null) {
      _type = src.type;
      _name.text = src.name;
      _value.text = _fmtValue(src.type, src.value);
      _min.text = src.minOrder > 0 ? src.minOrder.toStringAsFixed(2) : '';
      _scope = src.scope;
      _items = {...src.itemIds};
      _buy = src.buyQty;
      _get = src.getQty;
      _reward = src.reward;
      _limit = src.limit;
      _cap = src.cap100;
      if (_editing != null) {
        _start = src.start;
        _end = src.end;
      }
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_name.text.isEmpty && _editing == null && widget.copyFromId == null) _applyTypeDefaults(PromoType.percent);
  }

  @override
  void dispose() {
    _name.dispose();
    _value.dispose();
    _min.dispose();
    super.dispose();
  }

  String _fmtValue(PromoType t, double v) =>
      t == PromoType.percent ? (v == v.roundToDouble() ? '${v.toInt()}' : '$v') : v.toStringAsFixed(2);

  /// Figma defaults per type (MQ4 / MQ4b / MQ4c / MQ4d).
  void _applyTypeDefaults(PromoType t) {
    final (name, value, min, scope) = switch (t) {
      PromoType.percent => ('Weekend cake deal', '15', '10.00', 'Cakes'),
      PromoType.amount => ('Weekend \$2 off cakes', '2.00', '10.00', 'Cakes'),
      PromoType.freeDelivery => ('Free delivery weekend', '2.00', '15.00', scopeWholeMenu),
      PromoType.buyXGetY => ('Buy 2 pastries, get 1 free', '', '', 'Pastries'),
    };
    final rename = _name.text.isEmpty || _name.text == _defaultName;
    _type = t;
    if (rename) {
      _defaultName = tr(context, name);
      _name.text = _defaultName;
    }
    _value.text = value;
    _min.text = min;
    if (_scope != scopeItems) _scope = scope;
    _tried = false;
  }

  double get _v => double.tryParse(_value.text.replaceAll(',', '.').replaceAll('\$', '').trim()) ?? 0;
  double get _m => double.tryParse(_min.text.replaceAll(',', '.').replaceAll('\$', '').trim()) ?? 0;

  String? get _nameError => _name.text.trim().isEmpty ? 'Give your promotion a name' : null;

  String? get _valueError {
    if (_type == PromoType.buyXGetY) return null;
    if (_v <= 0) return _type == PromoType.freeDelivery ? 'Enter an amount' : 'Enter a discount';
    if (_type == PromoType.percent && _v > 90) return 'Max 90%';
    return null;
  }

  /// Draft promotion built from the form (preview + publish).
  Promotion _draft(String id) => Promotion(
        id: id,
        name: _name.text.trim(),
        type: _type,
        value: _type == PromoType.buyXGetY ? 0 : _v,
        minOrder: _type == PromoType.buyXGetY ? 0 : _m,
        scope: _scope,
        itemIds: _scope == scopeItems ? _items.toList() : [],
        start: _start,
        end: _end,
        limit: _limit,
        cap100: _cap,
        buyQty: _buy,
        getQty: _get,
        reward: _reward,
      );

  Future<void> _chooseItems() async {
    final r = await Navigator.push<Set<String>>(
        context, MaterialPageRoute(builder: (_) => ChooseItemsScreen(selected: _scope == scopeItems ? _items : {})));
    if (r != null && r.isNotEmpty && mounted) {
      setState(() {
        _items = r;
        _scope = scopeItems;
      });
    }
  }

  Future<void> _pickStart() async {
    final r = await showPromoStartSheet(context, _start);
    if (r == null || !mounted) return;
    setState(() {
      _start = r;
      if (_end != null && !_end!.isAfter(_start)) _end = defaultPromoEnd(_start);
    });
  }

  Future<void> _pickEnd() async {
    final r = await showPromoEndSheet(context, start: _start, current: _end);
    if (r != null && mounted) setState(() => _end = r.value);
  }

  Future<void> _pickLimit() async {
    final r = await showPromoLimitSheet(context, limit: _limit, cap: _cap);
    if (r != null && mounted) {
      setState(() {
        _limit = r.$1;
        _cap = r.$2;
      });
    }
  }

  void _publish() {
    setState(() => _tried = true);
    if (_nameError != null || _valueError != null) {
      showToast(context, 'Check the highlighted fields', icon: Icons.error_outline_rounded);
      return;
    }
    final s = PromotionsState.instance;
    final editing = _editing;
    if (editing != null) {
      final d = _draft(editing.id);
      editing
        ..name = d.name
        ..type = d.type
        ..value = d.value
        ..minOrder = d.minOrder
        ..scope = d.scope
        ..itemIds = d.itemIds
        ..start = d.start
        ..end = d.end
        ..limit = d.limit
        ..cap100 = d.cap100
        ..buyQty = d.buyQty
        ..getQty = d.getQty
        ..reward = d.reward;
      if (editing.scope != 'Pastries' || editing.type != PromoType.percent) editing.appliesNote = null;
      if (editing.status == PromoStatus.scheduled && !editing.start.isAfter(PromotionsState.now)) {
        s.startNow(editing.id);
      } else {
        s.touch();
      }
      showToast(context, 'Changes saved');
      Navigator.pop(context);
      return;
    }
    final p = _draft(s.nextId());
    s.add(p);
    showToast(
      context,
      p.status == PromoStatus.active
          ? tr(context, 'Promotion is live')
          : trn(context, 'Promotion scheduled for {d}', {'d': fmtDay(context, p.start)}),
    );
    if (widget.openListOnPublish) {
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const PromotionsScreen()));
    } else {
      Navigator.pop(context, p.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cats = <String>{for (final p in MerchantStore.instance.products) p.category};
    final scopes = [scopeWholeMenu, if (cats.contains('Cakes')) 'Cakes', if (cats.contains('Pastries')) 'Pastries'];
    final startsNow = !_start.isAfter(PromotionsState.now);
    final cta = _editing != null ? 'Save changes' : (startsNow ? 'Start promotion' : 'Schedule promotion');

    return Scaffold(
      backgroundColor: AppColors.bgMuted,
      appBar: MerchantBar(_editing != null ? 'Edit promotion' : 'Create promotion'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        children: [
          const PromoSectionLabel('Type'),
          const SizedBox(height: 12),
          _typeGrid(),
          const SizedBox(height: 12),
          AppTextField(
            label: 'Promotion name',
            controller: _name,
            hint: 'e.g. Weekend cake deal',
            helper: _tried && _nameError != null ? null : 'Customers see this on your store page',
            error: _tried ? _nameError : null,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 12),
          if (_type == PromoType.buyXGetY) ..._bxgyFields() else _valueRow(),
          if (_type == PromoType.freeDelivery) ...[
            const SizedBox(height: 12),
            PromoNote(
              text: trn(context, 'Customers pay \$0 delivery. Red Ant charges you the fee, up to {v} per order — anything above that the customer pays.',
                  {'v': money(_v)}),
              icon: Icons.info_outline_rounded,
              fg: AppColors.info,
              bg: AppColors.infoBg,
            ),
          ],
          const SizedBox(height: 12),
          const PromoSectionLabel('Applies to'),
          const SizedBox(height: 12),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final sc in scopes)
              PromoChip(sc, selected: _scope == sc, onTap: () => setState(() => _scope = sc)),
            if (_scope == scopeItems)
              Material(
                color: AppColors.actionPrimarySubtle,
                shape: StadiumBorder(side: BorderSide(color: AppColors.textLink)),
                child: InkWell(
                  customBorder: const StadiumBorder(),
                  onTap: _chooseItems,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Text(
                          _items.length == 1
                              ? tr(context, '1 item selected')
                              : trn(context, '{n} items selected', {'n': _items.length}),
                          style: AppText.label.copyWith(color: AppColors.textLink)),
                      const SizedBox(width: 4),
                      Icon(Icons.check_rounded, size: 14, color: AppColors.textLink),
                    ]),
                  ),
                ),
              )
            else
              PromoChip('Choose items…', selected: false, onTap: _chooseItems),
          ]),
          const SizedBox(height: 12),
          const PromoSectionLabel('Schedule'),
          const SizedBox(height: 12),
          AppCard(
            radius: 16,
            padding: EdgeInsets.zero,
            child: Column(children: [
              _scheduleRow(Icons.calendar_today_outlined, 'Starts', startsNow ? tr(context, 'Now') : fmtDayTime(context, _start), _pickStart),
              _scheduleRow(Icons.calendar_today_outlined, 'Ends', _end == null ? tr(context, 'No end date') : fmtDayTime(context, _end!), _pickEnd),
              _scheduleRow(Icons.person_outline_rounded, 'Limit per customer', limitText(context, _limit), _pickLimit, last: true),
            ]),
          ),
          const SizedBox(height: 12),
          _preview(),
          const SizedBox(height: 12),
          AppButton(label: cta, onPressed: _publish),
        ],
      ),
    );
  }

  Widget _typeGrid() {
    Widget tile(PromoType t, String label) {
      final on = _type == t;
      return Expanded(
        child: Material(
          color: on ? AppColors.actionPrimarySubtle : AppColors.bgCanvas,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: on ? AppColors.textLink : AppColors.borderDefault, width: on ? 1.5 : 1),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: on ? null : () => setState(() => _applyTypeDefaults(t)),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
              child: Column(children: [
                Icon(promoTypeIcon(t), size: 20, color: on ? AppColors.textLink : AppColors.textSecondary),
                const SizedBox(height: 6),
                Text(tr(context, label),
                    style: AppText.bodyStrong.copyWith(color: on ? AppColors.textLink : AppColors.textPrimary),
                    textAlign: TextAlign.center),
              ]),
            ),
          ),
        ),
      );
    }

    return Column(children: [
      Row(children: [tile(PromoType.percent, '% off'), const SizedBox(width: 8), tile(PromoType.amount, '\$ off')]),
      const SizedBox(height: 8),
      Row(children: [tile(PromoType.freeDelivery, 'Free delivery'), const SizedBox(width: 8), tile(PromoType.buyXGetY, 'Buy X get Y')]),
    ]);
  }

  Widget _valueRow() {
    final (label, icon, money$) = switch (_type) {
      PromoType.percent => ('Discount (%)', Icons.card_giftcard_outlined, false),
      PromoType.amount => ('Discount (\$)', Icons.account_balance_wallet_outlined, true),
      _ => ('You cover up to', Icons.local_shipping_outlined, true),
    };
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Expanded(
        child: AppTextField(
          label: label,
          controller: _value,
          icon: icon,
          prefixText: money$ ? '\$' : null,
          keyboard: const TextInputType.numberWithOptions(decimal: true),
          error: _tried ? _valueError : null,
          onChanged: (_) => setState(() {}),
        ),
      ),
      const SizedBox(width: 10),
      Expanded(
        child: AppTextField(
          label: 'Min. order',
          controller: _min,
          icon: Icons.account_balance_wallet_outlined,
          prefixText: '\$',
          hint: '0.00',
          keyboard: const TextInputType.numberWithOptions(decimal: true),
          onChanged: (_) => setState(() {}),
        ),
      ),
    ]);
  }

  List<Widget> _bxgyFields() => [
        Row(children: [
          Expanded(
            child: _countField('Customer buys', Icons.inventory_2_outlined, _buy,
                (v) => setState(() => _buy = v.clamp(1, 10))),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _countField('Gets free', Icons.card_giftcard_outlined, _get,
                (v) => setState(() => _get = v.clamp(1, 5))),
          ),
        ]),
        const SizedBox(height: 12),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final (r, l) in const [
            (PromoReward.cheapestFree, 'Cheapest item free'),
            (PromoReward.sameFree, 'Same item free'),
            (PromoReward.halfThird, '50% off 3rd'),
          ])
            PromoChip(l, small: true, selected: _reward == r, onTap: () => setState(() => _reward = r)),
        ]),
      ];

  /// "Customer buys [📦 2 items  − +]" box.
  Widget _countField(String label, IconData icon, int value, ValueChanged<int> onChanged) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
          padding: const EdgeInsets.only(left: 2, bottom: 6),
          child: T(label, style: AppText.label.copyWith(color: AppColors.textBody)),
        ),
        Container(
          height: 52,
          padding: const EdgeInsets.only(left: 14, right: 4),
          decoration: BoxDecoration(
            color: AppColors.bgCanvas,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.borderDefault),
          ),
          child: Row(children: [
            Icon(icon, size: 20, color: AppColors.textSecondary),
            const SizedBox(width: 10),
            Expanded(
              child: Text(value == 1 ? tr(context, '1 item') : trn(context, '{n} items', {'n': value}),
                  style: AppText.bodyLarge.copyWith(color: AppColors.textPrimary, fontWeight: FontWeight.w500),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis),
            ),
            _miniBtn(Icons.remove_rounded, 'Less', () => onChanged(value - 1)),
            _miniBtn(Icons.add_rounded, 'More', () => onChanged(value + 1)),
          ]),
        ),
      ]);

  Widget _miniBtn(IconData icon, String tip, VoidCallback onTap) => IconButton(
        tooltip: tr(context, tip),
        visualDensity: VisualDensity.compact,
        constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
        padding: EdgeInsets.zero,
        onPressed: onTap,
        icon: Icon(icon, size: 18, color: AppColors.textPrimary),
      );

  Widget _scheduleRow(IconData icon, String label, String value, VoidCallback onTap, {bool last = false}) => InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
          decoration: BoxDecoration(border: last ? null : Border(bottom: BorderSide(color: AppColors.borderDefault))),
          child: Row(children: [
            Icon(icon, size: 18, color: AppColors.textSecondary),
            const SizedBox(width: 12),
            Expanded(child: T(label, style: AppText.body.copyWith(fontWeight: FontWeight.w500))),
            Text(value, style: AppText.bodyStrong),
            const SizedBox(width: 8),
            Icon(Icons.chevron_right_rounded, size: 18, color: AppColors.textSecondary),
          ]),
        ),
      );

  /// Amber "Customers will see: …" preview card.
  Widget _preview() {
    final p = _draft('preview');
    final names = _scope == scopeItems
        ? [
            for (final id in _items) MerchantStore.instance.product(id)?.name,
          ].whereType<String>().join(', ')
        : '';
    final range = rangeText(context, p);
    final String body;
    switch (_type) {
      case PromoType.buyXGetY:
        final reward = switch (_reward) {
          PromoReward.cheapestFree => tr(context, 'The cheapest item in the basket is free'),
          PromoReward.sameFree => tr(context, 'Customers get another of the same item free'),
          PromoReward.halfThird => tr(context, 'The next item is half price'),
        };
        body = [if (names.isNotEmpty) names, reward, range].join(' · ');
      case PromoType.freeDelivery:
        body = [if (names.isNotEmpty) names, range].join(' · ');
      case PromoType.percent:
      case PromoType.amount:
        final parts = [
          if (names.isNotEmpty) names,
          if (_m > 0) trn(context, 'Orders over {m}', {'m': moneyShort(_m)}),
          range,
        ].join(' · ');
        body = '$parts. ${tr(context, 'Red Ant commission is charged on the discounted price.')}';
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(color: AppColors.warningBg, borderRadius: BorderRadius.circular(14)),
      child: Row(children: [
        Icon(Icons.card_giftcard_outlined, size: 18, color: AppColors.warning),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(trn(context, 'Customers will see: {offer}', {'offer': offerText(context, p)}), style: AppText.label),
            const SizedBox(height: 2),
            Text(body, style: AppText.caption.copyWith(color: AppColors.textBody, fontWeight: FontWeight.w400)),
            if (_limit > 0)
              Text(limitPerCustomer(context, _limit),
                  style: AppText.caption.copyWith(color: AppColors.textBody, fontWeight: FontWeight.w600)),
          ]),
        ),
      ]),
    );
  }
}
