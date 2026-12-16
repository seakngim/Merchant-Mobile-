import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/i18n/tr.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/common.dart';
import '../shell/merchant_shell.dart';
import 'auth_widgets.dart';
import 'forgot_password_screens.dart';
import 'otp_widgets.dart';
import '../../data/merchant_account.dart';
import '../../core/utils/responsive.dart';

// ══════════════════════════════════════════════════════════════════
// M06 · Merchant Security — Account locked
// ══════════════════════════════════════════════════════════════════
class AccountLockedScreen extends StatefulWidget {
  const AccountLockedScreen({super.key, this.maskedEmail = kMockEmailMasked});
  final String maskedEmail;

  @override
  State<AccountLockedScreen> createState() => _AccountLockedScreenState();
}

class _AccountLockedScreenState extends State<AccountLockedScreen> {
  late final DateTime _until = AuthSession.lockedUntil ?? DateTime.now().add(AuthSession.lockDuration);
  late final DateTime _lastAttempt = DateTime.now();
  late final Countdown _timer = Countdown(_tick);

  @override
  void initState() {
    super.initState();
    _timer.start(_secondsLeft());
  }

  int _secondsLeft() {
    final s = _until.difference(DateTime.now()).inSeconds;
    return s < 0 ? 0 : s;
  }

  void _tick() {
    if (!mounted) return;
    setState(() {});
    if (_timer.done) {
      AuthSession.reset();
      showToast(context, 'Your account is unlocked. You can sign in again.', icon: Icons.lock_open_rounded);
      Navigator.maybePop(context);
    }
  }

  @override
  void dispose() {
    _timer.dispose();
    super.dispose();
  }

