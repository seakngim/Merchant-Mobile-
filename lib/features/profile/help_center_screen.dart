import 'package:flutter/material.dart';

import '../../core/i18n/tr.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/theme/icon_tones.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/skeleton.dart';
import '../dashboard/payouts_screen.dart';
import '../dashboard/store_status_sheets.dart' show showPauseOrdersSheet;
import '../shell/merchant_shell.dart';
import 'contact_support_screen.dart';
import 'opening_hours_screen.dart';
import 'profile_widgets.dart';
import 'role_access.dart';

class HelpTopic {
  const HelpTopic(this.name, this.icon, this.count);
  final String name;
  final IconData icon;
  final int count;
}

/// In-app places a help article can link to (Figma HC3–HC5 "Shortcuts").
enum HelpShortcut {
  pauseOrders(Icons.schedule_rounded, IconTone.amber, 'Pause orders', 'Stop new orders for a while'),
  openingHours(Icons.calendar_today_outlined, IconTone.green, 'Opening hours', 'Store hours and special days'),
  reportProblem(Icons.warning_amber_rounded, IconTone.amber, 'Report a problem', 'Open the order, then tap Report a problem'),
  contactSupport(Icons.headset_mic_outlined, IconTone.sky, 'Contact Merchant Support', 'Chat or call · replies in about 3 minutes'),
  payoutsBank(Icons.account_balance_wallet_outlined, IconTone.green, 'Payouts & bank', 'Payout account · owner only');

  const HelpShortcut(this.icon, this.tone, this.label, this.sub);
  final IconData icon;
  final IconTone tone;
  final String label, sub;

  void open(BuildContext context) {
    void push(Widget page) => Navigator.push(context, MaterialPageRoute(builder: (_) => page));
    switch (this) {
      case HelpShortcut.pauseOrders:
        showPauseOrdersSheet(context);
      case HelpShortcut.openingHours:
        RoleAccess.guard(context, Perm.menu, () => push(const OpeningHoursScreen()));
      case HelpShortcut.reportProblem:
        // Report a problem lives on each order — land on the Orders tab.
        MerchantShell.go(context, 1);
      case HelpShortcut.contactSupport:
        push(const ContactSupportScreen());
      case HelpShortcut.payoutsBank:
        RoleAccess.guard(context, Perm.bank, () => push(const PayoutsScreen()));
    }
  }
}

class HelpArticle {
  const HelpArticle(this.title, this.topic, this.body, {this.id = '', this.tip, this.shortcuts = const []});
  final String title, topic;

  /// Stable route id (`HelpArticleScreen.byId('pause-new-orders')`).
  final String id;

  /// Short answer paragraphs (English keys, translated at display).
  final List<String> body;

  /// Optional blue note under the answer.
  final String? tip;

  /// Optional "Shortcuts" rows to the screen the article talks about.
  final List<HelpShortcut> shortcuts;
}

/// Article for [id], or null when the id is unknown.
HelpArticle? helpArticleById(String id) {
  for (final a in kHelpArticles) {
    if (a.id == id) return a;
  }
  return null;
}

const kHelpTopics = <HelpTopic>[
  HelpTopic('Orders', Icons.insert_drive_file_outlined, 14),
  HelpTopic('Payouts', Icons.account_balance_wallet_outlined, 9),
  HelpTopic('Menu', Icons.inventory_2_outlined, 11),
  HelpTopic('Riders', Icons.pedal_bike_rounded, 8),
  HelpTopic('Promotions', Icons.card_giftcard_rounded, 6),
  HelpTopic('Account', Icons.person_outline_rounded, 10),
];

