import 'package:flutter/material.dart';

import '../../core/i18n/tr.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/theme/icon_tones.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/skeleton.dart';
import '../dashboard/dash_widgets.dart' show AppSwitch;
import '../../core/services/document_export_service.dart';
import 'policy_pdf.dart';
import 'profile_state.dart';
import 'profile_widgets.dart';

/// Solid red in both modes (#DC2626, white label 4.8:1).
const _dangerStrong = Color(0xFFDC2626);

/// Merchant Terms of Service as printed in its downloaded PDF.
const merchantTermsPdf = PolicyPdfSpec(
  fileName: 'Red_Ant_Merchant_Terms_of_Service_v3.2.pdf',
  title: 'Red Ant Merchant Terms of Service',
  version: 'Version 3.2 · effective 1 Sep 2026',
  sections: _MerchantTermsScreenState._sections,
  footerNote: 'Accepted on 1 Sep 2026 by Hera Chan (Owner)',
);

/// TP1 · Merchant — Terms & privacy.
class TermsScreen extends StatelessWidget {
  const TermsScreen({super.key});

  void _open(BuildContext context, Widget page) => Navigator.push(context, MaterialPageRoute(builder: (_) => page));

  /// TP7 — export screen pops the ZIP file name once the download started.
  Future<void> _export(BuildContext context) async {
    final file = await Navigator.push<String>(context, MaterialPageRoute(builder: (_) => const StoreDataExportScreen()));
    if (file != null && context.mounted) {
      showToast(context, trn(context, 'Downloaded {file}', {'file': file}), icon: Icons.download_done_rounded);
    }
  }

  /// TP9 — destructive confirmation: solid red confirm + neutral outline Cancel.
  Future<void> _closeAccount(BuildContext context) async {
    final go = await showCardSheet<bool>(
      context,
      builder: (ctx) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const SheetTitleRow(
          'Close store account?',
          subtitle: 'This permanently removes your store, menu and history. Our team will call you to confirm first.',
          icon: Icons.highlight_off_rounded,
        ),
        const SizedBox(height: 18),
        AppButton(label: 'Close store account', color: _dangerStrong, onPressed: () => Navigator.pop(ctx, true)),
        const SizedBox(height: 10),
        AppButton(type: ButtonType.ghost, label: 'Cancel', onPressed: () => Navigator.pop(ctx, false)),
      ]),
    );
    if (go == true && context.mounted) {
      showToast(context, 'Closure request sent — we’ll call you to confirm', icon: Icons.highlight_off_rounded);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgMuted,
      appBar: const MerchantBar('Terms & privacy'),
      body: LoadingGate(
        id: 'terms',
        skeleton: const SectionsSkeleton(groups: [3, 2]),
        child: ListenableBuilder(
        listenable: ProfileState.instance,
        builder: (context, _) {
          final ps = ProfileState.instance;
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
            children: [
              const InfoNote('Merchant Terms were updated on 1 Sep 2026. See what changed in section 3.'),
              const SizedBox(height: 14),
              const GroupLabel('Agreements'),
              const SizedBox(height: 12),
              GroupCard(children: [
                MenuRow(
                  icon: Icons.insert_drive_file_outlined,
                  iconFg: IconTone.tpTerms.fg,
                  iconBg: IconTone.tpTerms.bg,
                  label: 'Merchant Terms of Service',
                  sub: 'Version 3.2 · 1 Sep 2026',
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MerchantTermsScreen())),
                ),
                MenuRow(icon: Icons.shield_outlined, iconFg: IconTone.tpPrivacy.fg, iconBg: IconTone.tpPrivacy.bg, label: 'Privacy Policy', sub: 'How we use store and customer data', onTap: () => _open(context, const PolicyArticleScreen(PolicyDoc.privacy))),
                MenuRow(icon: Icons.account_balance_wallet_outlined, iconFg: IconTone.tpFees.fg, iconBg: IconTone.tpFees.bg, label: 'Commission & fees', sub: '15% on food subtotal', onTap: () => _open(context, const PolicyArticleScreen(PolicyDoc.fees))),
                MenuRow(icon: Icons.inventory_2_outlined, iconFg: IconTone.tpFood.fg, iconBg: IconTone.tpFood.bg, label: 'Food safety & packaging', sub: 'Standards for every order', onTap: () => _open(context, const PolicyArticleScreen(PolicyDoc.foodSafety))),
                MenuRow(icon: Icons.person_outline_rounded, iconFg: IconTone.tpCommunity.fg, iconBg: IconTone.tpCommunity.bg, label: 'Community guidelines', sub: 'Respect for riders and customers', onTap: () => _open(context, const PolicyArticleScreen(PolicyDoc.community))),
              ]),
              const SizedBox(height: 14),
              const GroupLabel('Your data'),
              const SizedBox(height: 12),
              GroupCard(children: [
                MenuRow(
                  icon: Icons.download_outlined,
                  iconFg: IconTone.tpData.fg,
                  iconBg: IconTone.tpData.bg,
                  label: 'Download my store data',
                  sub: 'Orders, menu and payouts as a ZIP',
                  onTap: () => _export(context),
                ),
                MenuRow(
                  icon: Icons.mail_outline_rounded,
                  iconFg: IconTone.tpMarketing.fg,
                  iconBg: IconTone.tpMarketing.bg,
                  label: 'Marketing messages',
                  sub: 'Tips and offers from Red Ant',
                  value: ps.marketing ? 'On' : 'Off',
                  onTap: () => _open(context, const MarketingMessagesScreen()),
                ),
                MenuRow(
                  icon: Icons.highlight_off_rounded,
                  iconFg: IconTone.tpClose.fg,
                  iconBg: IconTone.tpClose.bg,
                  label: 'Close store account',
                  sub: trn(context, 'Permanently remove {s}', {'s': ps.storeName}),
                  danger: true,
                  onTap: () => _closeAccount(context),
                ),
              ]),
              const SizedBox(height: 16),
              T('Red Ant Express Co., Ltd. · Phnom Penh, Cambodia',
                  textAlign: TextAlign.center, style: AppText.caption.copyWith(fontSize: 11, fontWeight: FontWeight.w400, color: AppColors.textDisabled)),
            ],
          );
        },
      ),
      ),
    );
  }
}

