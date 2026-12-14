import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/i18n/tr.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/red_ant_logo.dart';
import '../store/store.dart';
import 'auth_widgets.dart';
import 'forgot_password_screens.dart' show PasswordRule;
import 'otp_screen.dart' show OtpErrorLine;
import 'otp_widgets.dart';
import 'register_state.dart';

/// "Register your store" — RS1–RS7. No Figma frames exist for this flow, so it
/// is designed in the language of the auth screens: navy hero with red/blue
/// glows, white rounded sheet, AuthField inputs, 54px red CTA, card sheets.
///
/// RS1 Start → wizard (RS2 owner + phone OTP, RS3 store, RS4 documents,
/// RS5 payouts, RS6 review) → RS7 submitted. All state lives in one
/// [RegisterFlow]; mock OTP: any 6 digits except 000000.

// ══════════════════════════════════════════════════════════════════
// RS1 · Start
// ══════════════════════════════════════════════════════════════════
class RegisterStoreScreen extends StatelessWidget {
  const RegisterStoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return Scaffold(
      backgroundColor: AppColors.bgInverse,
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Stack(children: [
          Positioned(right: -110, top: -140, child: Glow(color: AppColors.actionPrimary, size: 360)),
          Positioned(left: -170, top: 90, child: Glow(color: AppColors.info, size: 330, opacity: 0.85)),
          SafeArea(
            bottom: false,
            child: Column(children: [
              _hero(context),
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.bgCanvas,
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(children: [
                    Expanded(
                      child: ListView(padding: const EdgeInsets.fromLTRB(24, 24, 24, 16), children: [
                        Text(tr(context, 'Why sell on Red Ant'), style: AppText.h3.copyWith(fontWeight: FontWeight.w800)),
                        const SizedBox(height: 12),
                        _Benefit(
                          icon: Icons.percent_rounded,
                          fg: AppColors.actionPrimary,
                          bg: AppColors.actionPrimarySubtle,
                          title: '0% commission for your first 30 days',
                          body: 'Keep every riel of your first month’s sales while you get set up.',
                          tag: 'Sample offer',
                        ),
                        _Benefit(
                          icon: Icons.account_balance_outlined,
                          fg: AppColors.violet,
                          bg: AppColors.violetBg,
                          title: 'Weekly payouts to your bank',
                          body: 'Paid every Monday to ABA, ACLEDA or Wing — or daily if you prefer.',
                        ),
                        _Benefit(
                          icon: Icons.delivery_dining_outlined,
                          fg: AppColors.info,
                          bg: AppColors.infoBg,
                          title: 'Red Ant riders deliver for you',
                          body: 'No drivers to hire. We pick up from your door and track every order.',
                          last: true,
                        ),
                        const SizedBox(height: 20),
                        _needs(context),
                        const SizedBox(height: 20),
                        _steps(context),
                      ]),
                    ),
                    _BottomBar(
                      inset: bottomInset,
                      children: [
                        AuthCta(
                          label: 'Start registration',
                          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RegisterWizardScreen())),
                        ),
                        const SizedBox(height: 12),
                        AuthLinkRow(text: 'Already a partner?', link: 'Sign In', onTap: () => Navigator.maybePop(context)),
                      ],
                    ),
                  ]),
                ),
              ),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _hero(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 22),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            SquareButton(icon: Icons.chevron_left_rounded, dark: true, tooltip: 'Back', onTap: () => Navigator.maybePop(context)),
            const Spacer(),
            const LanguageSwitch(),
          ]),
          const SizedBox(height: 18),
          Row(children: [
            Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.brandLogo,
                borderRadius: BorderRadius.circular(12),
                boxShadow: const [BoxShadow(color: Color(0x66AB2126), blurRadius: 16, offset: Offset(0, 6), spreadRadius: -4)],
              ),
              child: const RedAntMark(height: 26.5, color: Colors.white),
            ),
            const SizedBox(width: 10),
            Text(tr(context, 'MERCHANT CENTER'),
                style: AppText.overline.copyWith(color: AppColors.sky300, letterSpacing: AppText.khmer ? 0 : 1.6)),
          ]),
          const SizedBox(height: 16),
          Text(tr(context, 'Grow with Red Ant'), style: AppText.h1.copyWith(color: Colors.white)),
          const SizedBox(height: 6),
          Text(tr(context, 'Sell to customers across Phnom Penh'), style: AppText.bodyLarge.copyWith(color: AppColors.slate400)),
          const SizedBox(height: 14),
          Wrap(spacing: 8, runSpacing: 8, children: [
            DarkPill(children: [
              Icon(Icons.timer_outlined, size: 14, color: AppColors.sky300),
              const SizedBox(width: 6),
              Text(tr(context, '4 steps · about 10 minutes'),
                  style: AppText.caption.copyWith(color: Colors.white, fontWeight: FontWeight.w600)),
            ]),
            DarkPill(children: [
              Container(width: 8, height: 8, decoration: BoxDecoration(color: AppColors.green400, shape: BoxShape.circle)),
              const SizedBox(width: 6),
              Text(tr(context, 'Reviewed in 1–2 business days'),
                  style: AppText.caption.copyWith(color: Colors.white, fontWeight: FontWeight.w600)),
            ]),
          ]),
        ]),
      );

  Widget _needs(BuildContext context) {
    final items = <(IconData, String, String?)>[
      (Icons.badge_outlined, 'Owner ID card or passport photo', null),
      (Icons.description_outlined, 'Business licence', 'Optional for home businesses'),
      (Icons.account_balance_outlined, 'A bank account for payouts', null),
      (Icons.photo_camera_outlined, 'Photos of your store and logo', 'Optional — you can add them later'),
    ];
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
      decoration: BoxDecoration(
        color: AppColors.bgSubtle,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderDefault),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(tr(context, 'What you’ll need'), style: AppText.title),
        const SizedBox(height: 10),
        for (final i in items)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(
                width: 20,
                height: 20,
                margin: const EdgeInsets.only(top: 1),
                decoration: BoxDecoration(color: AppColors.successBg, shape: BoxShape.circle),
                child: Icon(Icons.check_rounded, size: 13, color: AppColors.success),
              ),
              const SizedBox(width: 10),
              Icon(i.$1, size: 18, color: AppColors.textSecondary),
              const SizedBox(width: 8),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(tr(context, i.$2), style: AppText.body.copyWith(color: AppColors.textPrimary, fontWeight: FontWeight.w500)),
                  if (i.$3 != null) Text(tr(context, i.$3!), style: AppText.caption.copyWith(fontWeight: FontWeight.w400)),
                ]),
              ),
            ]),
          ),
      ]),
    );
  }

  Widget _steps(BuildContext context) {
    const names = ['Owner account', 'Store details', 'Documents', 'Payouts'];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(tr(context, 'How it works'), style: AppText.title),
      const SizedBox(height: 10),
      for (var i = 0; i < names.length; i++)
        Padding(
          padding: EdgeInsets.only(bottom: i == names.length - 1 ? 0 : 8),
          child: Row(children: [
            Container(
              width: 28,
              height: 28,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: i == 0 ? AppColors.actionPrimary : AppColors.bgMuted,
                shape: BoxShape.circle,
              ),
              child: Text('${i + 1}',
                  style: AppText.label.copyWith(color: i == 0 ? Colors.white : AppColors.textSecondary, fontWeight: FontWeight.w700)),
            ),
            const SizedBox(width: 12),
            Expanded(child: Text(tr(context, names[i]), style: AppText.bodyStrong)),
            Text(trn(context, 'Step {n} of 4', {'n': i + 1}), style: AppText.caption.copyWith(color: AppColors.textDisabled)),
          ]),
        ),
    ]);
  }
}

class _Benefit extends StatelessWidget {
  const _Benefit({required this.icon, required this.fg, required this.bg, required this.title, required this.body, this.tag, this.last = false});
  final IconData icon;
  final Color fg, bg;
  final String title, body;
  final String? tag;
  final bool last;

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.only(bottom: last ? 0 : 14),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          IconTile(icon, fg: fg, bg: bg, size: 40),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Wrap(spacing: 6, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
                Text(tr(context, title), style: AppText.bodyStrong.copyWith(fontWeight: FontWeight.w700)),
                if (tag != null) Pill(tag!, fg: AppColors.warningText, bg: AppColors.warningBg),
              ]),
              const SizedBox(height: 2),
              Text(tr(context, body), style: AppText.caption.copyWith(fontSize: 13, fontWeight: FontWeight.w400)),
            ]),
          ),
        ]),
      );
}

