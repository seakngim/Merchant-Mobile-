import 'package:flutter/material.dart';

import '../../core/i18n/tr.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/common.dart';
import '../../data/merchant_store.dart';
import '../auth/auth_widgets.dart' show CtaShadow;
import '../dashboard/dash_widgets.dart';
import 'payout_account_state.dart';
import 'payout_widgets.dart';

class _Freq {
  const _Freq(this.f, this.icon, this.title, this.when, this.body, this.day, this.month, this.wd, this.amount);
  final PayoutFrequency f;
  final IconData icon;
  final String title, when, body, month, wd;
  final int day;
  final double amount;
}

const _options = [
  _Freq(PayoutFrequency.daily, Icons.schedule_rounded, 'Daily', 'Every business day',
      'Yesterday’s sales, Monday to Friday. Weekend sales are paid on Monday.', 24, 'Sep', 'Thu', 413.27),
  _Freq(PayoutFrequency.weekly, Icons.calendar_today_outlined, 'Weekly', 'Every Monday',
      'Monday–Sunday sales of the previous week.', 28, 'Sep', 'Mon', 2318.40),
  _Freq(PayoutFrequency.monthly, Icons.track_changes_rounded, 'Monthly', 'On the 1st of each month',
      'All sales from the previous month in one payout.', 1, 'Oct', 'Thu', 9268.74),
];

/// "Weekly · every Monday" style label for a frequency (translated).
String payoutFrequencyLabel(BuildContext context, PayoutFrequency f) => switch (f) {
      PayoutFrequency.daily => tr(context, 'Daily · every business day'),
      PayoutFrequency.weekly => tr(context, 'Weekly · every Monday'),
      PayoutFrequency.monthly => tr(context, 'Monthly · on the 1st'),
    };

// ── MR7 · Payout schedule ─────────────────────────────────────────
class PayoutScheduleScreen extends StatefulWidget {
  const PayoutScheduleScreen({super.key});

  @override
  State<PayoutScheduleScreen> createState() => _PayoutScheduleScreenState();
}

class _PayoutScheduleScreenState extends State<PayoutScheduleScreen> {
  final _state = PayoutAccountState.instance;
  late PayoutFrequency _selected = _state.frequency;

  void _save() {
    if (_selected == _state.frequency) {
      showToast(context, 'Your payout schedule is unchanged', icon: Icons.info_outline_rounded);
      Navigator.pop(context);
      return;
    }
    _state.setFrequency(_selected);
    showToast(context, trn(context, 'Payout schedule saved · {schedule}', {'schedule': payoutFrequencyLabel(context, _selected)}));
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgMuted,
      appBar: const MerchantBar('Payout schedule'),
      body: SafeArea(
        top: false,
        child: CustomScrollView(slivers: [
          SliverFillRemaining(
            hasScrollBody: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                const IntroText('Choose how often Red Ant sends your earnings to your bank account.'),
                const SizedBox(height: 12),
                const CapsLabel('Payout frequency'),
                const SizedBox(height: 12),
                AppCard(
                  radius: 16,
                  padding: EdgeInsets.zero,
                  child: Column(children: [
                    for (final (i, o) in _options.indexed)
                      _FreqRow(
                        option: o,
                        current: o.f == _state.frequency,
                        selected: o.f == _selected,
                        divider: i < _options.length - 1,
                        onTap: () => setState(() => _selected = o.f),
                      ),
                  ]),
                ),
                const SizedBox(height: 12),
                InfoNote(text: tr(context, 'Changes start after your current payout period. Sales already in this period are paid on the old schedule.')),
                const SizedBox(height: 24),
                const Spacer(),
                CtaShadow(child: AppButton(label: 'Save schedule', onPressed: _save)),
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}

class _FreqRow extends StatelessWidget {
  const _FreqRow({required this.option, required this.current, required this.selected, required this.divider, required this.onTap});
  final _Freq option;
  final bool current, selected, divider;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final o = option;
    return Semantics(
      selected: selected,
      button: true,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(border: divider ? Border(bottom: BorderSide(color: AppColors.borderDefault)) : null),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            IconTile(o.icon, fg: AppColors.textSecondary, bg: AppColors.bgSubtle, size: 36, radius: 10, iconSize: 18),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Wrap(spacing: 6, runSpacing: 2, crossAxisAlignment: WrapCrossAlignment.center, children: [
                  Text(tr(context, o.title), style: AppText.bodyStrong.copyWith(fontSize: 15)),
                  Text('· ${tr(context, o.when)}', style: AppText.body.copyWith(fontSize: 13, color: AppColors.textSecondary)),
                  if (current) const MiniTag('Current'),
                ]),
                const SizedBox(height: 3),
                Text(tr(context, o.body), style: AppText.caption.copyWith(color: AppColors.textBody, fontWeight: FontWeight.w400, height: 17 / 12)),
                const SizedBox(height: 3),
                Text(
                  trn(context, 'Next: {date} · {amount}', {'date': dayMonth(context, o.day, o.month, wd: o.wd), 'amount': money(o.amount)}),
                  style: AppText.caption.copyWith(color: AppColors.textLink),
                ),
              ]),
            ),
            const SizedBox(width: 12),
            RadioDot(selected: selected),
          ]),
        ),
      ),
    );
  }
}