/// TP2 · Merchant — Merchant terms (article view).
class MerchantTermsScreen extends StatefulWidget {
  const MerchantTermsScreen({super.key});

  @override
  State<MerchantTermsScreen> createState() => _MerchantTermsScreenState();
}

class _MerchantTermsScreenState extends State<MerchantTermsScreen> {
  final _keys = List.generate(6, (_) => GlobalKey());

  static const _sections = <(String, String)>[
    ('1. Your store on Red Ant',
        'You list your products, prices and opening hours in the Merchant app. You keep your menu accurate and mark items sold out when they run out.'),
    ('2. Orders and preparation',
        'Accept or reject each order within 3 minutes. Once accepted, prepare it within the ready time you chose and pack it so it arrives safely.'),
    ('3. Commission and payouts',
        'Red Ant charges 15% commission on the food subtotal. Delivery fees paid by customers go to Red Ant. We pay your net earnings every Monday.'),
    ('4. Cancellations and refunds',
        'If an order is cancelled after you accepted it because of a store problem, the customer is refunded and the order is not paid out.'),
    ('5. Food safety', 'You follow local food safety rules, use sealed packaging and label allergens on your menu.'),
    ('6. Ending the agreement', 'Either side can end this agreement with 14 days’ notice. Payouts already earned are still paid.'),
  ];

  void _jump(int i) {
    final ctx = _keys[i].currentContext;
    if (ctx != null) Scrollable.ensureVisible(ctx, duration: const Duration(milliseconds: 300), alignment: 0.05);
  }

