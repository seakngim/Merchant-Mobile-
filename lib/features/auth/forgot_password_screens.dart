import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/i18n/tr.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/common.dart';
import 'auth_widgets.dart';
import 'otp_widgets.dart';
import 'otp_screen.dart';

/// Forgot password flow — Figma MF1 → MF2 → MF3 (MF3b) → MF4 → MF5.

void _support(BuildContext context) =>
    showToast(context, 'Merchant Support will call you shortly', icon: Icons.headset_mic_outlined);

// ══════════════════════════════════════════════════════════════════
// MF1 · Choose method
// ══════════════════════════════════════════════════════════════════
class ForgotMethodScreen extends StatefulWidget {
  const ForgotMethodScreen({super.key});

  @override
  State<ForgotMethodScreen> createState() => _ForgotMethodScreenState();
}

class _ForgotMethodScreenState extends State<ForgotMethodScreen> {
  bool _sms = true;

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.bgCanvas,
        body: SafeArea(
          child: Column(children: [
            const AuthNavBar(step: 'Reset password'),
            Expanded(
              child: AuthScroll(
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  const Align(alignment: Alignment.centerLeft, child: AuthIconBadge(Icons.key_outlined)),
                  const SizedBox(height: 18),
                  const AuthHeading('Forgot your password?',
                      body: 'No problem — it happens. Choose where we should send a 6-digit reset code.'),
                  const SizedBox(height: 18),
                  _MethodCard(
                    icon: Icons.phone_outlined,
                    title: 'Text message (SMS)',
                    sub: 'Get a code on your registered phone',
                    selected: _sms,
                    onTap: () => setState(() => _sms = true),
                  ),
                  const SizedBox(height: 12),
                  _MethodCard(
                    icon: Icons.mail_outline_rounded,
                    title: 'Email',
                    sub: 'Get a code at your registered email',
                    selected: !_sms,
                    onTap: () => setState(() => _sms = false),
                  ),
                  const SizedBox(height: 18),
                  const AuthAlert('The code expires in 5 minutes. Red Ant will never ask you for it by phone or chat.',
                      icon: Icons.verified_user_outlined),
                  const SizedBox(height: 18),
                  const Spacer(),
                  AuthCta(
                    label: 'Continue',
                    onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ForgotContactScreen(usePhone: _sms))),
                  ),
                  const SizedBox(height: 14),
                  AuthLinkRow(
                    icon: Icons.headset_mic_outlined,
                    text: 'No access to either?',
                    link: 'Contact Merchant Support',
                    size: 13,
                    onTap: () => _support(context),
                  ),
                ]),
              ),
            ),
          ]),
        ),
      );
}