// ══════════════════════════════════════════════════════════════════
// Wizard (RS2–RS6) — one flow object, one route, pages swap in place.
// ══════════════════════════════════════════════════════════════════
enum RegPage { owner, otp, store, documents, payouts, review }

class RegisterWizardScreen extends StatefulWidget {
  const RegisterWizardScreen({super.key});

  @override
  State<RegisterWizardScreen> createState() => _RegisterWizardScreenState();
}

class _RegisterWizardScreenState extends State<RegisterWizardScreen> {
  final _flow = RegisterFlow();
  RegPage _page = RegPage.owner;

  /// Opened from a review "Edit" link → Continue returns to the review.
  bool _editing = false;

  @override
  void dispose() {
    _flow.dispose();
    super.dispose();
  }

  void _go(RegPage p) {
    FocusScope.of(context).unfocus();
    setState(() => _page = p);
  }

  void _next() {
    switch (_page) {
      case RegPage.owner:
        _go(_flow.phoneVerified ? (_editing ? RegPage.review : RegPage.store) : RegPage.otp);
      case RegPage.otp:
        _go(_editing ? RegPage.review : RegPage.store);
      case RegPage.store:
        _go(_editing ? RegPage.review : RegPage.documents);
      case RegPage.documents:
        _go(_editing ? RegPage.review : RegPage.payouts);
      case RegPage.payouts:
      case RegPage.review:
        _go(RegPage.review);
    }
    if (_page == RegPage.review) _editing = false;
  }

  void _back() {
    if (_editing && _page != RegPage.otp) {
      _editing = false;
      _go(RegPage.review);
      return;
    }
    switch (_page) {
      case RegPage.owner:
        _maybeLeave();
      case RegPage.otp:
      case RegPage.store:
        _go(RegPage.owner);
      case RegPage.documents:
        _go(RegPage.store);
      case RegPage.payouts:
        _go(RegPage.documents);
      case RegPage.review:
        _go(RegPage.payouts);
    }
  }

  void _edit(RegPage p) {
    _editing = true;
    _go(p);
  }

  Future<void> _maybeLeave() async {
    FocusScope.of(context).unfocus();
    if (!_flow.hasData) {
      Navigator.pop(context);
      return;
    }
    final leave = await showLeaveRegistrationSheet(context);
    if (leave == true && mounted) Navigator.pop(context);
  }

  void _submitted() {
    final id = 'RS-${1000 + math.Random().nextInt(9000)}';
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => RegisterSubmittedScreen(applicationId: id, storeName: _flow.storeName.text.trim())),
      (r) => r.isFirst,
    );
  }

  @override
  Widget build(BuildContext context) {
    final page = switch (_page) {
      RegPage.owner => _OwnerStep(flow: _flow, onNext: _next, onBack: _back, editing: _editing),
      RegPage.otp => _PhoneOtpStep(flow: _flow, onNext: _next, onBack: _back),
      RegPage.store => _StoreStep(flow: _flow, onNext: _next, onBack: _back, editing: _editing),
      RegPage.documents => _DocumentsStep(flow: _flow, onNext: _next, onBack: _back, editing: _editing),
      RegPage.payouts => _PayoutsStep(flow: _flow, onNext: _next, onBack: _back, editing: _editing),
      RegPage.review => _ReviewStep(flow: _flow, onBack: _back, onEdit: _edit, onSubmitted: _submitted),
    };
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 220),
        child: KeyedSubtree(key: ValueKey(_page), child: page),
      ),
    );
  }
}

/// "Leave registration?" card sheet → true when the merchant chooses Leave.
Future<bool?> showLeaveRegistrationSheet(BuildContext context) => showCardSheet<bool>(
      context,
      builder: (ctx) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SheetHeader(
          'Leave registration?',
          subtitle: 'Your progress will be lost. You’ll need to start again next time.',
          icon: Icons.logout_rounded,
          iconFg: AppColors.danger,
          iconBg: AppColors.dangerBg,
        ),
        const SizedBox(height: 20),
        AppButton(label: 'Keep editing', onPressed: () => Navigator.pop(ctx, false)),
        const SizedBox(height: 10),
        AppButton(label: 'Leave', type: ButtonType.destructive, onPressed: () => Navigator.pop(ctx, true)),
      ]),
    );

// ── Shared step layout ────────────────────────────────────────────
/// Navy header (back · "Step n of 4" · help, title, 4-segment progress) over
/// a white rounded sheet that scrolls, with a sticky bottom CTA.
class RegisterStepScaffold extends StatelessWidget {
  const RegisterStepScaffold({
    super.key,
    required this.step,
    required this.title,
    required this.subtitle,
    required this.onBack,
    required this.children,
    required this.bottom,
  });

  /// 1–4, or 5 for the review ("Final check", full bar).
  final int step;
  final String title, subtitle;
  final VoidCallback onBack;
  final List<Widget> children;
  final List<Widget> bottom;

  @override
  Widget build(BuildContext context) {
    final inset = MediaQuery.paddingOf(context).bottom;
    final keyboard = MediaQuery.viewInsetsOf(context).bottom > 0;
    return Scaffold(
      backgroundColor: AppColors.bgInverse,
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Stack(children: [
          Positioned(right: -120, top: -160, child: Glow(color: AppColors.actionPrimary, size: 320)),
          Positioned(left: -180, top: 20, child: Glow(color: AppColors.info, size: 300, opacity: 0.75)),
          SafeArea(
            bottom: false,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Row(children: [
                    SquareButton(icon: Icons.chevron_left_rounded, dark: true, tooltip: 'Back', onTap: onBack),
                    const Spacer(),
                    DarkPill(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      children: [
                        Text(step > 4 ? tr(context, 'Final check') : trn(context, 'Step {n} of 4', {'n': step}),
                            style: AppText.caption.copyWith(color: Colors.white, fontWeight: FontWeight.w700)),
                      ],
                    ),
                    const Spacer(),
                    SquareButton(
                      icon: Icons.help_outline_rounded,
                      dark: true,
                      tooltip: 'Help',
                      onTap: () => showToast(context, 'Merchant Support is available 7:00 – 22:00 every day', icon: Icons.support_agent_rounded),
                    ),
                  ]),
                  const SizedBox(height: 16),
                  Text(tr(context, title), style: AppText.h2.copyWith(color: Colors.white)),
                  const SizedBox(height: 4),
                  Text(tr(context, subtitle), style: AppText.body.copyWith(color: AppColors.slate400)),
                  const SizedBox(height: 14),
                  Row(children: [
                    for (var i = 1; i <= 4; i++) ...[
                      if (i > 1) const SizedBox(width: 6),
                      Expanded(
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 250),
                          height: 5,
                          decoration: BoxDecoration(
                            color: i < step
                                ? AppColors.green400
                                : i == step
                                    ? AppColors.actionPrimary
                                    : AppColors.slate700,
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                      ),
                    ],
                  ]),
                ]),
              ),
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.bgCanvas,
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(children: [
                    Expanded(
                      child: ListView(
                        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                        padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
                        children: children,
                      ),
                    ),
                    _BottomBar(inset: keyboard ? 0 : inset, children: bottom),
                  ]),
                ),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({required this.inset, required this.children});
  final double inset;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
        padding: EdgeInsets.fromLTRB(24, 12, 24, 12 + inset),
        decoration: BoxDecoration(
          color: AppColors.bgCanvas,
          border: Border(top: BorderSide(color: AppColors.borderDefault)),
        ),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
      );
}

/// Section label inside a step sheet: "Store type" ··· "Pick up to 3".
class _Label extends StatelessWidget {
  const _Label(this.text, {this.trailing, this.top = 20});
  final String text;
  final String? trailing;
  final double top;

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.only(top: top, bottom: 10),
        child: Row(children: [
          Expanded(child: Text(tr(context, text), style: AppText.title)),
          if (trailing != null) Text(trailing!, style: AppText.caption),
        ]),
      );
}

/// Small red "(!) message" line under custom controls.
class _ErrorText extends StatelessWidget {
  const _ErrorText(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Row(children: [
          Icon(Icons.error_outline_rounded, size: 14, color: AppColors.danger),
          const SizedBox(width: 6),
          Expanded(child: Text(tr(context, text), style: AppText.caption.copyWith(color: AppColors.danger))),
        ]),
      );
}

