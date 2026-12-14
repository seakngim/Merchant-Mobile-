import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/skeleton.dart';
import 'create_promotion_screen.dart';
import 'promo_widgets.dart';
import 'promotion_detail_screen.dart';
import 'promotions_state.dart';

/// MQ3 · Promotions — active / scheduled / ended lists + Create promotion.
/// Variants: new scheduled card highlighted (NEW) + toast after publishing,
/// ended / cancelled toasts after MQ7 actions.
class PromotionsScreen extends StatefulWidget {
  const PromotionsScreen({super.key});

  @override
  State<PromotionsScreen> createState() => _PromotionsScreenState();
}

class _PromotionsScreenState extends State<PromotionsScreen> {
  @override
  void dispose() {
    PromotionsState.instance.clearNew();
    super.dispose();
  }

  void _create() => Navigator.push(context, MaterialPageRoute(builder: (_) => const CreatePromotionScreen()));

  void _open(Promotion p) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => PromotionDetailScreen(promotionId: p.id)));

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: PromotionsState.instance,
        builder: (context, _) {
          final s = PromotionsState.instance;
          // Newly published cards sit on top of their section.
          List<Promotion> newFirst(List<Promotion> l) => [...l.where((p) => p.isNew), ...l.where((p) => !p.isNew)];
          final active = newFirst(s.active), scheduled = newFirst(s.scheduled), ended = s.ended;
          return Scaffold(
            backgroundColor: AppColors.bgMuted,
            appBar: const MerchantBar('Promotions'),
            body: LoadingGate(
              id: 'promotions',
              skeleton: const ListSkeleton(summary: true, rows: 3),
              child: ListView(
              // Top 4 + each section's own 14 px gap = 18 px above the first
              // label; bottom 24 px clears the pinned action bar.
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              children: [
                if (active.isEmpty && scheduled.isEmpty && ended.isEmpty)
                  const EmptyState(
                    icon: Icons.card_giftcard_outlined,
                    title: 'No promotions yet',
                    body: 'Create a deal to bring in more orders.',
                  ),
                ..._section('Active', active),
                ..._section('Scheduled', scheduled),
                ..._section('Ended', ended),
              ],
            ),
            ),
            // Pinned bottom CTA (Figma MQ3): always reachable on any screen
            // height, never covers or crowds the cards above it.
            bottomNavigationBar: Container(
              padding: EdgeInsets.fromLTRB(16, 12, 16, 12 + MediaQuery.paddingOf(context).bottom),
              decoration: BoxDecoration(
                color: AppColors.bgCanvas,
                border: Border(top: BorderSide(color: AppColors.borderDefault)),
              ),
              child: AppButton(
                label: 'Create promotion',
                icon: Icons.add_rounded,
                // colorScheme.primary = #C2410C with #FFFFFF label/icon in both modes.
                color: Theme.of(context).colorScheme.primary,
                onPressed: _create,
              ),
            ),
          );
        },
      );

  List<Widget> _section(String title, List<Promotion> list) => [
        if (list.isNotEmpty) ...[
          const SizedBox(height: 14),
          PromoSectionLabel(title, count: list.length),
          for (final p in list) ...[
            const SizedBox(height: 12),
            PromoCard(promo: p, showNew: true, onTap: () => _open(p)),
          ],
        ],
      ];
}
