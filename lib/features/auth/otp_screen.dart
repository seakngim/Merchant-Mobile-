import 'package:flutter/material.dart';

import '../../core/i18n/tr.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/common.dart';
import 'auth_widgets.dart';
import 'otp_widgets.dart';
import 'security_screens.dart';
import '../../data/merchant_account.dart';
import '../../data/app_settings.dart';

/// Figma M05 · Merchant Security — OTP verification (new device).
/// Mock: any 6-digit code except 000000 signs in; 000000 = wrong code.
class NewDeviceOtpScreen extends StatefulWidget {
  const NewDeviceOtpScreen({
    super.key,
    required this.maskedPhone,
    this.maskedEmail = kMockEmailMasked,
    this.viaEmail = false,
    this.remember = false,
  });

  /// "+855 12 ••• 678"
  final String maskedPhone;

  /// "d•••••@redant.app"
  final String maskedEmail;

  /// Signed in with email → the code is emailed first (SMS is the fallback).
  final bool viaEmail;
  final bool remember;

  @override
  State<NewDeviceOtpScreen> createState() => _NewDeviceOtpScreenState();
}

class _NewDeviceOtpScreenState extends State<NewDeviceOtpScreen> {
  static const _resendSeconds = 60;
  static const _maxTries = 3;

  final _code = TextEditingController();
  final _otpKey = GlobalKey<OtpInputState>();
  late final Countdown _timer = Countdown(() {
    if (mounted) setState(() {});
  });
  final _seenAt = DateTime.now();

  late bool _viaEmail = widget.viaEmail;
  String get _destination => _viaEmail ? widget.maskedEmail : widget.maskedPhone;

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
    showToast(context, 'A new code has been sent', icon: _viaEmail ? Icons.mail_outline_rounded : Icons.sms_outlined);
  }

  /// "Try another way" — switch between email and SMS, sends a fresh code.
  void _switchChannel() {
    setState(() {
      _viaEmail = !_viaEmail;
      _code.clear();
      _wrong = false;
      _triesLeft = _maxTries;
    });
    _timer.start(_resendSeconds);
    _otpKey.currentState?.requestFocus();
    showToast(
      context,
      trn(context, _viaEmail ? 'We emailed a code to {p}' : 'We texted a code to {p}', {'p': _destination}),
      icon: _viaEmail ? Icons.mail_outline_rounded : Icons.sms_outlined,
    );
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
    setState(() => _verifying = false);
    AuthSession.reset();
    AuthSession.deviceTrusted = true;
    AppSettings.instance
      ..saveDeviceTrusted()
      ..startSession(accountId: Accounts.current.id, remember: widget.remember);
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => SignedInScreen(remember: widget.remember)),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final body = AppText.body.copyWith(color: AppColors.textSecondary, fontSize: 13);
    final link = AppText.label.copyWith(color: AppColors.textLink);
    return Scaffold(
      backgroundColor: AppColors.bgCanvas,
      body: SafeArea(
        child: Column(children: [
          const AuthNavBar(step: 'Security check · 2 of 2'),
          Expanded(
            child: AuthScroll(
              padding: const EdgeInsets.fromLTRB(24, 18, 24, 12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                const Align(alignment: Alignment.centerLeft, child: AuthIconBadge(Icons.gpp_good_outlined)),
                const SizedBox(height: 18),
                AuthHeading(
                  'Verify it’s you',
                  bodyWidget: richTemplate(
                      context,
                      _viaEmail
                          ? 'New device detected. Enter the 6-digit code we emailed to {p} to confirm it’s you.'
                          : 'New device detected. Enter the 6-digit code we sent to {p} to confirm it’s you.',
                      {'p': _destination}),
                ),
                const SizedBox(height: 18),
                _deviceCard(context),
                const SizedBox(height: 18),
                OtpInput(
                  key: _otpKey,
                  controller: _code,
                  enabled: !_verifying,
                  tone: _wrong ? OtpTone.error : OtpTone.normal,
                  onChanged: (_) {
                    if (_wrong) setState(() => _wrong = false);
                  },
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
                const SizedBox(height: 18),
                const Spacer(),
                AuthCta(
                  label: 'Verify & Sign In',
                  loading: _verifying,
                  loadingLabel: 'Verifying…',
                  onPressed: _complete && !_blocked ? _verify : null,
                ),
                const SizedBox(height: 14),
                Wrap(alignment: WrapAlignment.center, crossAxisAlignment: WrapCrossAlignment.center, spacing: 6, children: [
                  Text(tr(context, 'Try another way:'), style: body),
                  InkWell(
                    onTap: _verifying ? null : _switchChannel,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Text(tr(context, _viaEmail ? 'SMS code' : 'Email code'), style: link),
                    ),
                  ),
                  Text('·', style: body.copyWith(color: AppColors.textDisabled)),
                  InkWell(
                    onTap: () => showToast(context, 'We’ll call you with the code shortly', icon: Icons.call_outlined),
                    child: Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: Text(tr(context, 'Call me'), style: link)),
                  ),
                ]),
              ]),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _deviceCard(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.bgSubtle,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.borderDefault),
        ),
        child: Row(children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.bgCanvas,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.borderDefault),
            ),
            child: Icon(Icons.smartphone_rounded, size: 20, color: AppColors.textPrimary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(kMockDevice, style: AppText.bodyStrong.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 2),
              Text('${tr(context, kMockCity)} · ${trn(context, 'Today {t}', {'t': hhmm(_seenAt)})}',
                  style: AppText.caption.copyWith(fontWeight: FontWeight.w400)),
            ]),
          ),
          const SizedBox(width: 8),
          Pill('NEW', fg: AppColors.warning, bg: AppColors.warningBg),
        ]),
      );
}

/// "(!) That code is incorrect · 2 tries left" (Figma MF3b). [text] is already translated.
class OtpErrorLine extends StatelessWidget {
  const OtpErrorLine(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Row(children: [
        Container(
          width: 20,
          height: 20,
          decoration: BoxDecoration(color: AppColors.danger, shape: BoxShape.circle),
          child: const Icon(Icons.priority_high_rounded, size: 14, color: Colors.white),
        ),
        const SizedBox(width: 8),
        Expanded(child: Text(text, style: AppText.bodyStrong.copyWith(color: AppColors.danger))),
      ]);
}

/// "✓ Code verified" (Figma MF3 success).
class OtpSuccessLine extends StatelessWidget {
  const OtpSuccessLine({super.key});

  @override
  Widget build(BuildContext context) => Row(children: [
        Container(
          width: 20,
          height: 20,
          decoration: BoxDecoration(color: AppColors.success, shape: BoxShape.circle),
          child: const Icon(Icons.check_rounded, size: 14, color: Colors.white),
        ),
        const SizedBox(width: 8),
        Expanded(child: Text(tr(context, 'Code verified'), style: AppText.bodyStrong.copyWith(color: AppColors.success))),
      ]);
}
