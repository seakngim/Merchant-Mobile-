import 'package:flutter/material.dart';

import '../../core/i18n/tr.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/common.dart';
import '../../data/merchant_store.dart';
import '../../data/models.dart';
import 'dash_widgets.dart';
import '../profile/profile_state.dart';

/// Store availability sheets — Figma MP1 (Pause orders · Card),
/// MC1 (Close store · Card) and the "store kept open" toast variant.

/// When paused orders resume (set by the pause sheet, cleared on reopen).
DateTime? pausedUntil;

/// "9:56"
String hm(DateTime t) => '${t.hour}:${t.minute.toString().padLeft(2, '0')}';

/// Orders accepted but not handed over yet (Preparing + Ready).
int ordersInProgress() {
  final s = MerchantStore.instance;
  return s.count(OrderStatus.preparing) + s.count(OrderStatus.ready);
}

/// Reopen from PAUSED / CLOSED with a toast.
void reopenStore(BuildContext context) {
  final wasPaused = MerchantStore.instance.status == StoreStatus.paused;
  MerchantStore.instance.reopen();
  pausedUntil = null;
  showToast(context, wasPaused ? 'Orders resumed' : 'Store is open', icon: Icons.storefront_rounded);
}

/// Tap on the OPEN pill: choose pause or close.
Future<void> showStoreStatusSheet(BuildContext context) async {
  final choice = await showCardSheet<int>(
    context,
    builder: (ctx) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SheetTitleRow(
        icon: Icons.power_settings_new_rounded,
        fg: AppColors.success,
        bg: AppColors.successBg,
        title: tr(ctx, 'Store availability'),
        subtitle: trn(ctx, '{store} is open and taking orders.', {'store': ProfileState.instance.storeName}),
      ),
      const SizedBox(height: 16),
      OptionTile(label: 'Pause new orders', sub: '15 – 60 min, then resume', icon: Icons.coffee_outlined, selected: false, onTap: () => Navigator.pop(ctx, 1)),
      OptionTile(label: 'Close store for today', sub: 'Opens again tomorrow · 08:00', icon: Icons.power_settings_new_rounded, selected: false, onTap: () => Navigator.pop(ctx, 2)),
      const SizedBox(height: 6),
      AppButton(label: 'Cancel', type: ButtonType.ghost, onPressed: () => Navigator.pop(ctx)),
    ]),
  );
  if (!context.mounted) return;
  if (choice == 1) {
    await showPauseOrdersSheet(context);
  } else if (choice == 2) {
    await showCloseStoreSheet(context);
  }
}

// ── MP1 · Pause orders sheet ──────────────────────────────────────
Future<void> showPauseOrdersSheet(BuildContext context) async {
  var minutes = 15;
  var remind = true;
  var auto = true;
  final ok = await showCardSheet<bool>(
    context,
    scroll: true,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setS) {
        final resume = DateTime.now().add(Duration(minutes: minutes));
        return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SheetTitleRow(
            icon: Icons.schedule_rounded,
            fg: AppColors.warning,
            bg: AppColors.warningBg,
            title: tr(ctx, 'Pause new orders'),
            subtitle: trn(ctx, 'Customers can’t order from {store} while paused. The {n} orders in progress aren’t affected.',
                {'store': ProfileState.instance.storeName, 'n': ordersInProgress()}),
          ),
          const SizedBox(height: 16),
          CapsLabel('Pause for', color: AppColors.textSecondary, tracking: 0.66, weight: FontWeight.w600),
          const SizedBox(height: 10),
          Row(children: [
            for (final (i, m) in const [15, 30, 45, 60].indexed) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(child: _DurationTile(minutes: m, selected: m == minutes, onTap: () => setS(() => minutes = m))),
            ],
          ]),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(color: AppColors.bgSubtle, borderRadius: BorderRadius.circular(14)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text(tr(ctx, 'Orders resume at'), style: AppText.label.copyWith(fontWeight: FontWeight.w500, color: AppColors.textSecondary))),
                Text(hm(resume), style: AppText.label),
              ]),
              const SizedBox(height: 8),
              Text(tr(ctx, 'You can resume early at any time from the dashboard.'), style: AppText.caption.copyWith(fontWeight: FontWeight.w400)),
            ]),
          ),
          const SizedBox(height: 16),
          Container(
            decoration: BoxDecoration(
              color: AppColors.bgCanvas,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.borderDefault),
            ),
            child: Column(children: [
              _SwitchRow(title: 'Remind me before resuming', sub: '2 minutes before, with sound', value: remind, onChanged: (v) => setS(() => remind = v)),
              const Divider(height: 1),
              _SwitchRow(title: 'Resume automatically', sub: 'When the timer ends', value: auto, onChanged: (v) => setS(() => auto = v)),
            ]),
          ),
          const SizedBox(height: 16),
          AppButton(
            label: trn(ctx, 'Pause for {n} min', {'n': minutes}),
            icon: Icons.schedule_rounded,
            onPressed: () => Navigator.pop(ctx, true),
          ),
          const SizedBox(height: 10),
          AppButton(label: 'Cancel', type: ButtonType.ghost, onPressed: () => Navigator.pop(ctx)),
        ]);
      },
    ),
  );
  if (ok != true || !context.mounted) return;
  final until = DateTime.now().add(Duration(minutes: minutes));
  pausedUntil = until;
  MerchantStore.instance.pauseOrders('$minutes min');
  showToast(context, trn(context, 'New orders paused until {t}', {'t': hm(until)}), icon: Icons.pause_circle_rounded);
}