/// Rounded selectable chip (store types, hour presets).
class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.selected, required this.onTap, this.icon});
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Material(
        color: selected ? AppColors.actionPrimarySubtle : AppColors.bgCanvas,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(999),
          side: BorderSide(color: selected ? AppColors.textLink : AppColors.borderDefault, width: selected ? 1.5 : 1),
        ),
        child: InkWell(
          onTap: onTap,
          customBorder: const StadiumBorder(),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              if (icon != null) ...[
                Icon(selected ? Icons.check_rounded : icon, size: 16, color: selected ? AppColors.textLink : AppColors.categoryTone(label).foreground),
                const SizedBox(width: 6),
              ],
              Text(tr(context, label),
                  style: AppText.label.copyWith(color: selected ? AppColors.textLink : AppColors.textBody)),
            ]),
          ),
        ),
      );
}

/// Strength meter + rules checklist (same look as MF4 New password).
class _PasswordChecklist extends StatelessWidget {
  const _PasswordChecklist(this.p);
  final String p;

  bool get len => p.length >= 8;
  bool get mixed => RegExp(r'[a-z]').hasMatch(p) && RegExp(r'[A-Z]').hasMatch(p);
  bool get number => RegExp(r'\d').hasMatch(p);
  bool get symbol => RegExp(r'[^A-Za-z0-9\s]').hasMatch(p);

  @override
  Widget build(BuildContext context) {
    final met = [len, mixed, number, symbol].where((b) => b).length;
    final s = p.isEmpty ? 0 : (met < 1 ? 1 : met);
    final (String label, Color color) = switch (s) {
      0 => ('', AppColors.borderDefault),
      1 => ('Weak', AppColors.danger),
      2 => ('Fair', AppColors.warning),
      3 => ('Strong', AppColors.success),
      _ => ('Very strong', AppColors.success),
    };
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        for (var i = 0; i < 4; i++) ...[
          if (i > 0) const SizedBox(width: 6),
          Expanded(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              height: 5,
              decoration: BoxDecoration(color: i < s ? color : AppColors.borderDefault, borderRadius: BorderRadius.circular(3)),
            ),
          ),
        ],
      ]),
      if (s > 0) ...[
        const SizedBox(height: 6),
        richTemplate(context, 'Strength: {s}', {'s': tr(context, label)},
            style: AppText.caption, boldStyle: AppText.caption.copyWith(color: color, fontWeight: FontWeight.w600)),
      ],
      const SizedBox(height: 12),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(color: AppColors.bgSubtle, borderRadius: BorderRadius.circular(12)),
        child: Column(children: [
          PasswordRule('At least 8 characters', len),
          PasswordRule('Upper- and lower-case letters', mixed),
          PasswordRule('At least one number', number),
          PasswordRule('A symbol (optional, recommended)', symbol, last: true),
        ]),
      ),
    ]);
  }

  static bool valid(String p) =>
      p.length >= 8 && RegExp(r'[a-z]').hasMatch(p) && RegExp(r'[A-Z]').hasMatch(p) && RegExp(r'\d').hasMatch(p);
}

// ══════════════════════════════════════════════════════════════════
// RS2 · Owner account (step 1 of 4)
// ══════════════════════════════════════════════════════════════════
class _OwnerStep extends StatefulWidget {
  const _OwnerStep({required this.flow, required this.onNext, required this.onBack, required this.editing});
  final RegisterFlow flow;
  final VoidCallback onNext, onBack;
  final bool editing;

  @override
  State<_OwnerStep> createState() => _OwnerStepState();
}

class _OwnerStepState extends State<_OwnerStep> {
  RegisterFlow get f => widget.flow;
  String? _nameErr, _phoneErr, _emailErr, _pwErr, _confirmErr, _termsErr;

  bool get _phoneValid => f.phoneDigits.length >= 8 && f.phoneDigits.length <= 10;

  void _continue() {
    FocusScope.of(context).unfocus();
    final name = f.ownerName.text.trim();
    final email = f.email.text.trim();
    final pw = f.password.text;
    setState(() {
      _nameErr = name.isEmpty
          ? 'Enter your full name'
          : (name.length < 2 ? 'Enter your name as it appears on your ID' : null);
      _phoneErr = f.phoneDigits.isEmpty ? 'Enter your phone number' : (!_phoneValid ? 'Enter a valid phone number' : null);
      _emailErr = email.isNotEmpty && !emailPattern.hasMatch(email) ? 'Enter a valid email address' : null;
      _pwErr = pw.isEmpty ? 'Create a password' : (!_PasswordChecklist.valid(pw) ? 'Your password doesn’t meet the rules yet' : null);
      _confirmErr = f.confirm.text.isEmpty
          ? 'Re-enter your password'
          : (f.confirm.text != pw ? 'Passwords don’t match' : null);
      _termsErr = f.terms ? null : 'Please agree to the Merchant terms to continue';
    });
    if ([_nameErr, _phoneErr, _emailErr, _pwErr, _confirmErr, _termsErr].every((e) => e == null)) widget.onNext();
  }

  @override
  Widget build(BuildContext context) {
    final confirmMatch = f.confirm.text.isNotEmpty && f.confirm.text == f.password.text;
    return RegisterStepScaffold(
      step: 1,
      title: 'Owner account',
      subtitle: 'You’ll use this to sign in and manage your store.',
      onBack: widget.onBack,
      bottom: [
        AuthCta(
          label: widget.editing && f.phoneVerified ? 'Save & review' : 'Continue',
          onPressed: _continue,
        ),
      ],
      children: [
        AuthField(
          label: 'Full name',
          controller: f.ownerName,
          hint: 'As shown on your ID',
          icon: Icons.person_outline_rounded,
          action: TextInputAction.next,
          autofill: const [AutofillHints.name],
          tone: _nameErr != null ? FieldTone.error : FieldTone.normal,
          message: _nameErr,
          onChanged: (_) => setState(() => _nameErr = null),
        ),
        const SizedBox(height: 14),
        AuthField(
          label: 'Phone number',
          controller: f.phone,
          hint: '12 345 678',
          icon: Icons.phone_outlined,
          keyboard: TextInputType.phone,
          action: TextInputAction.next,
          autofill: const [AutofillHints.telephoneNumberNational],
          formatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(10), PhoneGroupFormatter()],
          prefix: CountryCodePrefix(code: f.phoneCode, onChanged: (c) => setState(() => f.phoneCode = c)),
          tone: _phoneErr != null ? FieldTone.error : (_phoneValid ? FieldTone.success : FieldTone.normal),
          trailing: _phoneValid && _phoneErr == null
              ? (f.phoneVerified
                  ? Pill.success('Verified', icon: Icons.check_rounded)
                  : Icon(Icons.check_rounded, size: 20, color: AppColors.success))
              : null,
          message: _phoneErr,
          helper: 'We’ll text a 6-digit code to verify this number.',
          onChanged: (_) => setState(() => _phoneErr = null),
        ),
        const SizedBox(height: 14),
        AuthField(
          label: 'Email (optional)',
          controller: f.email,
          hint: 'store@redant.app',
          icon: Icons.mail_outline_rounded,
          keyboard: TextInputType.emailAddress,
          action: TextInputAction.next,
          autofill: const [AutofillHints.email],
          tone: _emailErr != null ? FieldTone.error : FieldTone.normal,
          message: _emailErr,
          helper: 'For receipts, payout statements and security notices.',
          onChanged: (_) => setState(() => _emailErr = null),
        ),
        const SizedBox(height: 14),
        AuthField(
          label: 'Password',
          controller: f.password,
          hint: 'Create a password',
          icon: Icons.lock_outline_rounded,
          password: true,
          action: TextInputAction.next,
          autofill: const [AutofillHints.newPassword],
          tone: _pwErr != null ? FieldTone.error : FieldTone.normal,
          message: _pwErr,
          onChanged: (_) => setState(() => _pwErr = null),
        ),
        const SizedBox(height: 8),
        _PasswordChecklist(f.password.text),
        const SizedBox(height: 14),
        AuthField(
          label: 'Confirm password',
          controller: f.confirm,
          hint: 'Re-enter your password',
          icon: Icons.lock_outline_rounded,
          password: true,
          action: TextInputAction.done,
          autofill: const [AutofillHints.newPassword],
          tone: _confirmErr != null
              ? FieldTone.error
              : (f.confirm.text.isEmpty ? FieldTone.normal : (confirmMatch ? FieldTone.success : FieldTone.error)),
          message: _confirmErr ?? (f.confirm.text.isEmpty ? null : (confirmMatch ? 'Passwords match' : 'Passwords don’t match')),
          onChanged: (_) => setState(() => _confirmErr = null),
        ),
        const SizedBox(height: 16),
        AuthCheckbox(
          value: f.terms,
          label: 'I agree to the Merchant terms',
          sub: 'Including the commission rates, payout rules and privacy policy.',
          onChanged: (v) => setState(() {
            f.terms = v;
            _termsErr = null;
          }),
        ),
        if (_termsErr != null) _ErrorText(_termsErr!),
      ],
    );
  }
}