const kHelpArticles = <HelpArticle>[
  HelpArticle('When do I get paid?', 'Payouts', [
    'Red Ant pays your net earnings once a week, every Monday, for sales from the previous Monday to Sunday.',
    'Most banks show the money the same day. ABA and ACLEDA can take up to 1 business day. Cash orders collected by riders are included in the same payout.',
  ], id: 'when-do-i-get-paid'),
  HelpArticle('How do I pause new orders?', 'Orders', [
    'On Home, tap Pause orders and pick how long. Orders already accepted stay on your list.',
    'Customers see “Busy — back soon” until you resume or the timer ends.',
  ],
      id: 'pause-new-orders',
      tip: 'Closing for the day? Change your opening hours instead of pausing.',
      shortcuts: [HelpShortcut.pauseOrders, HelpShortcut.openingHours]),
  HelpArticle('Rider didn’t arrive — what now?', 'Riders', [
    'If no rider arrives 10 minutes after the order is ready, open the order and tap Report a problem.',
    'We find a new rider first. If the food can’t be delivered, you are still paid for the order.',
  ],
      id: 'rider-didnt-arrive',
      tip: 'Keep the order packed and sealed while you wait.',
      shortcuts: [HelpShortcut.reportProblem, HelpShortcut.contactSupport]),
  HelpArticle('How to change my bank account', 'Payouts', [
    'Only the store owner can change the payout account. Go to Profile › Payouts & bank and tap Change account.',
    'For your safety we confirm the change by SMS, and the next payout may take one extra day.',
  ],
      id: 'change-bank-account',
      tip: 'Managers and staff can’t see or change bank details.',
      shortcuts: [HelpShortcut.payoutsBank]),
  HelpArticle('How do I mark an item sold out?', 'Menu', [
    'Open Menu, find the item and switch it to Sold out. It comes back automatically the next morning.',
  ], id: 'mark-item-sold-out'),
  HelpArticle('How do promotions work?', 'Promotions', [
    'Promotions give customers a discount that you fund. Red Ant shows them on the home screen and in search.',
  ], id: 'how-promotions-work'),
  HelpArticle('How do I add a staff member?', 'Account', [
    'Go to Profile › Staff & roles and tap Invite staff. They get an SMS link to set up their own login.',
  ], id: 'add-staff-member'),
];

/// HC1 · Merchant — Help center.
class HelpCenterScreen extends StatefulWidget {
  const HelpCenterScreen({super.key});

  @override
  State<HelpCenterScreen> createState() => _HelpCenterScreenState();
}

class _HelpCenterScreenState extends State<HelpCenterScreen> {
  final _search = TextEditingController();
  String? _topic;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<HelpArticle> _results(BuildContext context) {
    final q = _search.text.trim().toLowerCase();
    if (q.isEmpty && _topic == null) return kHelpArticles.take(4).toList();
    return kHelpArticles.where((a) {
      if (_topic != null && a.topic != _topic) return false;
      if (q.isEmpty) return true;
      return a.title.toLowerCase().contains(q) || tr(context, a.title).toLowerCase().contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final results = _results(context);
    final filtering = _search.text.trim().isNotEmpty || _topic != null;
    return Scaffold(
      backgroundColor: AppColors.bgMuted,
      appBar: const MerchantBar('Help center'),
      body: LoadingGate(
        id: 'help-center',
        skeleton: const SectionsSkeleton(),
        child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: AppColors.actionPrimary, borderRadius: BorderRadius.circular(18)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              T('Hi Hera, how can we help?', style: AppText.h3.copyWith(color: Colors.white)),
              const SizedBox(height: 10),
              TextField(
                controller: _search,
                onChanged: (_) => setState(() {}),
                style: AppText.body.copyWith(color: AppColors.textPrimary),
                decoration: InputDecoration(
                  hintText: tr(context, 'Search help articles'),
                  prefixIcon: Icon(Icons.search_rounded, size: 18, color: AppColors.textSecondary),
                  suffixIcon: _search.text.isEmpty
                      ? null
                      : IconButton(
                          icon: const Icon(Icons.close_rounded, size: 18),
                          onPressed: () => setState(_search.clear),
                        ),
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(vertical: 11),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                  focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                ),
              ),
            ]),
          ),
          const SizedBox(height: 12),
          const GroupLabel('Topics'),
          const SizedBox(height: 12),
          LayoutBuilder(builder: (context, box) {
            final w = (box.maxWidth - 16) / 3;
            return Wrap(spacing: 8, runSpacing: 8, children: [
              for (final t in kHelpTopics) SizedBox(width: w, child: _TopicCard(t, selected: _topic == t.name, onTap: () => setState(() => _topic = _topic == t.name ? null : t.name))),
            ]);
          }),
          const SizedBox(height: 12),
          GroupLabel(filtering ? 'Results' : 'Popular'),
          const SizedBox(height: 12),
          if (results.isEmpty)
            const AppCard(child: EmptyState(icon: Icons.search_off_rounded, title: 'No articles found', body: 'Try another word or contact support.'))
          else
            GroupCard(children: [
              for (final a in results)
                InkWell(
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => HelpArticleScreen.byId(a.id))),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    child: Row(children: [
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          T(a.title, style: AppText.bodyStrong),
                          T(a.topic, style: AppText.caption.copyWith(fontSize: 11, fontWeight: FontWeight.w400)),
                        ]),
                      ),
                      Icon(Icons.chevron_right_rounded, size: 18, color: AppColors.textDisabled),
                    ]),
                  ),
                ),
            ]),
          const SizedBox(height: 12),
          const _ContactBanner(),
        ],
      ),
      ),
    );
  }
}