class _DurationTile extends StatelessWidget {
  const _DurationTile({required this.minutes, required this.selected, required this.onTap});
  final int minutes;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? Colors.white : AppColors.textPrimary;
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? AppColors.bgInverse : AppColors.bgCanvas,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: selected ? BorderSide.none : BorderSide(color: AppColors.borderDefault),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: SizedBox(
            height: 84,
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Text('$minutes', style: AppText.title.copyWith(fontSize: 17, color: fg)),
              Text(tr(context, 'min'), style: AppText.caption.copyWith(fontSize: 11, color: selected ? Colors.white : AppColors.textSecondary)),
            ]),
          ),
        ),
      ),
    );
  }
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({required this.title, required this.sub, required this.value, required this.onChanged});
  final String title, sub;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: () => onChanged(!value),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(tr(context, title), style: AppText.bodyStrong.copyWith(fontSize: 15)),
                const SizedBox(height: 2),
                Text(tr(context, sub), style: AppText.caption.copyWith(fontWeight: FontWeight.w400)),
              ]),
            ),
            const SizedBox(width: 12),
            AppSwitch(value: value, onChanged: onChanged),
          ]),
        ),
      );
}

// ── MC1 · Close store sheet ───────────────────────────────────────
const _closeReasons = ['Sold out', 'Kitchen issue', 'Short staffed', 'Holiday', 'Other'];

Future<void> showCloseStoreSheet(BuildContext context) async {
  String? reason;
  final store = MerchantStore.instance;
  final ok = await showCardSheet<bool>(
    context,
    scroll: true,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setS) {
        final busy = ordersInProgress();
        return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SheetTitleRow(
            icon: Icons.power_settings_new_rounded,
            fg: AppColors.danger,
            bg: AppColors.dangerBg,
            title: tr(ctx, 'Close store for today?'),
            subtitle: trn(ctx, 'Customers won’t see {store} until you open again. Scheduled hours end at 21:00.', {'store': ProfileState.instance.storeName}),
          ),
          const SizedBox(height: 16),
          TableCard(
            padding: EdgeInsets.zero,
            children: [
              KvRow(tr(ctx, 'Orders today'), '${store.todayOrders}', padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12)),
              KvRow(tr(ctx, 'Sales today'), money(store.grossToday), padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12)),
              KvRow(tr(ctx, 'Still in progress'), trn(ctx, '{n} orders', {'n': busy}), padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12)),
              KvRow(tr(ctx, 'Opens again'), tr(ctx, 'Tomorrow · 08:00'),
                  valueColor: AppColors.warning, divider: false, padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12)),
            ],
          ),
          if (busy > 0) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(color: AppColors.warningBg, borderRadius: BorderRadius.circular(14)),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Icon(Icons.warning_amber_rounded, size: 18, color: AppColors.warning),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    trn(ctx, '{n} orders are still in progress. Finish them and hand them to riders — they won’t be cancelled.', {'n': busy}),
                    style: AppText.label.copyWith(fontWeight: FontWeight.w500, height: 1.35),
                  ),
                ),
              ]),
            ),
          ],
          const SizedBox(height: 16),
          CapsLabel('Reason (optional)', color: AppColors.textSecondary, tracking: 0.66, weight: FontWeight.w600),
          const SizedBox(height: 10),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final r in _closeReasons)
              _ReasonChip(label: r, selected: reason == r, onTap: () => setS(() => reason = reason == r ? null : r)),
          ]),
          const SizedBox(height: 16),
          AppButton(label: 'Close store', icon: Icons.logout_rounded, onPressed: () => Navigator.pop(ctx, true)),
          const SizedBox(height: 10),
          AppButton(label: 'Keep store open', type: ButtonType.ghost, onPressed: () => Navigator.pop(ctx, false)),
        ]);
      },
    ),
  );
  if (!context.mounted) return;
  if (ok == true) {
    store.closeStore(reason ?? '');
    pausedUntil = null;
    showToast(context, 'Store closed · opens tomorrow 08:00', icon: Icons.power_settings_new_rounded);
  } else if (ok == false) {
    // Figma 436:65940 — "store kept open" toast.
    showToast(context, 'Store stays open · closes at 21:00');
  }
}

class _ReasonChip extends StatelessWidget {
  const _ReasonChip({required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        selected: selected,
        button: true,
        child: Material(
          color: selected ? AppColors.actionPrimarySubtle : AppColors.bgCanvas,
          shape: StadiumBorder(side: BorderSide(color: selected ? AppColors.textLink : AppColors.borderDefault, width: selected ? 1.5 : 1)),
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: Text(tr(context, label),
                  style: AppText.label.copyWith(fontWeight: FontWeight.w500, color: selected ? AppColors.textLink : AppColors.textPrimary)),
            ),
          ),
        ),
      );
}