// ── RS2b · Verify phone (OTP) ─────────────────────────────────────
class _PhoneOtpStep extends StatefulWidget {
  const _PhoneOtpStep({required this.flow, required this.onNext, required this.onBack});
  final RegisterFlow flow;
  final VoidCallback onNext, onBack;

  @override
  State<_PhoneOtpStep> createState() => _PhoneOtpStepState();
}

class _PhoneOtpStepState extends State<_PhoneOtpStep> {
  static const _resendSeconds = 60;
  static const _maxTries = 3;

  final _code = TextEditingController();
  final _otpKey = GlobalKey<OtpInputState>();
  late final Countdown _timer = Countdown(() {
    if (mounted) setState(() {});
  });
  int _triesLeft = _maxTries;
  bool _wrong = false;
  bool _verifying = false;

  @override
  void initState() {
    super.initState();
    _timer.start(_resendSeconds);
  }

  @override
  void dispose() {
    _timer.dispose();
    _code.dispose();
    super.dispose();
  }

  bool get _complete => _code.text.length == OtpInput.length;
  bool get _blocked => _triesLeft <= 0;

  void _resend() {
    _timer.start(_resendSeconds);
    setState(() {
      _code.clear();
      _wrong = false;
      _triesLeft = _maxTries;
    });
    _otpKey.currentState?.requestFocus();
    showToast(context, 'A new code has been sent', icon: Icons.sms_outlined);
  }

  Future<void> _verify() async {
    if (!_complete || _blocked) return;
    FocusScope.of(context).unfocus();
    setState(() => _verifying = true);
    await Future.delayed(const Duration(milliseconds: 800));
    if (!mounted) return;
    if (_code.text == '000000') {
      setState(() {
        _verifying = false;
        _wrong = true;
        _triesLeft--;
      });
      return;
    }
    widget.flow.verifiedPhone = widget.flow.phoneKey;
    showToast(context, 'Phone number verified', icon: Icons.verified_outlined);
    widget.onNext();
  }

  @override
  Widget build(BuildContext context) {
    final f = widget.flow;
    return RegisterStepScaffold(
      step: 1,
      title: 'Verify your phone',
      subtitle: 'One quick check so customers and riders can reach you.',
      onBack: widget.onBack,
      bottom: [
        AuthCta(
          label: 'Verify phone',
          loading: _verifying,
          loadingLabel: 'Verifying…',
          onPressed: _complete && !_blocked ? _verify : null,
        ),
      ],
      children: [
        const Align(alignment: Alignment.centerLeft, child: AuthIconBadge(Icons.sms_outlined)),
        const SizedBox(height: 16),
        richTemplate(context, 'Enter the 6-digit code we sent to {p}.', {'p': maskPhone(f.phoneCode, f.phoneDigits)}),
        const SizedBox(height: 4),
        Align(
          alignment: Alignment.centerLeft,
          child: InkWell(
            onTap: widget.onBack,
            borderRadius: BorderRadius.circular(6),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Text(tr(context, 'Change number'), style: AppText.label.copyWith(color: AppColors.textLink)),
            ),
          ),
        ),
        const SizedBox(height: 16),
        OtpInput(
          key: _otpKey,
          controller: _code,
          enabled: !_verifying,
          tone: _wrong ? OtpTone.error : OtpTone.normal,
          onChanged: (_) => setState(() => _wrong = false),
        ),
        if (_wrong || _blocked) ...[
          const SizedBox(height: 12),
          OtpErrorLine(
            _blocked
                ? tr(context, 'Too many wrong tries. Send a new code.')
                : (_triesLeft == 1
                    ? tr(context, 'That code is incorrect · 1 try left')
                    : trn(context, 'That code is incorrect · {n} tries left', {'n': _triesLeft})),
          ),
        ],
        const SizedBox(height: 14),
        ResendRow(secondsLeft: _timer.left, urgent: _blocked, onResend: _resend),
        const SizedBox(height: 18),
        const AuthAlert('Red Ant will never ask for this code by phone or chat. Don’t share it — not even with Red Ant support.'),
      ],
    );
  }
}

// ══════════════════════════════════════════════════════════════════
// RS3 · Store details (step 2 of 4)
// ══════════════════════════════════════════════════════════════════
const _typeIcons = <String, IconData>{
  'Bakery': Icons.bakery_dining_outlined,
  'Café': Icons.local_cafe_outlined,
  'Restaurant': Icons.restaurant_outlined,
  'Grocery': Icons.local_grocery_store_outlined,
  'Beauty': Icons.spa_outlined,
  'Electronics': Icons.devices_other_outlined,
  'Fashion': Icons.checkroom_outlined,
  'Other': Icons.category_outlined,
};

/// Hour presets: (opens, closes) — null = open 24 hours.
const _hourPresets = <(TimeOfDay, TimeOfDay)?>[
  (TimeOfDay(hour: 8, minute: 0), TimeOfDay(hour: 21, minute: 0)),
  (TimeOfDay(hour: 7, minute: 0), TimeOfDay(hour: 22, minute: 0)),
  (TimeOfDay(hour: 10, minute: 0), TimeOfDay(hour: 22, minute: 0)),
  null,
];

class _StoreStep extends StatefulWidget {
  const _StoreStep({required this.flow, required this.onNext, required this.onBack, required this.editing});
  final RegisterFlow flow;
  final VoidCallback onNext, onBack;
  final bool editing;

  @override
  State<_StoreStep> createState() => _StoreStepState();
}

class _StoreStepState extends State<_StoreStep> {
  RegisterFlow get f => widget.flow;
  String? _nameErr, _typeErr, _phoneErr, _addressErr, _hoursErr;

  bool get _storePhoneValid => f.storePhoneDigits.length >= 8 && f.storePhoneDigits.length <= 10;

  void _toggleType(String t) {
    setState(() {
      _typeErr = null;
      if (f.types.contains(t)) {
        f.types.remove(t);
      } else if (f.types.length >= RegisterFlow.maxTypes) {
        showToast(context, 'You can pick up to 3 store types', icon: Icons.info_outline_rounded);
      } else {
        f.types.add(t);
      }
    });
  }

  void _sameAsOwner(bool v) {
    setState(() {
      f.storeSameAsOwner = v;
      _phoneErr = null;
      if (v) {
        f.storePhoneCode = f.phoneCode;
        f.storePhone.text = PhoneGroupFormatter()
            .formatEditUpdate(TextEditingValue.empty, TextEditingValue(text: f.phoneDigits))
            .text;
      }
    });
  }