  void _reset() => Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const ForgotMethodScreen()));

  @override
  Widget build(BuildContext context) {
    final total = AuthSession.lockDuration.inSeconds;
    final progress = (1 - _timer.left / total).clamp(0.0, 1.0).toDouble();
    return Scaffold(
      backgroundColor: AppColors.bgCanvas,
      body: SafeArea(
        child: AuthScroll(
          padding: const EdgeInsets.fromLTRB(24, 36, 24, 12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Center(
              child: Container(
                width: 104,
                height: 104,
                decoration: BoxDecoration(color: AppColors.warningBg, shape: BoxShape.circle),
                child: Icon(Icons.lock_outline_rounded, size: 36, color: AppColors.warning),
              ),
            ),
            const SizedBox(height: 20),
            const AuthHeading(
              'Account temporarily locked',
              body: 'Too many incorrect sign-in attempts. For your security, sign-in is paused on this account.',
              center: true,
              titleSize: 24,
            ),
            const SizedBox(height: 20),
            // Countdown card.
            ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Container(
                color: AppColors.bgInverse,
                child: Stack(children: [
                  Positioned(right: -90, top: -110, child: Glow(color: AppColors.actionPrimary, size: 280)),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
                    child: Column(children: [
                      Text(tr(context, 'TRY AGAIN IN'), style: AppText.overline.copyWith(color: AppColors.sky300, letterSpacing: AppText.khmer ? 0 : 1.6)),
                      const SizedBox(height: 10),
                      Text(clock(_timer.left),
                          style: AppText.display.copyWith(
                              fontSize: 44, height: 1.1, color: Colors.white, letterSpacing: -1, fontFeatures: const [FontFeature.tabularFigures()])),
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(3),
                        child: LinearProgressIndicator(
                          value: progress,
                          minHeight: 6,
                          backgroundColor: AppColors.slate700,
                          color: AppColors.actionPrimary,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(trn(context, 'Unlocks automatically at {t}', {'t': hhmm(_until)}),
                          style: AppText.caption.copyWith(color: AppColors.slate400)),
                    ]),
                  ),
                ]),
              ),
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: AppColors.bgSubtle,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.borderDefault),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _infoRow(Icons.mail_outline_rounded, trn(context, 'Security alert sent to {e}', {'e': widget.maskedEmail})),
                const SizedBox(height: 12),
                _infoRow(Icons.place_outlined,
                    trn(context, 'Last attempt: {c} · {t}', {'c': tr(context, kMockCity), 't': hhmm(_lastAttempt)})),
                const SizedBox(height: 12),
                InkWell(onTap: _reset, child: _infoRow(Icons.key_outlined, tr(context, 'Not you? Reset your password now'))),
              ]),
            ),
            const SizedBox(height: 20),
            const Spacer(),
            AuthCta(label: 'Reset password', icon: Icons.key_outlined, arrow: false, onPressed: _reset),
            const SizedBox(height: 12),
            SizedBox(
              height: 54,
              child: AppButton(
                label: 'Contact Merchant Support',
                type: ButtonType.ghost,
                icon: Icons.headset_mic_outlined,
                onPressed: () => showToast(context, 'Merchant Support will call you shortly', icon: Icons.headset_mic_outlined),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _infoRow(IconData icon, String text) => Row(children: [
        Icon(icon, size: 16, color: AppColors.textBody),
        const SizedBox(width: 10),
        Expanded(child: Text(text, style: AppText.label.copyWith(color: AppColors.textBody, fontWeight: FontWeight.w500))),
      ]);
}

// ══════════════════════════════════════════════════════════════════
// M07 · Merchant — Signed in
// ══════════════════════════════════════════════════════════════════
class SignedInScreen extends StatelessWidget {
  const SignedInScreen({super.key, this.remember = false});
  final bool remember;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgInverse,
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Stack(children: [
          Positioned(right: -110, top: -130, child: Glow(color: AppColors.actionPrimary, size: 420)),
          Positioned(left: -230, top: 360, child: Glow(color: AppColors.success, size: 400, opacity: 0.85)),
          SafeArea(
            child: AuthScroll(
              padding: const EdgeInsets.fromLTRB(24, 44, 24, 12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Center(child: SuccessBadge(ring: AppColors.green400.withValues(alpha: 0.28))),
                const SizedBox(height: 20),
                Text(trn(context, 'Welcome back, {name}!', {'name': Accounts.current.storeShort}),
                    textAlign: TextAlign.center, style: AppText.h1.copyWith(fontSize: 28, color: Colors.white)),
                const SizedBox(height: 8),
                Text(tr(context, 'Signed in securely. New orders will appear on your dashboard as soon as your store is open.'),
                    textAlign: TextAlign.center, style: authBodyStyle.copyWith(color: AppColors.slate400)),
                const SizedBox(height: 20),
                _summary(context),
                const SizedBox(height: 20),
                Wrap(alignment: WrapAlignment.center, spacing: 6, runSpacing: 6, children: [
                  for (final s in const ['Verified', 'Device trusted', 'Payouts on'])
                    DarkPill(
                      padding: const EdgeInsets.fromLTRB(8, 6, 9, 6),
                      children: [
                        Icon(Icons.check_rounded, size: 13, color: AppColors.green400),
                        const SizedBox(width: 5),
                        Text(tr(context, s), style: AppText.caption.copyWith(color: const Color(0xFFE2E8F0), fontWeight: FontWeight.w600)),
                      ],
                    ),
                ]),
                const SizedBox(height: 20),
                const Spacer(),
                AuthCta(
                  label: 'Go to Dashboard',
                  onPressed: () => Navigator.pushAndRemoveUntil(
                    context,
                    fullWidthRoute<void>('shell', (_) => const MerchantShell()),
                    (_) => false,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  tr(context,
                      remember
                          ? 'Remember me is on · you’ll stay signed in on this device for 30 days'
                          : 'Remember me is off · you’ll be asked to sign in again next time'),
                  textAlign: TextAlign.center,
                  style: AppText.caption,
                ),
              ]),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _summary(BuildContext context) {
    Widget row(IconData icon, String label, Widget value, {bool last = false}) => Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(border: last ? null : Border(bottom: BorderSide(color: AppColors.slate700))),
          child: Row(children: [
            Icon(icon, size: 18, color: AppColors.sky300),
            const SizedBox(width: 12),
            Text(tr(context, label), style: AppText.body.copyWith(color: AppColors.slate400, fontWeight: FontWeight.w500)),
            const SizedBox(width: 12),
            Expanded(child: Align(alignment: Alignment.centerRight, child: value)),
          ]),
        );
    TextStyle v() => AppText.bodyStrong.copyWith(color: Colors.white, fontWeight: FontWeight.w700);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.bgInverseRaised,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.slate700),
      ),
      child: Column(children: [
        row(Icons.storefront_outlined, 'Store', Text('${Accounts.current.storeName} · ${Accounts.current.area}', style: v(), textAlign: TextAlign.right)),
        row(Icons.schedule_rounded, 'Hours', Text(trn(context, 'Today {t}', {'t': '08:00 – 21:00'}), style: v(), textAlign: TextAlign.right)),
        row(Icons.person_outline_rounded, 'Account', Text('${tr(context, 'Owner')} · ${Accounts.current.ownerName}', style: v(), textAlign: TextAlign.right)),
        row(
          Icons.check_circle_outline_rounded,
          'Status',
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(color: const Color(0x2650CD89), borderRadius: BorderRadius.circular(999)),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Container(width: 8, height: 8, decoration: BoxDecoration(color: AppColors.green400, shape: BoxShape.circle)),
              const SizedBox(width: 6),
              Text(tr(context, 'OPEN'),
                  style: AppText.overline.copyWith(color: AppColors.green400, fontWeight: FontWeight.w800, letterSpacing: AppText.khmer ? 0 : 0.8)),
            ]),
          ),
          last: true,
        ),
      ]),
    );
  }
}