class _MethodCard extends StatelessWidget {
  const _MethodCard({required this.icon, required this.title, required this.sub, required this.selected, required this.onTap});
  final IconData icon;
  final String title, sub;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: selected ? AppColors.actionPrimarySubtle : AppColors.bgCanvas,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: selected ? AppColors.textLink : AppColors.borderDefault, width: selected ? 1.5 : 1),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(color: selected ? AppColors.bgCanvas : AppColors.bgMuted, borderRadius: BorderRadius.circular(12)),
                child: Icon(icon, size: 22, color: selected ? AppColors.textLink : AppColors.textSecondary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(tr(context, title), style: AppText.bodyLarge.copyWith(color: AppColors.textPrimary, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 3),
                  Text(tr(context, sub), style: AppText.label.copyWith(color: AppColors.textSecondary, fontWeight: FontWeight.w500)),
                ]),
              ),
              const SizedBox(width: 12),
              Container(
                width: 22,
                height: 22,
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

// ══════════════════════════════════════════════════════════════════
// MF2 · Enter phone number (or email) — Step 1 of 3
// ══════════════════════════════════════════════════════════════════
class ForgotContactScreen extends StatefulWidget {
  const ForgotContactScreen({super.key, this.usePhone = true});
  final bool usePhone;

  @override
  State<ForgotContactScreen> createState() => _ForgotContactScreenState();
}

class _ForgotContactScreenState extends State<ForgotContactScreen> {
  final _phone = TextEditingController();
  final _email = TextEditingController();
  late bool _usePhone = widget.usePhone;
  String _code = '+855';
  String? _error;
  bool _sending = false;

  @override
  void dispose() {
    _phone.dispose();
    _email.dispose();
    super.dispose();
  }

  String get _digits => _phone.text.replaceAll(RegExp(r'\D'), '');

  Future<void> _send() async {
    String? err;
    if (_usePhone) {
      if (_digits.isEmpty) {
        err = 'Enter your phone number';
      } else if (_digits.length < 8 || _digits.length > 10) {
        err = 'Enter a valid phone number';
      }
    } else {
      final e = _email.text.trim();
      if (e.isEmpty) {
        err = 'Enter your email address';
      } else if (!emailPattern.hasMatch(e)) {
        err = 'Enter a valid email address';
      }
    }
    setState(() => _error = err);
    if (err != null) return;

    FocusScope.of(context).unfocus();
    setState(() => _sending = true);
    await Future.delayed(const Duration(milliseconds: 900));
    if (!mounted) return;
    setState(() => _sending = false);
    final dest = _usePhone ? maskPhone(_code, _digits) : maskEmail(_email.text.trim());
    Navigator.push(context, MaterialPageRoute(builder: (_) => ForgotOtpScreen(destination: dest, viaSms: _usePhone)));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.bgCanvas,
        body: SafeArea(
          child: Column(children: [
            const AuthNavBar(step: 'Step 1 of 3'),
            Expanded(
              child: AuthScroll(
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  AuthHeading(
                    _usePhone ? 'Enter your phone number' : 'Enter your email address',
                    body: _usePhone
                        ? 'We’ll text a code to the number registered to your store account.'
                        : 'We’ll email a code to the address registered to your store account.',
                  ),
                  const SizedBox(height: 18),
                  AuthSegmented(
                    phone: _usePhone,
                    enabled: !_sending,
                    onChanged: (p) => setState(() {
                      _usePhone = p;
                      _error = null;
                    }),
                  ),
                  const SizedBox(height: 18),
                  if (_usePhone)
                    AuthField(
                      key: const ValueKey('fp-phone'),
                      label: 'Phone number',
                      controller: _phone,
                      hint: '12 345 678',
                      icon: Icons.phone_outlined,
                      keyboard: TextInputType.phone,
                      autofocus: true,
                      enabled: !_sending,
                      action: TextInputAction.send,
                      autofill: const [AutofillHints.telephoneNumberNational],
                      formatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(10), PhoneGroupFormatter()],
                      prefix: CountryCodePrefix(code: _code, enabled: !_sending, onChanged: (c) => setState(() => _code = c)),
                      tone: _error != null ? FieldTone.error : FieldTone.normal,
                      message: _error,
                      helper: 'Standard SMS rates may apply. Didn’t register with this number? Use Email instead.',
                      onChanged: (_) {
                        if (_error != null) setState(() => _error = null);
                      },
                      onSubmitted: (_) => _send(),
                    )
                  else
                    AuthField(
                      key: const ValueKey('fp-email'),
                      label: 'Email address',
                      controller: _email,
                      hint: 'store@redant.app',
                      icon: Icons.mail_outline_rounded,
                      keyboard: TextInputType.emailAddress,
                      autofocus: true,
                      enabled: !_sending,
                      action: TextInputAction.send,
                      autofill: const [AutofillHints.email],
                      tone: _error != null ? FieldTone.error : FieldTone.normal,
                      message: _error,
                      helper: 'Check your spam folder if the email doesn’t arrive in a minute.',
                      onChanged: (_) {
                        if (_error != null) setState(() => _error = null);
                      },
                      onSubmitted: (_) => _send(),
                    ),
                  const SizedBox(height: 18),
                  const Spacer(),
                  AuthCta(label: 'Send code', loading: _sending, loadingLabel: 'Sending code…', onPressed: _send),
                ]),
              ),
            ),
          ]),
        ),
      );
}

// ══════════════════════════════════════════════════════════════════
// MF3 / MF3b · Enter verification code — Step 2 of 3
// ══════════════════════════════════════════════════════════════════
class ForgotOtpScreen extends StatefulWidget {
  const ForgotOtpScreen({super.key, required this.destination, this.viaSms = true});

  /// Masked phone or email the code went to.
  final String destination;
  final bool viaSms;

  @override
  State<ForgotOtpScreen> createState() => _ForgotOtpScreenState();
}

class _ForgotOtpScreenState extends State<ForgotOtpScreen> {
  static const _resendSeconds = 45;
  static const _maxTries = 3;