  Future<void> _pickLocation() async {
    // StoreLocationScreen writes the pin into StoreMedia (the live store's
    // profile). Registration is a different store, so restore it afterwards.
    final media = StoreMedia.instance;
    final (addr, area, landmark) = (media.address, media.area, media.landmark);
    final picked = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => StoreLocationScreen(initialAddress: f.address)),
    );
    media.setAddress(addr, area: area, landmark: landmark);
    if (picked != null && mounted) {
      setState(() {
        f.address = picked;
        _addressErr = null;
      });
    }
  }

  int get _presetIndex {
    if (f.allDay) return 3;
    for (var i = 0; i < 3; i++) {
      final p = _hourPresets[i]!;
      if (p.$1 == f.opens && p.$2 == f.closes) return i;
    }
    return 4; // Custom
  }

  void _setPreset(int i) {
    setState(() {
      _hoursErr = null;
      if (i == 3) {
        f.allDay = true;
      } else {
        f.allDay = false;
        f.opens = _hourPresets[i]!.$1;
        f.closes = _hourPresets[i]!.$2;
      }
    });
  }

  Future<TimeOfDay?> _time(TimeOfDay initial, String help) => showTimePicker(
        context: context,
        initialTime: initial,
        helpText: tr(context, help),
        cancelText: tr(context, 'Cancel'),
        confirmText: tr(context, 'OK'),
        builder: (ctx, child) => MediaQuery(data: MediaQuery.of(ctx).copyWith(alwaysUse24HourFormat: true), child: child!),
      );

  Future<void> _pickOpens() async {
    final t = await _time(f.opens, 'Opens at');
    if (t == null || !mounted) return;
    setState(() {
      f.allDay = false;
      f.opens = t;
      _hoursErr = null;
    });
  }

  Future<void> _pickCloses() async {
    final t = await _time(f.closes, 'Closes at');
    if (t == null || !mounted) return;
    setState(() {
      f.allDay = false;
      f.closes = t;
      _hoursErr = null;
    });
  }

  Future<void> _custom() async {
    await _pickOpens();
    if (mounted) await _pickCloses();
  }

  Future<void> _photo({required bool cover}) async {
    final current = cover ? f.cover : f.logo;
    final src = await _showPhotoSourceSheet(
      context,
      title: cover ? 'Add a cover photo' : 'Add your store logo',
      subtitle: cover ? 'Wide · min 1200×500 px · JPG or PNG, max 10 MB' : 'Square · min 512×512 px · JPG or PNG, max 5 MB',
      canRemove: current != null,
    );
    if (src == null || !mounted) return;
    if (src == _remove) {
      setState(() => cover ? f.cover = null : f.logo = null);
      return;
    }
    final p = await pickPhoto(context, target: cover ? PhotoTarget.cover : PhotoTarget.logo, source: src.source!);
    if (p == null || !mounted) return;
    setState(() => cover ? f.cover = p : f.logo = p);
  }

  void _continue() {
    FocusScope.of(context).unfocus();
    setState(() {
      _nameErr = f.storeName.text.trim().isEmpty ? 'Enter your store name' : null;
      _typeErr = f.types.isEmpty ? 'Choose at least one store type' : null;
      _phoneErr = f.storePhoneDigits.isEmpty
          ? 'Enter a phone number for your store'
          : (!_storePhoneValid ? 'Enter a valid phone number' : null);
      _addressErr = f.address == null ? 'Pin your store location on the map' : null;
      _hoursErr = !f.allDay && f.opens == f.closes ? 'Opening and closing times can’t be the same' : null;
    });
    if ([_nameErr, _typeErr, _phoneErr, _addressErr, _hoursErr].every((e) => e == null)) widget.onNext();
  }

  @override
  Widget build(BuildContext context) {
    const presetLabels = ['08:00 – 21:00', '07:00 – 22:00', '10:00 – 22:00', 'Open 24 hours', 'Custom'];
    final preset = _presetIndex;
    return RegisterStepScaffold(
      step: 2,
      title: 'Store details',
      subtitle: 'This is what customers see in the Red Ant app.',
      onBack: widget.onBack,
      bottom: [AuthCta(label: widget.editing ? 'Save & review' : 'Continue', onPressed: _continue)],
      children: [
        AuthField(
          label: 'Store name',
          controller: f.storeName,
          hint: 'e.g. Sunrise Bakery',
          icon: Icons.storefront_outlined,
          action: TextInputAction.next,
          tone: _nameErr != null ? FieldTone.error : FieldTone.normal,
          message: _nameErr,
          onChanged: (_) => setState(() => _nameErr = null),
        ),
        _Label('Store type', trailing: '${f.types.length}/${RegisterFlow.maxTypes}'),
        Text(tr(context, 'Pick up to 3 that describe what you sell.'), style: AppText.caption.copyWith(fontWeight: FontWeight.w400)),
        const SizedBox(height: 10),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final t in RegisterFlow.storeTypes)
            _Chip(label: t, icon: _typeIcons[t], selected: f.types.contains(t), onTap: () => _toggleType(t)),
        ]),
        if (_typeErr != null) _ErrorText(_typeErr!),
        const SizedBox(height: 20),
        AuthField(
          label: 'Store phone',
          controller: f.storePhone,
          hint: '12 345 678',
          icon: Icons.call_outlined,
          keyboard: TextInputType.phone,
          enabled: !f.storeSameAsOwner,
          formatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(10), PhoneGroupFormatter()],
          prefix: CountryCodePrefix(
            code: f.storePhoneCode,
            enabled: !f.storeSameAsOwner,
            onChanged: (c) => setState(() => f.storePhoneCode = c),
          ),
          tone: _phoneErr != null ? FieldTone.error : FieldTone.normal,
          message: _phoneErr,
          helper: 'Customers and riders call this number about orders.',
          onChanged: (_) => setState(() => _phoneErr = null),
        ),
        const SizedBox(height: 8),
        AuthCheckbox(value: f.storeSameAsOwner, label: 'Same as my phone number', onChanged: _sameAsOwner),
        const _Label('Store location'),
        _AddressRow(address: f.address, error: _addressErr != null, onTap: _pickLocation),
        if (_addressErr != null) _ErrorText(_addressErr!),
        const _Label('Opening hours'),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (var i = 0; i < presetLabels.length; i++)
            _Chip(label: presetLabels[i], selected: preset == i, onTap: () => i == 4 ? _custom() : _setPreset(i)),
        ]),
        if (!f.allDay) ...[
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: _TimeTile(label: 'Opens', time: f.opens, onTap: _pickOpens)),
            const SizedBox(width: 10),
            Expanded(child: _TimeTile(label: 'Closes', time: f.closes, onTap: _pickCloses)),
          ]),
        ],
        if (_hoursErr != null) _ErrorText(_hoursErr!),
        const SizedBox(height: 6),
        Text(tr(context, 'Every day. You can set different hours per day later in Store profile.'),
            style: AppText.caption.copyWith(fontWeight: FontWeight.w400)),
        const _Label('Logo & cover photo', trailing: null),
        Text(tr(context, 'Optional — stores with photos get more orders.'), style: AppText.caption.copyWith(fontWeight: FontWeight.w400)),
        const SizedBox(height: 10),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _PhotoTile(label: 'Logo', photo: f.logo, circle: true, onTap: () => _photo(cover: false)),
          const SizedBox(width: 12),
          Expanded(child: _PhotoTile(label: 'Cover photo', photo: f.cover, wide: true, onTap: () => _photo(cover: true))),
        ]),
      ],
    );
  }
}

class _AddressRow extends StatelessWidget {
  const _AddressRow({required this.address, required this.error, required this.onTap});
  final String? address;
  final bool error;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final set = address != null;
    return Material(
      color: error ? AppColors.dangerBg : (set ? AppColors.bgCanvas : AppColors.bgSubtle),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: error ? AppColors.danger : (set ? AppColors.success : AppColors.borderDefault),
          width: error ? 1.5 : 1,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(children: [
            IconTile(Icons.location_on_outlined,
                fg: set ? AppColors.success : AppColors.actionPrimary, bg: set ? AppColors.successBg : AppColors.actionPrimarySubtle, size: 36),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(set ? address! : tr(context, 'Set store location'), style: AppText.bodyStrong),
                const SizedBox(height: 2),
                Text(tr(context, set ? 'Tap to move the pin' : 'Drop a pin so riders find your door'),
                    style: AppText.caption.copyWith(fontWeight: FontWeight.w400)),
              ]),
            ),
            Icon(Icons.chevron_right_rounded, color: AppColors.textDisabled),
          ]),
        ),
      ),
    );
  }
}

class _TimeTile extends StatelessWidget {
  const _TimeTile({required this.label, required this.time, required this.onTap});
  final String label;
  final TimeOfDay time;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: AppColors.bgCanvas,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: AppColors.borderDefault)),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(children: [
              Icon(Icons.schedule_rounded, size: 18, color: AppColors.textSecondary),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(tr(context, label), style: AppText.caption),
                  Text(RegisterFlow.hm(time), style: AppText.title),
                ]),
              ),
              Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: AppColors.textDisabled),
            ]),
          ),
        ),
      );
}

/// Logo (square, round preview) / cover (wide) tile.
class _PhotoTile extends StatelessWidget {
  const _PhotoTile({required this.label, required this.photo, required this.onTap, this.circle = false, this.wide = false});
  final String label;
  final MockPhoto? photo;
  final VoidCallback onTap;
  final bool circle, wide;

  @override
  Widget build(BuildContext context) {
    const h = 96.0;
    final p = photo;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          width: wide ? double.infinity : h,
          height: h,
          decoration: BoxDecoration(
            color: AppColors.bgSubtle,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: p != null ? AppColors.success : AppColors.borderStrong),
          ),
          clipBehavior: Clip.antiAlias,
          alignment: Alignment.center,
          child: p != null
              ? (wide
                  ? LayoutBuilder(builder: (_, c) => MockPhotoView(p, size: h, width: c.maxWidth, radius: 0))
                  : MockPhotoView(p, size: 72, circle: circle))
              : Column(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.add_a_photo_outlined, size: 22, color: AppColors.textSecondary),
                  const SizedBox(height: 6),
                  Text(tr(context, 'Add'), style: AppText.label.copyWith(color: AppColors.textLink)),
                ]),
        ),
      ),
      const SizedBox(height: 6),
      Text(tr(context, label), style: AppText.caption.copyWith(color: AppColors.textBody, fontWeight: FontWeight.w600)),
    ]);
  }
}

