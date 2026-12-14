import 'package:flutter/material.dart';

import '../../core/i18n/tr.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/common.dart';
import '../../data/merchant_store.dart';
import '../../data/models.dart';
import 'order_widgets.dart';

/// MO4 · Reject order sheet (card). Rejects through the store, shows a toast
/// and returns true; returns false/null when the merchant keeps the order.
Future<bool?> showRejectOrderSheet(BuildContext context, String orderId) async {
  final store = MerchantStore.instance;
  final o = store.order(orderId);
  if (o == null) return null;
  final reason = await showCardSheet<String>(context, scroll: true, builder: (ctx) => _RejectSheet(order: o));
  if (reason == null) return false;
  store.reject(orderId, reason);
  if (context.mounted) showToast(context, 'Order rejected · customer refunded', icon: Icons.info_outline_rounded);
  return true;
}

class _RejectSheet extends StatefulWidget {
  const _RejectSheet({required this.order});
  final MerchantOrder order;

  @override
  State<_RejectSheet> createState() => _RejectSheetState();
}

class _RejectSheetState extends State<_RejectSheet> {
  static const _reasons = <(String, String)>[
    ('Items sold out', 'Mark them as sold out so this doesn’t happen again'),
    ('Too busy right now', 'The customer can reorder from another store'),
    ('Closing soon', 'You can pause new orders from the dashboard'),
    ('Other reason', 'Write a short note to the customer'),
  ];

  int _reason = 0;
  final Set<int> _soldOut = {0};
  final _note = TextEditingController();

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  void _confirm() {
    final store = MerchantStore.instance;
    if (_reason == 0) {
      for (final i in _soldOut) {
        if (i >= widget.order.lines.length) continue;
        final name = widget.order.lines[i].name;
        final p = store.products.where((p) => p.name == name).firstOrNull;
        if (p != null) store.setStock(p.id, 0);
      }
    }
    final text = _reason == 3 && _note.text.trim().isNotEmpty ? _note.text.trim() : _reasons[_reason].$1;
    Navigator.of(context).pop(text);
  }

  @override
  Widget build(BuildContext context) {
    final o = widget.order;
    return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: spaced([
      Row(children: [
        IconTile(Icons.cancel_outlined, fg: AppColors.danger, bg: AppColors.dangerBg, size: 48, radius: 14),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(trn(context, 'Reject order {id}?', {'id': o.id}), style: AppText.h3),
            const SizedBox(height: 3),
            Text(trn(context, '{name} is refunded automatically. Tell them why.', {'name': o.customer}),
                style: AppText.label.copyWith(color: AppColors.textSecondary, fontWeight: FontWeight.w400)),
          ]),
        ),
      ]),
      OptionBox(children: [
        for (final (i, r) in _reasons.indexed)
          RadioRow(title: r.$1, sub: r.$2, selected: _reason == i, onTap: () => setState(() => _reason = i)),
      ]),
      if (_reason == 3)
        TextField(
          controller: _note,
          maxLines: 2,
          maxLength: 140,
          decoration: InputDecoration(hintText: tr(context, 'Write a short note to the customer')),
        ),
      if (_reason == 0) ...[
        OverlineLabel(tr(context, 'Mark as sold out today')),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final (i, l) in o.lines.indexed)
            _SoldOutChip(
              label: l.name,
              selected: _soldOut.contains(i),
              onTap: () => setState(() => _soldOut.contains(i) ? _soldOut.remove(i) : _soldOut.add(i)),
            ),
        ]),
      ],
      InfoBanner(
        icon: Icons.warning_amber_rounded,
        text: tr(context, 'Frequent rejections lower your store ranking. This week: 1 of 42 orders rejected.'),
      ),
      AppButton(label: 'Reject order', onPressed: _confirm),
    ], 14)
      ..addAll([const SizedBox(height: 12), AppButton(type: ButtonType.ghost, label: 'Keep order', onPressed: () => Navigator.of(context).pop())]));
  }
}

class _SoldOutChip extends StatelessWidget {
  const _SoldOutChip({required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: selected ? AppColors.actionPrimarySubtle : AppColors.bgCanvas,
        shape: StadiumBorder(side: BorderSide(color: selected ? AppColors.textLink : AppColors.borderDefault)),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 7, 12, 7),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              if (selected) ...[Icon(Icons.check_rounded, size: 14, color: AppColors.textLink), const SizedBox(width: 6)],
              Text(label, style: AppText.label.copyWith(color: selected ? AppColors.textLink : AppColors.textPrimary)),
            ]),
          ),
        ),
      );
}