  @override
  Widget build(BuildContext context) {
    final para = AppText.bodyLarge.copyWith(height: 1.5);
    return Scaffold(
      backgroundColor: AppColors.bgMuted,
      appBar: const MerchantBar('Merchant terms'),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 32),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          T('Red Ant Merchant Terms of Service', style: AppText.h2),
          const SizedBox(height: 8),
          T('Version 3.2 · effective 1 Sep 2026', style: AppText.caption.copyWith(fontWeight: FontWeight.w400, color: AppColors.textDisabled)),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: AppColors.bgSubtle, borderRadius: BorderRadius.circular(14)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              T('Contents', style: AppText.label.copyWith(color: AppColors.textSecondary)),
              const SizedBox(height: 6),
              for (final (i, s) in _sections.indexed)
                InkWell(
                  onTap: () => _jump(i),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: T(s.$1, style: AppText.label.copyWith(fontWeight: FontWeight.w500, color: AppColors.textLink)),
                  ),
                ),
            ]),
          ),
          for (final (i, s) in _sections.indexed) ...[
            const SizedBox(height: 16),
            T(s.$1, key: _keys[i], style: AppText.h3),
            const SizedBox(height: 8),
            T(s.$2, style: para),
          ],
          const SizedBox(height: 16),
          InfoNote('You accepted these terms on 1 Sep 2026 as Hera Chan (Owner).',
              icon: Icons.check_circle_outline_rounded, fg: AppColors.success, bg: AppColors.successBg),
          const SizedBox(height: 14),
          const PolicyPdfButton(merchantTermsPdf),
        ]),
      ),
    );
  }
}

/// Content of one agreement article (TP3–TP6).
class PolicyDoc {
  const PolicyDoc({
    required this.bar,
    required this.title,
    required this.version,
    required this.sections,
    required this.note,
    required this.fileName,
    this.accepted,
    this.summary,
  });
  final String bar, title, version, note;
  final List<(String, String)> sections;

  /// Name of the downloaded PDF, e.g. Red_Ant_Merchant_Privacy_Policy_v2.4.pdf.
  final String fileName;

  /// Acceptance record printed in the PDF (falls back to [note]).
  final String? accepted;

  /// Highlight line under the version in the PDF ("15% on food subtotal").
  final String? summary;

  PolicyPdfSpec get pdf => PolicyPdfSpec(
        fileName: fileName,
        title: title,
        version: version,
        sections: sections,
        footerNote: accepted ?? note,
        summary: summary,
      );

  static const privacy = PolicyDoc(
    bar: 'Privacy Policy',
    title: 'Red Ant Merchant Privacy Policy',
    version: 'Version 2.4 · effective 1 Sep 2026',
    sections: [
      ('1. What we collect',
          'Store details, menu, orders, payouts and the staff accounts you add. We also log app activity to keep your account secure.'),
      ('2. Customer data you see',
          'You see a customer’s name, order and delivery notes only to prepare that order. Do not copy it or use it for your own marketing.'),
      ('3. Sharing and retention',
          'We share data with riders and payment partners only to complete orders. Order records are kept as long as tax rules require.'),
    ],
    note: 'You accepted this policy on 1 Sep 2026 as Hera Chan (Owner).',
    fileName: 'Red_Ant_Merchant_Privacy_Policy_v2.4.pdf',
    accepted: 'Accepted on 1 Sep 2026 by Hera Chan (Owner)',
  );

  static const fees = PolicyDoc(
    bar: 'Commission & fees',
    title: 'Commission & fees',
    version: 'Rates for your store · from 1 Sep 2026',
    sections: [
      ('1. Commission',
          'Red Ant charges 15% commission on the food subtotal of each completed order. Delivery fees are not part of the subtotal.'),
      ('2. Delivery and other fees',
          'Delivery fees paid by customers go to Red Ant. There is no listing fee and no monthly fee for your store.'),
      ('3. Payouts',
          'We pay your net earnings every Monday to your payout account. Each payout lists the commission taken per order.'),
    ],
    note: 'Your current rate: 15% on the food subtotal.',
    fileName: 'Red_Ant_Merchant_Commission_and_Fees_2026-09.pdf',
    summary: '15% on food subtotal',
  );

  static const foodSafety = PolicyDoc(
    bar: 'Food safety',
    title: 'Food safety & packaging standards',
    version: 'Applies to every order · updated 1 Sep 2026',
    sections: [
      ('1. Safe preparation',
          'Follow local food safety rules. Keep hot food hot and cold food cold until the rider collects the order.'),
      ('2. Sealed packaging', 'Pack every order in sealed, leak-proof packaging so it arrives safely. Put lids on all drinks.'),
      ('3. Allergens and labels',
          'Label allergens on your menu and mark items sold out when they run out, so customers always order from an accurate menu.'),
    ],
    note: 'These standards are part of your Merchant Terms (section 5).',
    fileName: 'Red_Ant_Merchant_Food_Safety_and_Packaging.pdf',
  );