// ── Photo source card sheet ───────────────────────────────────────
class _SourceChoice {
  const _SourceChoice(this.source);
  final PhotoSource? source;
}

const _remove = _SourceChoice(null);

/// Camera / gallery (/ files) chooser. Returns [_remove] for "Remove".
Future<_SourceChoice?> _showPhotoSourceSheet(BuildContext context,
        {required String title, required String subtitle, bool files = false, bool canRemove = false}) =>
    showCardSheet<_SourceChoice>(
      context,
      builder: (ctx) {
        Widget row(IconData icon, String label, String sub, _SourceChoice value, {bool danger = false}) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Material(
                color: AppColors.bgCanvas,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: BorderSide(color: AppColors.borderDefault)),
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => Navigator.pop(ctx, value),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    child: Row(children: [
                      IconTile(icon,
                          fg: danger ? AppColors.danger : AppColors.textPrimary, bg: danger ? AppColors.dangerBg : AppColors.bgMuted, size: 38),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(tr(ctx, label), style: AppText.bodyStrong.copyWith(color: danger ? AppColors.danger : AppColors.textPrimary)),
                          Text(tr(ctx, sub), style: AppText.caption.copyWith(fontWeight: FontWeight.w400)),
                        ]),
                      ),
                      Icon(Icons.chevron_right_rounded, color: AppColors.textDisabled),
                    ]),
                  ),
                ),
              ),
            );
        return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SheetHeader(title, subtitle: subtitle),
          const SizedBox(height: 16),
          row(Icons.photo_camera_outlined, 'Take photo', 'Use your phone camera', const _SourceChoice(PhotoSource.camera)),
          row(Icons.image_outlined, 'Choose from gallery', 'Pick a photo you already have', const _SourceChoice(PhotoSource.gallery)),
          if (files) row(Icons.folder_open_outlined, 'Browse files', 'PDF scans or saved images', const _SourceChoice(PhotoSource.files)),
          if (canRemove) row(Icons.delete_outline_rounded, 'Remove', 'Clear this photo', _remove, danger: true),
          const SizedBox(height: 4),
          AppButton(label: 'Cancel', type: ButtonType.ghost, onPressed: () => Navigator.pop(ctx)),
        ]);
      },
    );

// ══════════════════════════════════════════════════════════════════
// RS4 · Documents (step 3 of 4)
// ══════════════════════════════════════════════════════════════════
enum _Doc { idFront, idBack, licence }

class _DocumentsStep extends StatefulWidget {
  const _DocumentsStep({required this.flow, required this.onNext, required this.onBack, required this.editing});
  final RegisterFlow flow;
  final VoidCallback onNext, onBack;
  final bool editing;

  @override
  State<_DocumentsStep> createState() => _DocumentsStepState();
}

class _DocumentsStepState extends State<_DocumentsStep> {
  RegisterFlow get f => widget.flow;
  final _errors = <_Doc>{};

  MockPhoto? _get(_Doc d) => switch (d) { _Doc.idFront => f.idFront, _Doc.idBack => f.idBack, _Doc.licence => f.licence };

  void _set(_Doc d, MockPhoto? p) => setState(() {
        switch (d) {
          case _Doc.idFront:
            f.idFront = p;
          case _Doc.idBack:
            f.idBack = p;
          case _Doc.licence:
            f.licence = p;
        }
        if (p != null) _errors.remove(d);
      });

  Future<void> _upload(_Doc d, String title) async {
    final src = await _showPhotoSourceSheet(
      context,
      title: title,
      subtitle: 'Make sure all four corners are visible and the text is sharp.',
      files: true,
    );
    if (src?.source == null || !mounted) return;
    final p = await pickPhoto(context, target: PhotoTarget.product, source: src!.source!);
    if (p == null || !mounted) return;
    _set(d, p);
    showToast(context, 'Document uploaded', icon: Icons.cloud_done_outlined);
  }

  void _continue() {
    setState(() {
      _errors.clear();
      if (f.idFront == null) _errors.add(_Doc.idFront);
      if (f.idBack == null) _errors.add(_Doc.idBack);
      if (!f.homeBusiness && f.licence == null) _errors.add(_Doc.licence);
    });
    if (_errors.isEmpty) widget.onNext();
  }

  Widget _tile(_Doc d, String title, String sub, IconData icon) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: _DocTile(
          title: title,
          sub: sub,
          icon: icon,
          photo: _get(d),
          error: _errors.contains(d),
          onUpload: () => _upload(d, title),
          onRemove: () => _set(d, null),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return RegisterStepScaffold(
      step: 3,
      title: 'Documents',
      subtitle: 'We check these once to confirm who owns the store.',
      onBack: widget.onBack,
      bottom: [AuthCta(label: widget.editing ? 'Save & review' : 'Continue', onPressed: _continue)],
      children: [
        const AuthAlert('Your documents are encrypted and only used to verify your store.'),
        const _Label('Owner ID card or passport'),
        _tile(_Doc.idFront, 'ID card · front', 'The side with your photo', Icons.badge_outlined),
        _tile(_Doc.idBack, 'ID card · back', 'Or the photo page of your passport', Icons.credit_card_outlined),
        if (_errors.contains(_Doc.idFront) || _errors.contains(_Doc.idBack))
          const Padding(padding: EdgeInsets.only(bottom: 6), child: _ErrorText('Upload both sides of your ID to continue')),
        const _Label('Business licence'),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.bgSubtle,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.borderDefault),
          ),
          child: Row(children: [
            Icon(Icons.home_work_outlined, size: 20, color: AppColors.textSecondary),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(tr(context, 'I’m a home business'), style: AppText.bodyStrong),
                Text(tr(context, 'No licence needed — we’ll verify your ID only.'),
                    style: AppText.caption.copyWith(fontWeight: FontWeight.w400)),
              ]),
            ),
            Switch(
              value: f.homeBusiness,
              activeTrackColor: AppColors.actionPrimary,
              activeThumbColor: Colors.white,
              onChanged: (v) => setState(() {
                f.homeBusiness = v;
                _errors.remove(_Doc.licence);
              }),
            ),
          ]),
        ),
        const SizedBox(height: 10),
        if (!f.homeBusiness) ...[
          _tile(_Doc.licence, 'Business licence', 'Patent tax certificate or commercial registration', Icons.description_outlined),
          if (_errors.contains(_Doc.licence)) const _ErrorText('Upload your business licence, or turn on “I’m a home business”'),
        ] else if (f.licence != null)
          _tile(_Doc.licence, 'Business licence', 'Optional for home businesses', Icons.description_outlined),
      ],
    );
  }
}

class _DocTile extends StatelessWidget {
  const _DocTile({
    required this.title,
    required this.sub,
    required this.icon,
    required this.photo,
    required this.error,
    required this.onUpload,
    required this.onRemove,
  });
  final String title, sub;
  final IconData icon;
  final MockPhoto? photo;
  final bool error;
  final VoidCallback onUpload, onRemove;

  @override
  Widget build(BuildContext context) {
    final p = photo;
    final done = p != null;
    return Material(
      color: error ? AppColors.dangerBg : AppColors.bgCanvas,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: error ? AppColors.danger : (done ? AppColors.success : AppColors.borderDefault),
          width: error ? 1.5 : 1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onUpload,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(children: [
            if (done)
              MockPhotoView(p, size: 52, radius: 10)
            else
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: AppColors.bgSubtle,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.borderStrong),
                ),
                child: Icon(icon, size: 22, color: AppColors.textSecondary),
              ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(tr(context, title), style: AppText.bodyStrong.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                if (done)
                  Wrap(spacing: 6, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
                    Pill.success('Uploaded', icon: Icons.check_rounded),
                    Text(p.label, style: AppText.caption.copyWith(fontWeight: FontWeight.w400)),
                  ])
                else
                  Text(tr(context, sub), style: AppText.caption.copyWith(fontWeight: FontWeight.w400)),
              ]),
            ),
            const SizedBox(width: 8),
            if (done)
              TextButton(
                onPressed: onRemove,
                style: TextButton.styleFrom(foregroundColor: AppColors.danger, padding: const EdgeInsets.symmetric(horizontal: 8)),
                child: Text(tr(context, 'Remove'), style: AppText.label.copyWith(color: AppColors.danger)),
              )
            else
              Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.upload_rounded, size: 18, color: AppColors.textLink),
                const SizedBox(width: 4),
                Text(tr(context, 'Upload'), style: AppText.label.copyWith(color: AppColors.textLink)),
              ]),
          ]),
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════
// RS5 · Payouts (step 4 of 4)
// ══════════════════════════════════════════════════════════════════
class _PayoutsStep extends StatefulWidget {
  const _PayoutsStep({required this.flow, required this.onNext, required this.onBack, required this.editing});
  final RegisterFlow flow;
  final VoidCallback onNext, onBack;
  final bool editing;