class _TopicCard extends StatelessWidget {
  const _TopicCard(this.t, {required this.selected, required this.onTap});
  final HelpTopic t;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: AppColors.bgCanvas,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: selected ? AppColors.textLink : AppColors.borderDefault, width: selected ? 1.5 : 1),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              IconTile(t.icon, size: 32, iconSize: 16, radius: 10),
              const SizedBox(height: 6),
              T(t.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.label.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              Text(trn(context, '{n} articles', {'n': t.count}), style: AppText.caption.copyWith(fontSize: 11, fontWeight: FontWeight.w400)),
            ]),
          ),
        ),
      );
}

class _ContactBanner extends StatelessWidget {
  const _ContactBanner();

  @override
  Widget build(BuildContext context) => Material(
        color: AppColors.infoBg,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ContactSupportScreen())),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(children: [
              IconTile(Icons.headset_mic_outlined, fg: AppColors.info, bg: AppColors.bgCanvas, size: 36, iconSize: 18, radius: 10),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  T('Can’t find an answer?', style: AppText.bodyStrong),
                  T('Our team replies in about 3 minutes', style: AppText.caption.copyWith(fontSize: 11, fontWeight: FontWeight.w400, color: AppColors.textBody)),
                ]),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(color: AppColors.info, borderRadius: BorderRadius.circular(10)),
                child: T('Contact', style: AppText.caption.copyWith(fontWeight: FontWeight.w700, color: Colors.white)),
              ),
            ]),
          ),
        ),
      );
}

/// HC2 · Merchant — Help article.
class HelpArticleScreen extends StatefulWidget {
  const HelpArticleScreen({super.key, this.article = _payday});

  /// Opens the article with this id (falls back to "When do I get paid?").
  factory HelpArticleScreen.byId(String articleId, {Key? key}) =>
      HelpArticleScreen(key: key, article: helpArticleById(articleId) ?? _payday);

  final HelpArticle article;

  static const _payday = HelpArticle('When do I get paid?', 'Payouts', [
    'Red Ant pays your net earnings once a week, every Monday, for sales from the previous Monday to Sunday.',
    'Most banks show the money the same day. ABA and ACLEDA can take up to 1 business day. Cash orders collected by riders are included in the same payout.',
  ]);

  @override
  State<HelpArticleScreen> createState() => _HelpArticleScreenState();
}

class _HelpArticleScreenState extends State<HelpArticleScreen> {
  bool? _helpful;