  static const community = PolicyDoc(
    bar: 'Community guidelines',
    title: 'Community guidelines',
    version: 'For stores, riders and customers · 1 Sep 2026',
    sections: [
      ('1. Respect riders', 'Greet riders, hand over orders promptly and give them a safe place to wait while you finish packing.'),
      ('2. Respect customers',
          'Prepare what was ordered, be honest about delays and contact customers only about their current order.'),
      ('3. Reporting a problem', 'Report harassment or unsafe behaviour through Contact Merchant Support. Every report is reviewed.'),
    ],
    note: 'These guidelines apply to everyone on your team.',
    fileName: 'Red_Ant_Merchant_Community_Guidelines.pdf',
  );
}

/// TP3–TP6 · Merchant — agreement article (same layout as TP2).
class PolicyArticleScreen extends StatefulWidget {
  const PolicyArticleScreen(this.doc, {super.key});
  final PolicyDoc doc;

  @override
  State<PolicyArticleScreen> createState() => _PolicyArticleScreenState();
}

class _PolicyArticleScreenState extends State<PolicyArticleScreen> {
  late final _keys = List.generate(widget.doc.sections.length, (_) => GlobalKey());

  void _jump(int i) {
    final ctx = _keys[i].currentContext;
    if (ctx != null) Scrollable.ensureVisible(ctx, duration: const Duration(milliseconds: 300), alignment: 0.05);
  }

  @override
  Widget build(BuildContext context) {
    final doc = widget.doc;
    final para = AppText.bodyLarge.copyWith(height: 1.5);
    return Scaffold(
      backgroundColor: AppColors.bgMuted,
      appBar: MerchantBar(doc.bar),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 32),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          T(doc.title, style: AppText.h2),
          const SizedBox(height: 8),
          T(doc.version, style: AppText.caption.copyWith(fontWeight: FontWeight.w400, color: AppColors.textDisabled)),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: AppColors.bgSubtle, borderRadius: BorderRadius.circular(14)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              T('Contents', style: AppText.label.copyWith(color: AppColors.textSecondary)),
              const SizedBox(height: 6),
              for (final (i, s) in doc.sections.indexed)
                InkWell(
                  onTap: () => _jump(i),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: T(s.$1, style: AppText.label.copyWith(fontWeight: FontWeight.w500, color: AppColors.textLink)),
                  ),
                ),
            ]),
          ),
          for (final (i, s) in doc.sections.indexed) ...[
            const SizedBox(height: 16),
            T(s.$1, key: _keys[i], style: AppText.h3),
            const SizedBox(height: 8),
            T(s.$2, style: para),
          ],
          const SizedBox(height: 16),
          InfoNote(doc.note, icon: Icons.check_circle_outline_rounded, fg: AppColors.success, bg: AppColors.successBg),
          const SizedBox(height: 14),
          PolicyPdfButton(doc.pdf),
        ]),
      ),
    );
  }
}

/// TP7 · Merchant — Download my store data. Builds a REAL ZIP
/// (orders.csv, menu_products.csv, payouts_reports.csv, README.txt) and
/// downloads it (web) or saves + shares it (Android / iOS). Pops with the
/// file name once the download started; stays open with an error otherwise.
class StoreDataExportScreen extends StatefulWidget {
  const StoreDataExportScreen({super.key});

  @override
  State<StoreDataExportScreen> createState() => _StoreDataExportScreenState();
}

class _StoreDataExportScreenState extends State<StoreDataExportScreen> {
  static const _items = <(String, String, String)>[
    ('Orders', 'Every order with items, totals and status', 'orders.csv'),
    ('Menu & products', 'Categories, prices, add-ons and photos', 'menu_products.csv'),
    ('Payouts & reports', 'Payout history and sales reports', 'payouts_reports.csv'),
  ];

  bool _busy = false;