  @override
  State<_PayoutsStep> createState() => _PayoutsStepState();
}

class _PayoutsStepState extends State<_PayoutsStep> {
  RegisterFlow get f => widget.flow;
  String? _bankErr, _otherErr, _holderErr, _accountErr;

  void _continue() {
    FocusScope.of(context).unfocus();
    final n = f.accountDigits.length;
    setState(() {
      _bankErr = f.bank == null ? 'Choose the bank for your payouts' : null;
      _otherErr = f.bank == 'Other' && f.bankOther.text.trim().isEmpty ? 'Enter your bank’s name' : null;
      _holderErr = f.holder.text.trim().isEmpty ? 'Enter the account holder’s name' : null;
      _accountErr = n == 0 ? 'Enter your account number' : (n < 6 || n > 16 ? 'Account numbers have 6 to 16 digits' : null);
    });
    if ([_bankErr, _otherErr, _holderErr, _accountErr].every((e) => e == null)) widget.onNext();
  }

  @override
  Widget build(BuildContext context) {
    final banks = <(String, String, Color)>[
      ('ABA', 'ABA Bank', AppColors.info),
      ('ACLEDA', 'ACLEDA Bank', AppColors.warning),
      ('Wing', 'Wing Bank', AppColors.success),
      ('Canadia', 'Canadia Bank', AppColors.violet),
      ('Other', 'Other bank', AppColors.textSecondary),
    ];
    Widget tile((String, String, Color) b) => _BankTile(
          code: b.$1,
          name: b.$2,
          color: b.$3,
          selected: f.bank == b.$1,
          onTap: () => setState(() {
            f.bank = b.$1;
            _bankErr = null;
          }),
        );
    return RegisterStepScaffold(
      step: 4,
      title: 'Payouts',
      subtitle: 'Where Red Ant sends the money from your sales.',
      onBack: widget.onBack,
      bottom: [AuthCta(label: 'Review application', onPressed: _continue)],
      children: [
        const _Label('Bank', top: 0),
        for (var i = 0; i < banks.length; i += 2) ...[
          if (i > 0) const SizedBox(height: 10),
          Row(children: [
            Expanded(child: tile(banks[i])),
            const SizedBox(width: 10),
            Expanded(child: i + 1 < banks.length ? tile(banks[i + 1]) : const SizedBox()),
          ]),
        ],
        if (_bankErr != null) _ErrorText(_bankErr!),
        if (f.bank == 'Other') ...[
          const SizedBox(height: 14),
          AuthField(
            label: 'Bank name',
            controller: f.bankOther,
            hint: 'e.g. Prince Bank',
            icon: Icons.account_balance_outlined,
            action: TextInputAction.next,
            tone: _otherErr != null ? FieldTone.error : FieldTone.normal,
            message: _otherErr,
            onChanged: (_) => setState(() => _otherErr = null),
          ),
        ],
        const SizedBox(height: 18),
        AuthField(
          label: 'Account holder name',
          controller: f.holder,
          hint: 'Exactly as on your bank account',
          icon: Icons.person_outline_rounded,
          action: TextInputAction.next,
          tone: _holderErr != null ? FieldTone.error : FieldTone.normal,
          message: _holderErr,
          helper: 'Must match the owner or the registered business name.',
          onChanged: (_) => setState(() => _holderErr = null),
        ),
        const SizedBox(height: 14),
        AuthField(
          label: 'Account number',
          controller: f.account,
          hint: '6–16 digits',
          icon: Icons.numbers_rounded,
          keyboard: TextInputType.number,
          action: TextInputAction.done,
          formatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(16)],
          tone: _accountErr != null ? FieldTone.error : FieldTone.normal,
          message: _accountErr,
          onChanged: (_) => setState(() => _accountErr = null),
        ),
        const _Label('Payout schedule'),
        OptionTile(
          label: 'Weekly · every Monday',
          sub: 'Sales from Monday to Sunday, paid the next Monday',
          icon: Icons.event_repeat_rounded,
          selected: f.schedule == 'weekly',
          onTap: () => setState(() => f.schedule = 'weekly'),
        ),
        OptionTile(
          label: 'Daily',
          sub: 'Yesterday’s sales, paid every business day',
          icon: Icons.today_outlined,
          selected: f.schedule == 'daily',
          onTap: () => setState(() => f.schedule = 'daily'),
        ),
        const SizedBox(height: 6),
        const AuthAlert('You can change your bank or schedule later in Profile › Payouts.', icon: Icons.info_outline_rounded),
      ],
    );
  }
}

class _BankTile extends StatelessWidget {
  const _BankTile({required this.code, required this.name, required this.color, required this.selected, required this.onTap});
  final String code, name;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: selected ? AppColors.actionPrimarySubtle : AppColors.bgCanvas,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: selected ? AppColors.textLink : AppColors.borderDefault, width: selected ? 1.5 : 1),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(children: [
              Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(10)),
                child: code == 'Other'
                    ? const Icon(Icons.account_balance_outlined, size: 18, color: Colors.white)
                    : Text(code.substring(0, 1), style: AppText.title.copyWith(color: Colors.white, fontWeight: FontWeight.w800)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(tr(context, name), maxLines: 2, overflow: TextOverflow.ellipsis, style: AppText.label),
              ),
              if (selected) Icon(Icons.check_circle_rounded, size: 18, color: AppColors.textLink),
            ]),
          ),
        ),
      );
}

// ══════════════════════════════════════════════════════════════════
// RS6 · Review & submit
// ══════════════════════════════════════════════════════════════════
class _ReviewStep extends StatefulWidget {
  const _ReviewStep({required this.flow, required this.onBack, required this.onEdit, required this.onSubmitted});
  final RegisterFlow flow;
  final VoidCallback onBack, onSubmitted;
  final ValueChanged<RegPage> onEdit;

  @override
  State<_ReviewStep> createState() => _ReviewStepState();
}

class _ReviewStepState extends State<_ReviewStep> {
  RegisterFlow get f => widget.flow;
  bool _confirmed = false;
  bool _submitting = false;

  Future<void> _submit() async {
    setState(() => _submitting = true);
    await Future.delayed(const Duration(milliseconds: 1200));
    if (!mounted) return;
    widget.onSubmitted();
  }

  String _phone(String code, String digits) =>
      '$code ${PhoneGroupFormatter().formatEditUpdate(TextEditingValue.empty, TextEditingValue(text: digits)).text}';

  @override
  Widget build(BuildContext context) {
    final dash = '—';
    final email = f.email.text.trim();
    final acct = f.accountDigits;
    final photos = [if (f.logo != null) tr(context, 'Logo'), if (f.cover != null) tr(context, 'Cover photo')];
    return RegisterStepScaffold(
      step: 5,
      title: 'Review & submit',
      subtitle: 'Check everything before we start reviewing your store.',
      onBack: widget.onBack,
      bottom: [
        AuthCta(
          label: 'Submit application',
          arrow: false,
          icon: Icons.send_rounded,
          loading: _submitting,
          loadingLabel: 'Submitting…',
          onPressed: _confirmed ? _submit : null,
        ),
      ],
      children: [
        _ReviewCard(
          icon: Icons.person_outline_rounded,
          title: 'Owner account',
          onEdit: _submitting ? null : () => widget.onEdit(RegPage.owner),
          rows: [
            ('Full name', Text(f.ownerName.text.trim())),
            (
              'Phone number',
              Wrap(alignment: WrapAlignment.end, spacing: 6, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
                Text(_phone(f.phoneCode, f.phoneDigits)),
                Pill.success('Verified', icon: Icons.check_rounded),
              ])
            ),
            ('Email', Text(email.isEmpty ? dash : email)),
            ('Password', const Text('••••••••')),
          ],
        ),
        _ReviewCard(
          icon: Icons.storefront_outlined,
          title: 'Store details',
          onEdit: _submitting ? null : () => widget.onEdit(RegPage.store),
          rows: [
            ('Store name', Text(f.storeName.text.trim())),
            ('Store type', Text(f.types.map((t) => tr(context, t)).join(', '))),
            ('Store phone', Text(_phone(f.storePhoneCode, f.storePhoneDigits))),
            ('Location', Text(f.address ?? dash)),
            ('Opening hours', Text(f.hoursText ?? tr(context, 'Open 24 hours'))),
            ('Photos', Text(photos.isEmpty ? tr(context, 'None yet') : photos.join(', '))),
          ],
        ),
        _ReviewCard(
          icon: Icons.badge_outlined,
          title: 'Documents',
          onEdit: _submitting ? null : () => widget.onEdit(RegPage.documents),
          rows: [
            ('ID card · front', _uploaded(f.idFront != null)),
            ('ID card · back', _uploaded(f.idBack != null)),
            (
              'Business licence',
              f.licence != null
                  ? _uploaded(true)
                  : Text(tr(context, f.homeBusiness ? 'Home business · not needed' : 'Missing')),
            ),
          ],
        ),
        _ReviewCard(
          icon: Icons.account_balance_outlined,
          title: 'Payouts',
          onEdit: _submitting ? null : () => widget.onEdit(RegPage.payouts),
          rows: [
            ('Bank', Text(f.bank == 'Other' ? f.bankLabel : '${f.bank} Bank')),
            ('Account holder', Text(f.holder.text.trim())),
            ('Account number', Text(acct.length > 4 ? '•••• ${acct.substring(acct.length - 4)}' : acct)),
            ('Schedule', Text(tr(context, f.schedule == 'weekly' ? 'Weekly · every Monday' : 'Daily'))),
          ],
        ),
        const SizedBox(height: 4),
        AuthCheckbox(
          value: _confirmed,
          enabled: !_submitting,
          label: 'I confirm this information is correct',
          sub: 'Wrong details can delay your review or your payouts.',
          onChanged: (v) => setState(() => _confirmed = v),
        ),
      ],
    );
  }

  Widget _uploaded(bool ok) => ok
      ? Align(alignment: Alignment.centerRight, child: Pill.success('Uploaded', icon: Icons.check_rounded))
      : Align(alignment: Alignment.centerRight, child: Pill.danger('Missing'));
}