  final _code = TextEditingController();
  final _otpKey = GlobalKey<OtpInputState>();
  late final Countdown _timer = Countdown(() {
    if (mounted) setState(() {});
  });
  late bool _viaSms = widget.viaSms;
  late String _destination = widget.destination;

  bool _verified = false;
  bool _wrong = false;
  bool _checking = false;
  int _triesLeft = _maxTries;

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

  bool get _blocked => _triesLeft <= 0;

  Future<void> _check(String code) async {
    if (_blocked) return;
    setState(() => _checking = true);
    await Future.delayed(const Duration(milliseconds: 400));
    if (!mounted) return;
    setState(() {
      _checking = false;
      if (code == '000000') {
        _wrong = true;
        _triesLeft--;
      } else {
        _verified = true;
      }
    });
    if (_verified) FocusScope.of(context).unfocus();
  }

  void _resend({String toast = 'A new code has been sent'}) {
    _timer.start(_resendSeconds);
    setState(() {
      _code.clear();
      _wrong = false;
      _verified = false;
      _triesLeft = _maxTries;
    });
    _otpKey.currentState?.requestFocus();
    showToast(context, toast, icon: _viaSms ? Icons.sms_outlined : Icons.mail_outline_rounded);
  }

  void _switchChannel() {
    setState(() {
      _viaSms = !_viaSms;
      _destination = _viaSms ? kMockPhoneMasked : kMockEmailMasked;
    });
    _resend(toast: _viaSms ? 'Code sent by SMS' : 'Code sent to your email');
  }

