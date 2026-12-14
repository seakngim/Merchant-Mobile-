import 'package:flutter/material.dart';

import '../../core/i18n/tr.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/common.dart';
import '../../data/merchant_store.dart';
import 'create_promotion_screen.dart';
import 'promo_sheets.dart';
import 'promo_widgets.dart';
import 'promotions_state.dart';

/// MQ7 · Promotion details.
/// a Active (performance) · b/c Scheduled (countdown, Start now / Cancel) ·
/// live after "Start now" · d Ended (results, Run again, Download report) · e Paused.
class PromotionDetailScreen extends StatelessWidget {
  const PromotionDetailScreen({super.key, required this.promotionId});
  final String promotionId;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: PromotionsState.instance,
        builder: (context, _) {
          final p = PromotionsState.instance.byId(promotionId);
          return Scaffold(
            backgroundColor: AppColors.bgMuted,
            appBar: const MerchantBar('Promotion details'),
            body: p == null
                ? const EmptyState(
                    icon: Icons.card_giftcard_outlined,
                    title: 'Promotion not found',
                    body: 'It may have been cancelled.',
                  )
                : ListView(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
                    children: _body(context, p),
                  ),
          );
        },
      );

  List<Widget> _body(BuildContext context, Promotion p) {
    const gap = SizedBox(height: 12);
    final s = PromotionsState.instance;
    final hasChart = p.chart.isNotEmpty;
    final ended = p.status == PromoStatus.ended;

    void edit() => Navigator.push(context, MaterialPageRoute(builder: (_) => CreatePromotionScreen(editId: p.id)));

    Future<void> endNow() async {
      if (!await showEndPromotionSheet(context, p) || !context.mounted) return;
      s.end(p.id);
      showToast(context, trn(context, '“{name}” has ended', {'name': p.name}));
      Navigator.maybePop(context);
    }

    Future<void> cancel() async {
      if (!await showCancelPromotionSheet(context, p) || !context.mounted) return;
      final i = s.cancel(p.id);
      showToast(context, trn(context, '“{name}” cancelled', {'name': p.name}),
          action: 'Undo', onAction: () => s.restore(p, i));
      Navigator.maybePop(context);
    }

    // ── Details rows ──
    final rows = <(String, String)>[
      ('Type', typeText(context, p)),
      ('Applies to', appliesText(context, p)),
      if (ended) ...[
        ('Ran', '${fmtDay(context, p.start)} – ${fmtDay(context, p.endedAt ?? p.end ?? p.start)}'),
        if (p.newCustomers > 0) ('New customers', trn(context, '{n} first orders', {'n': p.newCustomers})),
      ] else if (p.days != null) ...[
        ('Days', '${tr(context, p.days!)} · ${p.hours ?? ''}'),
        ('Runs', p.end == null ? rangeText(context, p) : '${fmtDay(context, p.start)} – ${fmtDay(context, p.end!)}'),
      ] else ...[
        ('Starts', p.startedNow && sameDay(p.start, PromotionsState.now) ? tr(context, 'Today · started now') : fmtDayTime(context, p.start)),
        ('Ends', p.end == null ? tr(context, 'No end date') : fmtDayTime(context, p.end!)),
      ],
      if (!ended) ('Min. order', p.minOrder > 0 ? money(p.minOrder) : tr(context, 'None')),
      ('Limit per customer', limitText(context, p.limit)),
    ];

    final chartTitle = ended
        ? trn(context, '{n} orders in {d} days', {'n': p.orders, 'd': p.chart.length})
        : trn(context, '{n} orders this week', {'n': p.orders});

    return [
      PromoCard(promo: p),
      gap,
      // ── Status banner ──
      if (p.status == PromoStatus.scheduled)
        _Banner(
          icon: Icons.schedule_rounded,
          fg: AppColors.actionPrimary,
          bg: AppColors.actionPrimarySubtle,
          title: startsIn(context, p.start),
          sub: '${fmtDayTimeComma(context, p.start)} → ${p.end == null ? tr(context, 'No end date') : fmtDayTimeComma(context, p.end!)}',
        )
      else if (p.status == PromoStatus.active && !hasChart)
        _Banner(
          icon: Icons.schedule_rounded,
          fg: AppColors.success,
          bg: AppColors.successBg,
          title: tr(context, 'Live now'),
          sub: p.end == null
              ? tr(context, 'Started today · no end date')
              : trn(context, 'Started today · ends {d}', {'d': fmtDayTimeComma(context, p.end!)}),
        ),
      // ── Performance / results ──
      if (hasChart) ...[
        if (p.status == PromoStatus.scheduled) gap,
        PromoSectionLabel(ended ? 'Results' : 'Performance'),
        gap,
        PromoChartCard(title: chartTitle, values: p.chart, labels: p.chartLabels, trend: p.trend),
        gap,
        if (p.status == PromoStatus.paused)
          PromoNote(
            text: p.end == null
                ? tr(context, 'Paused · customers can’t see this deal right now.')
                : trn(context, 'Paused · customers can’t see this deal right now. It still ends on {d}.', {'d': fmtDay(context, p.end!)}),
            icon: Icons.trending_up_rounded,
            fg: AppColors.warning,
            bg: AppColors.warningBg,
          )
        else if (!ended && p.insight != null)
          PromoNote(text: tr(context, p.insight!), icon: Icons.trending_up_rounded, fg: AppColors.success, bg: AppColors.successBg),
      ],
      if (!hasChart || (!ended && (p.insight != null || p.status == PromoStatus.paused))) gap,
      const PromoSectionLabel('Details'),
      gap,
      PromoDetailsCard(rows: rows),
      gap,
      // ── Footnotes ──
      if (ended && p.insight != null) ...[
        PromoNote(text: tr(context, p.insight!), icon: Icons.track_changes_rounded, fg: AppColors.warning, bg: AppColors.warningBg),
        gap,
      ] else if (p.status == PromoStatus.scheduled) ...[
        PromoNote(
          text: tr(context, 'Customers get a push notification and see a “Starting soon” badge 1 hour before it begins.'),
          icon: Icons.info_outline_rounded,
          fg: AppColors.info,
          bg: AppColors.infoBg,
        ),
        gap,
      ] else if (p.status == PromoStatus.active && !hasChart) ...[
        PromoNote(
          text: tr(context, 'Customers near your store were notified. The deal now shows at the top of your store page.'),
          icon: Icons.info_outline_rounded,
          fg: AppColors.info,
          bg: AppColors.infoBg,
        ),
        gap,
      ],
      // ── Actions ──
      ...switch (p.status) {
        PromoStatus.active => [
            if (hasChart) ...[
              AppButton(
                label: 'Pause promotion',
                type: ButtonType.ghost,
                onPressed: () {
                  s.pause(p.id);
                  showToast(context, 'Promotion paused');
                },
              ),
              const SizedBox(height: 10),
              PromoLinkButton('Edit promotion', onTap: edit),
            ] else
              AppButton(label: 'Edit promotion', type: ButtonType.ghost, onPressed: edit),
            const SizedBox(height: 10),
            PromoLinkButton('End promotion now', onTap: endNow),
          ],
        PromoStatus.paused => [
            AppButton(
              label: 'Resume promotion',
              onPressed: () {
                s.resume(p.id);
                showToast(context, 'Promotion resumed');
              },
            ),
            const SizedBox(height: 10),
            PromoLinkButton('Edit promotion', onTap: edit),
            const SizedBox(height: 10),
            PromoLinkButton('End promotion now', onTap: endNow),
          ],
        PromoStatus.scheduled => [
            AppButton(
              label: 'Start now',
              onPressed: () {
                s.startNow(p.id);
                showToast(context, 'Promotion is live');
              },
            ),
            const SizedBox(height: 10),
            AppButton(label: 'Edit promotion', type: ButtonType.ghost, onPressed: edit),
            const SizedBox(height: 10),
            PromoLinkButton('Cancel promotion', onTap: cancel),
          ],
        PromoStatus.ended => [
            AppButton(
              label: 'Run again',
              onPressed: () => Navigator.push(
                  context, MaterialPageRoute(builder: (_) => CreatePromotionScreen(copyFromId: p.id))),
            ),
            const SizedBox(height: 10),
            AppButton(
              label: 'Download report',
              type: ButtonType.ghost,
              icon: Icons.download_rounded,
              onPressed: () => showToast(context, trn(context, 'Report saved to Files · {file}', {'file': _reportFile(p)})),
            ),
          ],
      },
    ];
  }

  static String _reportFile(Promotion p) {
    if (p.id == 'pr3') return 'promo_buy2get1.pdf';
    final slug = p.name.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_').replaceAll(RegExp(r'^_|_$'), '');
    return 'promo_${slug.isEmpty ? p.id : slug}.pdf';
  }
}

/// Countdown / live banner (clock + bold title + sub line).
class _Banner extends StatelessWidget {
  const _Banner({required this.icon, required this.fg, required this.bg, required this.title, required this.sub});
  final IconData icon;
  final Color fg, bg;
  final String title, sub;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(16)),
        child: Row(children: [
          Icon(icon, size: 22, color: fg),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: AppText.title.copyWith(color: fg)),
              const SizedBox(height: 2),
              Text(sub, style: AppText.caption.copyWith(color: AppColors.textBody, fontWeight: FontWeight.w400)),
            ]),
          ),
        ]),
      );
}