  Future<void> _export() async {
    setState(() => _busy = true);
    try {
      await DocumentExportService.downloadStoreData();
      if (!mounted) return;
      Navigator.pop(context, DocumentExportService.storeDataFileName);
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      showToast(context, 'Couldn’t create the ZIP · try again', icon: Icons.error_outline_rounded);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.bgMuted,
        appBar: const MerchantBar('Store data'),
        body: ListView(padding: const EdgeInsets.fromLTRB(16, 18, 16, 32), children: [
          T('Download my store data', style: AppText.h2),
          const SizedBox(height: 8),
          T('One ZIP file with everything your store has on Red Ant',
              style: AppText.caption.copyWith(fontWeight: FontWeight.w400, color: AppColors.textDisabled)),
          const SizedBox(height: 14),
          GroupCard(children: [
            for (final it in _items)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                child: Row(children: [
                  Icon(Icons.check_circle_outline_rounded, size: 18, color: AppColors.success),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      T(it.$1, style: AppText.bodyLarge.copyWith(fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                      T(it.$2, style: AppText.caption.copyWith(fontWeight: FontWeight.w400)),
                    ]),
                  ),
                  const SizedBox(width: 8),
                  Text(it.$3, style: AppText.caption.copyWith(fontSize: 11, color: AppColors.textSecondary)),
                ]),
              ),
          ]),
          const SizedBox(height: 12),
          InfoNote(
            trn(context, '{file} downloads to this device, with a README.txt summary. CSV files open in Excel or Google Sheets.',
                {'file': DocumentExportService.storeDataFileName}),
            translate: false,
          ),
          const SizedBox(height: 14),
          AppButton(
            label: 'Request ZIP export',
            icon: Icons.download_rounded,
            loading: _busy,
            onPressed: _export,
          ),
        ]),
      );
}

class MarketingMessagesScreen extends StatelessWidget {
  const MarketingMessagesScreen({super.key});

  Widget _row(IconTone tone, IconData icon, String title, String sub, bool value, ValueChanged<bool> onChanged) => Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
        child: Row(children: [
          IconTile(icon, fg: tone.fg, bg: tone.bg, size: 36, iconSize: 18, radius: 10),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              T(title, style: AppText.bodyLarge.copyWith(fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
              T(sub, style: AppText.caption.copyWith(fontWeight: FontWeight.w400)),
            ]),
          ),
          const SizedBox(width: 8),
          AppSwitch(value: value, onChanged: onChanged),
        ]),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.bgMuted,
        appBar: const MerchantBar('Marketing messages'),
        body: ListenableBuilder(
          listenable: ProfileState.instance,
          builder: (context, _) {
            final ps = ProfileState.instance;
            void apply(VoidCallback change) {
              change();
              ps.touch();
            }

            return ListView(padding: const EdgeInsets.fromLTRB(16, 18, 16, 32), children: [
              T('Marketing messages', style: AppText.h2),
              const SizedBox(height: 8),
              T('Tips and offers from Red Ant', style: AppText.caption.copyWith(fontWeight: FontWeight.w400, color: AppColors.textDisabled)),
              const SizedBox(height: 14),
              GroupCard(children: [
                _row(IconTone.tpMarketing, Icons.mail_outline_rounded, 'Marketing messages', 'Growth tips, offers and product news', ps.marketing,
                    (v) {
                  apply(() => ps.marketing = v);
                  showToast(context, v ? 'Marketing messages on' : 'Marketing messages off');
                }),
              ]),
              const SizedBox(height: 14),
              const GroupLabel('Channels'),
              const SizedBox(height: 12),
              IgnorePointer(
                ignoring: !ps.marketing,
                child: Opacity(
                  opacity: ps.marketing ? 1 : 0.5,
                  child: GroupCard(children: [
                    _row(IconTone.blue, Icons.notifications_none_rounded, 'Push notifications', 'On this device', ps.marketing && ps.marketingPush,
                        (v) => apply(() => ps.marketingPush = v)),
                    _row(IconTone.purple, Icons.smartphone_rounded, 'SMS', 'To the store phone number', ps.marketing && ps.marketingSms,
                        (v) => apply(() => ps.marketingSms = v)),
                    _row(IconTone.green, Icons.mail_outline_rounded, 'Email', 'To the owner’s email', ps.marketing && ps.marketingEmail,
                        (v) => apply(() => ps.marketingEmail = v)),
                  ]),
                ),
              ),
              const SizedBox(height: 12),
              const InfoNote('Order, payout and account alerts are always sent. These switches only cover marketing.'),
            ]);
          },
        ),
      );
}
