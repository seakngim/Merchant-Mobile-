import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/i18n/tr.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/skeleton.dart';
import '../../data/app_settings.dart';
import 'profile_widgets.dart';

/// LG1 · Merchant — Language. Picking a row previews it; Done switches the
/// whole app via [AppSettings.setLanguage].
class LanguageScreen extends StatefulWidget {
  const LanguageScreen({super.key});

  @override
  State<LanguageScreen> createState() => _LanguageScreenState();
}

class _LanguageScreenState extends State<LanguageScreen> {
  late AppLanguage _picked = AppSettings.instance.language;

  /// Preview copy in each language (shown before the app switches).
  static const _preview = <AppLanguage, (String, String, String)>{
    AppLanguage.en: ('Good morning, Hera Co.', '24 orders · 3 need action', 'Accept order'),
    AppLanguage.km: ('អរុណសួស្តី Hera Co.', 'ការបញ្ជាទិញ 24 · 3 ត្រូវការចាត់ការ', 'ទទួលការបញ្ជាទិញ'),
    AppLanguage.zh: ('早上好，Hera Co.', '24 个订单 · 3 个待处理', '接受订单'),
  };

  TextStyle _native(AppLanguage l, TextStyle base) =>
      l == AppLanguage.zh ? GoogleFonts.notoSansSc(textStyle: base) : base;

  void _done() {
    final l = _picked;
    final nav = Navigator.of(context);
    final navContext = nav.context;
    final changed = l != AppSettings.instance.language;
    AppSettings.instance.setLanguage(l);
    nav.pop();
    // Toast after the app has rebuilt in the new language.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!navContext.mounted) return;
      showToast(
        navContext,
        changed ? trn(navContext, 'App language changed to {l}', {'l': l.label}) : trn(navContext, 'App language is {l}', {'l': l.label}),
        icon: Icons.check_circle_outline_rounded,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = _preview[_picked]!;
    return Scaffold(
      backgroundColor: AppColors.bgMuted,
      appBar: const MerchantBar('Language'),
      body: LoadingGate(
        id: 'language',
        skeleton: const SectionsSkeleton(groups: [3]),
        child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
        children: [
          const GroupLabel('App language'),
          const SizedBox(height: 10),
          GroupCard(children: [
            for (final (l, code, sub) in const [
              (AppLanguage.en, 'EN', 'English'),
              (AppLanguage.km, 'KM', 'Khmer'),
              (AppLanguage.zh, 'ZH', 'Chinese (Simplified)'),
            ])
              _LangRow(
                code: code,
                title: l.label,
                titleStyle: _native(l, AppText.bodyLarge.copyWith(fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                sub: sub,
                selected: _picked == l,
                onTap: () => setState(() => _picked = l),
              ),
          ]),
          const SizedBox(height: 14),
          const GroupLabel('Preview'),
          const SizedBox(height: 10),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: Container(
              key: ValueKey(_picked),
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.bgCanvas,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.borderDefault),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(p.$1, style: _native(_picked, AppText.h3.copyWith(fontWeight: FontWeight.w700))),
                const SizedBox(height: 6),
                Text(p.$2, style: _native(_picked, AppText.label.copyWith(fontWeight: FontWeight.w400, color: AppColors.textSecondary))),
                const SizedBox(height: 6),
                Material(
                  color: AppColors.actionPrimary,
                  borderRadius: BorderRadius.circular(12),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => showToast(context, 'Preview only — accept orders from Home', icon: Icons.info_outline_rounded),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      child: Text(p.$3, style: _native(_picked, AppText.bodyStrong.copyWith(fontWeight: FontWeight.w700, color: Colors.white))),
                    ),
                  ),
                ),
              ]),
            ),
          ),
          const SizedBox(height: 14),
          const InfoNote('Receipts and kitchen tickets follow this language. Customer messages stay in the language they write in.'),
          const SizedBox(height: 14),
          AppButton(label: 'Done', onPressed: _done),
        ],
      ),
      ),
    );
  }
}

class _LangRow extends StatelessWidget {
  const _LangRow({required this.code, required this.title, required this.titleStyle, required this.sub, required this.selected, required this.onTap});
  final String code, title, sub;
  final TextStyle titleStyle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: selected ? AppColors.actionPrimarySubtle : AppColors.bgCanvas,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            child: Row(children: [
              Container(
                width: 36,
                height: 26,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: AppColors.bgSubtle, borderRadius: BorderRadius.circular(8)),
                child: Text(code, style: AppText.overline.copyWith(color: AppColors.textSecondary, letterSpacing: 0)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title, style: titleStyle),
                  Text(tr(context, sub), style: AppText.caption.copyWith(fontWeight: FontWeight.w400)),
                ]),
              ),
              Container(
                width: 20,
                height: 20,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.bgCanvas,
                  shape: BoxShape.circle,
                  border: Border.all(color: selected ? AppColors.actionPrimary : AppColors.borderStrong, width: 2),
                ),
                child: selected
                    ? Container(width: 10, height: 10, decoration: BoxDecoration(color: AppColors.actionPrimary, shape: BoxShape.circle))
                    : null,
              ),
            ]),
          ),
        ),
      );
}