class _ReviewCard extends StatelessWidget {
  const _ReviewCard({required this.icon, required this.title, required this.rows, required this.onEdit});
  final IconData icon;
  final String title;
  final List<(String, Widget)> rows;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final valueStyle = AppText.bodyStrong;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.bgCanvas,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.borderDefault),
        ),
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            IconTile(icon, size: 32, iconSize: 17),
            const SizedBox(width: 10),
            Expanded(child: Text(tr(context, title), style: AppText.title)),
            TextButton.icon(
              onPressed: onEdit,
              style: TextButton.styleFrom(foregroundColor: AppColors.textLink, padding: const EdgeInsets.symmetric(horizontal: 8)),
              icon: Icon(Icons.edit_outlined, size: 16, color: onEdit == null ? AppColors.textDisabled : AppColors.textLink),
              label: Text(tr(context, 'Edit'),
                  style: AppText.label.copyWith(color: onEdit == null ? AppColors.textDisabled : AppColors.textLink)),
            ),
          ]),
          const SizedBox(height: 6),
          for (var i = 0; i < rows.length; i++)
            Container(
              padding: const EdgeInsets.fromLTRB(0, 9, 8, 9),
              decoration: BoxDecoration(border: Border(top: BorderSide(color: AppColors.borderDefault))),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                SizedBox(
                  width: 120,
                  child: Text(tr(context, rows[i].$1), style: AppText.body.copyWith(color: AppColors.textSecondary)),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: DefaultTextStyle.merge(
                    style: valueStyle,
                    textAlign: TextAlign.right,
                    child: Align(alignment: Alignment.centerRight, child: rows[i].$2),
                  ),
                ),
              ]),
            ),
        ]),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════
// RS7 · Submitted
// ══════════════════════════════════════════════════════════════════
class RegisterSubmittedScreen extends StatelessWidget {
  const RegisterSubmittedScreen({super.key, required this.applicationId, required this.storeName});

  /// "RS-4821"
  final String applicationId;
  final String storeName;

  void _toSignIn(BuildContext context) => Navigator.popUntil(context, (r) => r.isFirst);

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _toSignIn(context);
      },
      child: Scaffold(
        backgroundColor: AppColors.bgInverse,
        body: AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle.light,
          child: Stack(children: [
            Positioned(right: -110, top: -130, child: Glow(color: AppColors.actionPrimary, size: 420)),
            Positioned(left: -230, top: 360, child: Glow(color: AppColors.success, size: 400, opacity: 0.85)),
            SafeArea(
              child: AuthScroll(
                padding: const EdgeInsets.fromLTRB(24, 40, 24, 12),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Center(child: SuccessBadge(ring: AppColors.green400.withValues(alpha: 0.28))),
                  const SizedBox(height: 20),
                  Text(tr(context, 'Application submitted'),
                      textAlign: TextAlign.center, style: AppText.h1.copyWith(fontSize: 28, color: Colors.white)),
                  const SizedBox(height: 8),
                  Text(
                    storeName.isEmpty
                        ? tr(context, 'We review new stores within 1–2 business days.')
                        : trn(context, 'Thanks for registering {s}. We review new stores within 1–2 business days.', {'s': storeName}),
                    textAlign: TextAlign.center,
                    style: authBodyStyle.copyWith(color: AppColors.slate400),
                  ),
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: AppColors.bgInverseRaised,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.slate700),
                    ),
                    child: Row(children: [
                      Icon(Icons.confirmation_number_outlined, size: 18, color: AppColors.sky300),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(tr(context, 'Application no.'),
                            style: AppText.body.copyWith(color: AppColors.slate400, fontWeight: FontWeight.w500)),
                      ),
                      Text(applicationId, style: mono(15, color: Colors.white, weight: FontWeight.w700)),
                    ]),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                    decoration: BoxDecoration(
                      color: AppColors.bgInverseRaised,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppColors.slate700),
                    ),
                    child: Column(children: [
                      _TimelineRow(
                        state: _Stage.done,
                        title: 'Submitted',
                        sub: trn(context, 'Today {t}', {'t': hhmm(now)}),
                      ),
                      _TimelineRow(
                        state: _Stage.current,
                        title: 'Under review',
                        sub: tr(context, 'Usually 1–2 business days · we may call to check details'),
                      ),
                      _TimelineRow(
                        state: _Stage.next,
                        title: 'Ready to sell',
                        sub: tr(context, 'We’ll text you when your store can go live'),
                        last: true,
                      ),
                    ]),
                  ),
                  const SizedBox(height: 20),
                  const Spacer(),
                  AuthCta(label: 'Back to sign in', onPressed: () => _toSignIn(context)),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 54,
                    child: OutlinedButton.icon(
                      onPressed: () => showToast(context, 'Merchant Support is available 7:00 – 22:00 every day', icon: Icons.support_agent_rounded),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: BorderSide(color: AppColors.slate700),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      icon: const Icon(Icons.support_agent_rounded, size: 20, color: Colors.white),
                      label: Text(tr(context, 'Contact Merchant Support'), style: AppText.button.copyWith(color: Colors.white)),
                    ),
                  ),
                ]),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

enum _Stage { done, current, next }

class _TimelineRow extends StatelessWidget {
  const _TimelineRow({required this.state, required this.title, required this.sub, this.last = false});
  final _Stage state;
  final String title, sub;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final Widget dot = switch (state) {
      _Stage.done => Container(
          width: 24,
          height: 24,
          decoration: BoxDecoration(color: AppColors.green400, shape: BoxShape.circle),
          child: const Icon(Icons.check_rounded, size: 16, color: Colors.white),
        ),
      _Stage.current => Container(
          width: 24,
          height: 24,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppColors.sky300.withValues(alpha: 0.18),
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.sky300, width: 2),
          ),
          child: Container(width: 8, height: 8, decoration: BoxDecoration(color: AppColors.sky300, shape: BoxShape.circle)),
        ),
      _Stage.next => Container(
          width: 24,
          height: 24,
          decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: AppColors.slate700, width: 2)),
        ),
    };
    return IntrinsicHeight(
      child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Column(children: [
          dot,
          if (!last)
            Expanded(
              child: Container(
                width: 2,
                margin: const EdgeInsets.symmetric(vertical: 4),
                color: state == _Stage.done ? AppColors.green400 : AppColors.slate700,
              ),
            ),
        ]),
        const SizedBox(width: 12),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 2, bottom: 14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(tr(context, title),
                  style: AppText.bodyStrong.copyWith(
                      color: state == _Stage.next ? AppColors.slate400 : Colors.white, fontWeight: FontWeight.w700)),
              const SizedBox(height: 2),
              Text(sub, style: AppText.caption.copyWith(color: AppColors.slate400, fontWeight: FontWeight.w400)),
            ]),
          ),
        ),
      ]),
    );
  }
}