  @override
  Widget build(BuildContext context) {
    final showError = _wrong || _blocked;
    final String cta;
    final VoidCallback? onCta;
    if (_verified) {
      cta = 'Continue';
      onCta = () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NewPasswordScreen()));
    } else if (showError) {
      cta = 'Send a new code';
      onCta = _resend;
    } else {
      cta = 'Continue';
      onCta = null;
    }

    return Scaffold(
      backgroundColor: AppColors.bgCanvas,
      body: SafeArea(
        child: Column(children: [
          const AuthNavBar(step: 'Step 2 of 3'),
          Expanded(
            child: AuthScroll(
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: AuthIconBadge(_viaSms ? Icons.chat_bubble_outline_rounded : Icons.mark_email_unread_outlined),
                ),
                const SizedBox(height: 18),
                AuthHeading(
                  'Enter verification code',
                  bodyWidget: richTemplate(
                    context,
                    'We sent a 6-digit code to {p}.',
                    {'p': _destination},
                    trailing: [
                      const TextSpan(text: ' '),
                      WidgetSpan(
                        // middle (not baseline): keeps intrinsic sizing working in AuthScroll.
                        alignment: PlaceholderAlignment.middle,
                        child: GestureDetector(
                          onTap: () => Navigator.maybePop(context),
                          child: Text(tr(context, 'Change'), style: authBodyStyle.copyWith(color: AppColors.textLink, fontWeight: FontWeight.w700)),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                OtpInput(
                  key: _otpKey,
                  controller: _code,
                  enabled: !_verified && !_checking && !_blocked,
                  tone: _verified ? OtpTone.success : (showError ? OtpTone.error : OtpTone.normal),
                  onChanged: (_) {
                    if (_wrong) setState(() => _wrong = false);
                  },
                  onCompleted: _check,
                ),
                const SizedBox(height: 14),
                if (_verified)
                  const OtpSuccessLine()
                else if (showError)
                  OtpErrorLine(
                    _blocked
                        ? tr(context, 'Too many wrong tries. Send a new code.')
                        : (_triesLeft == 1
                            ? tr(context, 'That code is incorrect · 1 try left')
                            : trn(context, 'That code is incorrect · {n} tries left', {'n': _triesLeft})),
                  )
                else if (_checking)
                  Row(children: [
                    SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.actionPrimary)),
                    const SizedBox(width: 8),
                    Text(tr(context, 'Checking code…'), style: AppText.body.copyWith(color: AppColors.textSecondary)),
                  ]),
                if (_verified || showError || _checking) const SizedBox(height: 14),
                ResendRow(secondsLeft: _timer.left, urgent: showError, onResend: _resend),
                const SizedBox(height: 18),
                AuthAlert(
                  _viaSms
                      ? 'Codes autofill from SMS on most phones. 3 wrong tries will cancel this code.'
                      : 'Check your inbox and spam folder. 3 wrong tries will cancel this code.',
                  icon: Icons.verified_user_outlined,
                ),
                const SizedBox(height: 18),
                const Spacer(),
                AuthCta(label: cta, onPressed: onCta),
                const SizedBox(height: 14),
                AuthLinkRow(
                  text: 'Didn’t get it?',
                  link: _viaSms ? 'Send by email instead' : 'Send by SMS instead',
                  size: 13,
                  onTap: _switchChannel,
                ),
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════
// MF4 · Create new password — Step 3 of 3
// ══════════════════════════════════════════════════════════════════
class NewPasswordScreen extends StatefulWidget {
  const NewPasswordScreen({super.key});

  @override
  State<NewPasswordScreen> createState() => _NewPasswordScreenState();
}

class _NewPasswordScreenState extends State<NewPasswordScreen> {
  final _pw = TextEditingController();
  final _confirm = TextEditingController();
  bool _signOutOthers = true;
  bool _saving = false;

  @override
  void dispose() {
    _pw.dispose();
    _confirm.dispose();
    super.dispose();
  }

  String get _p => _pw.text;
  bool get _len => _p.length >= 8;
  bool get _mixed => RegExp(r'[a-z]').hasMatch(_p) && RegExp(r'[A-Z]').hasMatch(_p);
  bool get _number => RegExp(r'\d').hasMatch(_p);
  bool get _symbol => RegExp(r'[^A-Za-z0-9\s]').hasMatch(_p);

  /// Mock: any non-empty password counts as "not one of your last 3".
  bool get _fresh => _p.isNotEmpty;
  bool get _match => _confirm.text.isNotEmpty && _confirm.text == _p;
  bool get _canSave => _len && _mixed && _number && _match;

  int get _score => _p.isEmpty ? 0 : _metCount();

  int _metCount() {
    final n = [_len, _mixed, _number, _symbol].where((b) => b).length;
    return n < 1 ? 1 : n;
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    await Future.delayed(const Duration(milliseconds: 1000));
    if (!mounted) return;
    AuthSession.reset();
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => PasswordUpdatedScreen(signedOutOthers: _signOutOthers)),
      (r) => r.isFirst,
    );
  }

  @override
  Widget build(BuildContext context) {
    final confirmTone = _confirm.text.isEmpty ? FieldTone.normal : (_match ? FieldTone.success : FieldTone.error);
    return Scaffold(
      backgroundColor: AppColors.bgCanvas,
      body: SafeArea(
        child: Column(children: [
          const AuthNavBar(step: 'Step 3 of 3'),
          Expanded(
            child: AuthScroll(
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                const AuthHeading('Create a new password',
                    body: 'Use at least 8 characters. Don’t reuse a password from another app.'),
                const SizedBox(height: 16),
                AuthField(
                  label: 'New password',
                  controller: _pw,
                  hint: 'Enter a new password',
                  icon: Icons.lock_outline_rounded,
                  password: true,
                  autofocus: true,
                  enabled: !_saving,
                  action: TextInputAction.next,
                  autofill: const [AutofillHints.newPassword],
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 8),
                _strength(context),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(color: AppColors.bgSubtle, borderRadius: BorderRadius.circular(12)),
                  child: Column(children: [
                    PasswordRule('At least 8 characters', _len),
                    PasswordRule('Upper- and lower-case letters', _mixed),
                    PasswordRule('At least one number', _number),
                    PasswordRule('A symbol (optional, recommended)', _symbol),
                    PasswordRule('Different from your last 3 passwords', _fresh, last: true),
                  ]),
                ),
                const SizedBox(height: 16),
                AuthField(
                  label: 'Confirm new password',
                  controller: _confirm,
                  hint: 'Re-enter the new password',
                  icon: Icons.lock_outline_rounded,
                  password: true,
                  enabled: !_saving,
                  action: TextInputAction.done,
                  autofill: const [AutofillHints.newPassword],
                  tone: confirmTone,
                  message: _confirm.text.isEmpty ? null : (_match ? 'Passwords match' : 'Passwords don’t match'),
                  onChanged: (_) => setState(() {}),
                  onSubmitted: (_) {
                    if (_canSave) _save();
                  },
                ),
                const SizedBox(height: 16),
                AuthCheckbox(
                  value: _signOutOthers,
                  enabled: !_saving,
                  label: 'Sign out of all other devices',
                  sub: 'Recommended if you think someone else knows your password.',
                  onChanged: (v) => setState(() => _signOutOthers = v),
                ),
                const SizedBox(height: 16),
                const Spacer(),
                AuthCta(label: 'Reset password', arrow: false, loading: _saving, loadingLabel: 'Saving…', onPressed: _canSave ? _save : null),
              ]),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _strength(BuildContext context) {
    final s = _score;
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
        Row(children: [
          richTemplate(context, 'Strength: {s}', {'s': tr(context, label)},
              style: AppText.caption, boldStyle: AppText.caption.copyWith(color: color, fontWeight: FontWeight.w600)),
          const Spacer(),
          if (!_symbol && s >= 3)
            Flexible(
              child: Text(tr(context, 'Add a symbol for “Very strong”'),
                  textAlign: TextAlign.right, overflow: TextOverflow.ellipsis, style: AppText.caption.copyWith(color: AppColors.textDisabled)),
            ),
        ]),
      ],
    ]);
  }
}

/// One line of the live password checklist (✓ green when met).
class PasswordRule extends StatelessWidget {
  const PasswordRule(this.text, this.ok, {super.key, this.last = false});
  final String text;
  final bool ok, last;

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.only(bottom: last ? 0 : 8),
        child: Row(children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            width: 16,
            height: 16,
            decoration: BoxDecoration(
              color: ok ? AppColors.success : AppColors.bgCanvas,
              shape: BoxShape.circle,
              border: ok ? null : Border.all(color: AppColors.borderStrong, width: 1.5),
            ),
            child: ok ? const Icon(Icons.check_rounded, size: 11, color: Colors.white) : null,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(tr(context, text),
                style: AppText.label.copyWith(fontWeight: FontWeight.w500, color: ok ? AppColors.textBody : AppColors.textDisabled)),
          ),
        ]),
      );
}

// ══════════════════════════════════════════════════════════════════
// MF5 · Password updated
// ══════════════════════════════════════════════════════════════════
class PasswordUpdatedScreen extends StatelessWidget {
  const PasswordUpdatedScreen({super.key, this.signedOutOthers = true});
  final bool signedOutOthers;

  void _toSignIn(BuildContext context) => Navigator.popUntil(context, (r) => r.isFirst);

  @override
  Widget build(BuildContext context) {
    final rows = <(IconData, String, String, VoidCallback?)>[
      if (signedOutOthers) (Icons.logout_rounded, 'Signed out of 2 other devices', 'iPhone 12 · Samsung Galaxy A54', null),
      (Icons.mail_outline_rounded, 'Confirmation sent', trn(context, 'A security notice was emailed to {e}', {'e': kMockEmailMasked}), null),
      (Icons.shield_outlined, 'Not you?', tr(context, 'Contact Merchant Support right away'), () => _support(context)),
    ];
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _toSignIn(context);
      },
      child: Scaffold(
        backgroundColor: AppColors.bgCanvas,
        body: SafeArea(
          child: AuthScroll(
            padding: const EdgeInsets.fromLTRB(24, 56, 24, 12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const Center(child: SuccessBadge()),
              const SizedBox(height: 20),
              const AuthHeading('Password updated',
                  body: 'Your new password is active. Use it the next time you sign in to your store.', center: true),
              const SizedBox(height: 20),
              Container(
                decoration: BoxDecoration(
                  color: AppColors.bgSubtle,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.borderDefault),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(children: [
                  for (var i = 0; i < rows.length; i++)
                    InkWell(
                      onTap: rows[i].$4,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        decoration: BoxDecoration(
                          border: i == rows.length - 1 ? null : Border(bottom: BorderSide(color: AppColors.borderDefault)),
                        ),
                        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: AppColors.bgCanvas,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: AppColors.borderDefault),
                            ),
                            child: Icon(rows[i].$1, size: 18, color: AppColors.textPrimary),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(tr(context, rows[i].$2), style: AppText.bodyStrong.copyWith(fontWeight: FontWeight.w700)),
                              const SizedBox(height: 2),
                              Text(rows[i].$3, style: AppText.caption.copyWith(fontWeight: FontWeight.w400)),
                            ]),
                          ),
                        ]),
                      ),
                    ),
                ]),
              ),
              const SizedBox(height: 20),
              const Spacer(),
              AuthCta(label: 'Sign In', onPressed: () => _toSignIn(context)),
              const SizedBox(height: 12),
              SizedBox(
                height: 54,
                child: AppButton(label: 'Back to sign in', type: ButtonType.ghost, onPressed: () => _toSignIn(context)),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