  @override
  Widget build(BuildContext context) {
    final a = widget.article;
    final topic = kHelpTopics.firstWhere((t) => t.name == a.topic, orElse: () => kHelpTopics.first);
    final isPayday = a.title == 'When do I get paid?';
    final para = AppText.bodyLarge.copyWith(height: 1.5);
    return Scaffold(
      backgroundColor: AppColors.bgMuted,
      appBar: const MerchantBar('Help center'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 32),
        children: [
          Row(children: [
            Icon(topic.icon, size: 16, color: AppColors.textLink),
            const SizedBox(width: 6),
            T(a.topic, style: AppText.label.copyWith(color: AppColors.textLink)),
          ]),
          const SizedBox(height: 10),
          T(a.title, style: AppText.h2),
          const SizedBox(height: 8),
          T('Updated 12 Sep 2026 · 2 min read', style: AppText.caption.copyWith(fontWeight: FontWeight.w400, color: AppColors.textDisabled)),
          const SizedBox(height: 14),
          T(a.body.first, style: para),
          if (isPayday) ...[
            const SizedBox(height: 14),
            AppCard(
              padding: const EdgeInsets.all(14),
              radius: 14,
              child: Column(children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text('${tr(context, 'Example')} · 14–20 Sep', style: AppText.bodyStrong.copyWith(fontWeight: FontWeight.w700)),
                ),
                const SizedBox(height: 8),
                _line(context, 'Gross sales', '\$2,476.59', AppColors.textPrimary),
                _line(context, 'Red Ant commission (15%)', '−\$371.49', AppColors.danger),
                _line(context, 'Paid on Mon 21 Sep', '\$2,105.10', AppColors.success),
              ]),
            ),
          ],
          for (final p in a.body.skip(1)) ...[
            const SizedBox(height: 14),
            T(p, style: para),
          ],
          const SizedBox(height: 14),
          if (isPayday) ...[
            const InfoNote('You can change the payout day or bank account in Profile › Payouts.'),
            const SizedBox(height: 14),
          ],
          if (a.tip != null) ...[
            InfoNote(a.tip!),
            const SizedBox(height: 14),
          ],
          if (a.shortcuts.isNotEmpty) ...[
            const GroupLabel('Shortcuts'),
            const SizedBox(height: 12),
            GroupCard(children: [
              for (final s in a.shortcuts)
                MenuRow(icon: s.icon, iconFg: s.tone.fg, iconBg: s.tone.bg, label: s.label, sub: s.sub, onTap: () => s.open(context)),
            ]),
            const SizedBox(height: 14),
          ],
          AppCard(
            padding: const EdgeInsets.all(16),
            child: Column(children: [
              T(_helpful == null ? 'Was this helpful?' : 'Thanks for your feedback', style: AppText.bodyStrong.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 12),
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                _vote('👍', 'Yes', true),
                const SizedBox(width: 12),
                _vote('👎', 'No', false),
              ]),
            ]),
          ),
          const SizedBox(height: 12),
          AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SupportChatScreen())),
            child: Row(children: [
              const IconTile(Icons.chat_bubble_outline_rounded, size: 36, iconSize: 18, radius: 10),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  T('Still need help?', style: AppText.bodyStrong.copyWith(fontWeight: FontWeight.w700)),
                  T('Chat with merchant support', style: AppText.caption.copyWith(fontWeight: FontWeight.w400)),
                ]),
              ),
              Icon(Icons.chevron_right_rounded, size: 18, color: AppColors.textDisabled),
            ]),
          ),
        ],
      ),
    );
  }

  Widget _line(BuildContext context, String label, String value, Color color) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(children: [
          Expanded(child: T(label, style: AppText.label.copyWith(fontWeight: FontWeight.w400, color: AppColors.textSecondary))),
          Text(value, style: AppText.label.copyWith(fontWeight: FontWeight.w700, color: color)),
        ]),
      );

  Widget _vote(String emoji, String label, bool value) {
    final on = _helpful == value;
    return Material(
      color: on ? AppColors.actionPrimarySubtle : AppColors.bgCanvas,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: on ? AppColors.textLink : AppColors.borderDefault),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          setState(() => _helpful = value);
          if (!value) showToast(context, 'Sorry about that — chat with us for more help', icon: Icons.info_outline_rounded);
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 8),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Text(emoji, style: const TextStyle(fontSize: 14)),
            const SizedBox(width: 6),
            T(label, style: AppText.bodyStrong),
          ]),
        ),
      ),
    );
  }
}
