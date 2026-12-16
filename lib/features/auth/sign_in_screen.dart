import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/i18n/tr.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/red_ant_logo.dart';
import 'auth_widgets.dart';
import 'forgot_password_screens.dart';
import 'otp_screen.dart';
import 'register_store_screens.dart';
import 'security_screens.dart';
import '../../data/merchant_account.dart';
import '../profile/profile_state.dart';
import '../../data/app_settings.dart';
import '../profile/staff_invite.dart' show InviteCodeScreen;
import '../../core/utils/responsive.dart';

/// Merchant sign in — Figma M01 (default · email), M02 (filled · phone),
/// M03 (wrong password), M04 (verifying). Fields always open empty.
///
/// Mock rules: password `wrong` or shorter than 6 → M03; 5 wrong tries →
/// M06 locked; anything else → M04 (1.2 s) → M05 OTP.
class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();

  bool _usePhone = false;
  bool _remember = false;
  bool _loading = false;
  String _countryCode = '+855';

  String? _idError;
  String? _passwordError;

  /// Set after a wrong password (M03 banner).
  bool _wrong = false;

  @override
  void dispose() {
    _email.dispose();
    _phone.dispose();
    _password.dispose();
    super.dispose();
  }

  String get _phoneDigits => _phone.text.replaceAll(RegExp(r'\D'), '');
  bool get _phoneValid => _phoneDigits.length >= 8 && _phoneDigits.length <= 10;

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning, partner';
    if (h < 18) return 'Good afternoon, partner';
    return 'Good evening, partner';
  }

  bool _validate() {
    String? id;
    if (_usePhone) {
      if (_phoneDigits.isEmpty) {
        id = 'Enter your phone number';
      } else if (!_phoneValid) {
        id = 'Enter a valid phone number';
      }
    } else {
      final e = _email.text.trim();
      if (e.isEmpty) {
        id = 'Enter your email address';
      } else if (!emailPattern.hasMatch(e)) {
        id = 'Enter a valid email address';
      }
    }
    final pw = _password.text.isEmpty ? 'Enter your password' : null;
    setState(() {
      _idError = id;
      _passwordError = pw;
      if (id != null || pw != null) _wrong = false;
    });
    return id == null && pw == null;
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (AuthSession.isLocked) {
      _openLocked();
      return;
    }
    // Lock-out expired → fresh set of attempts.
    if (AuthSession.lockedUntil != null) AuthSession.reset();
    if (!_validate()) return;

    setState(() {
      _loading = true;
      _wrong = false;
    });
    await Future.delayed(const Duration(milliseconds: 1200));
    if (!mounted) return;

    final pw = _password.text;
    final id = _usePhone ? _phoneDigits : _email.text.trim();
    final testId = (!_usePhone || _countryCode == '+855') && TestAccounts.isTestId(phone: _usePhone, id: id);
    final testOk = testId && pw == TestAccounts.password;
    // A test account only accepts its own password.
    if (pw == 'wrong' || pw.length < 6 || (testId && !testOk)) {
      AuthSession.failedAttempts++;
      if (AuthSession.failedAttempts >= AuthSession.maxAttempts) {
        AuthSession.lockedUntil = DateTime.now().add(AuthSession.lockDuration);
        setState(() {
          _loading = false;
          _wrong = false;
          _password.clear();
        });
        _openLocked();
        return;
      }
      setState(() {
        _loading = false;
        _wrong = true;
        _passwordError = 'Password doesn’t match this account';
      });
      return;
    }

    AuthSession.failedAttempts = 0;
    // Open this login's store (a test account's own store, else the demo store).
    Accounts.current = Accounts.forLogin(phone: _usePhone, id: id);
    ProfileState.instance.applyAccount(Accounts.current);
    setState(() => _loading = false);

    // Device already verified, or a test account → straight in, no code (M06 welcome).
    if (AuthSession.deviceTrusted || testOk) {
      AppSettings.instance.startSession(accountId: Accounts.current.id, remember: _remember);
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => SignedInScreen(remember: _remember)),
        (_) => false,
      );
      return;
    }

    // First sign-in on this phone → new device check (M05). The code goes to
    // the same channel the merchant signed in with: email → email, phone → SMS.
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => NewDeviceOtpScreen(
          maskedPhone: _usePhone ? maskPhone(_countryCode, _phoneDigits) : kMockPhoneMasked,
          maskedEmail: _usePhone ? kMockEmailMasked : maskEmail(_email.text.trim()),
          viaEmail: !_usePhone,
          remember: _remember,
        ),
      ),
    );
    if (mounted) setState(() => _password.clear());
  }

  void _openLocked() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AccountLockedScreen(maskedEmail: _usePhone ? kMockEmailMasked : maskEmail(_email.text.trim())),
      ),
    );
  }

  void _openForgot() => Navigator.push(context, MaterialPageRoute(builder: (_) => const ForgotMethodScreen()));

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return Scaffold(
      backgroundColor: AppColors.bgInverse,
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Stack(children: [
          // Glows behind the header (red top-right, blue left).
          Positioned(right: -110, top: -140, child: Glow(color: AppColors.actionPrimary, size: 360)),
          Positioned(left: -170, top: 70, child: Glow(color: AppColors.info, size: 330, opacity: 0.85)),
          SafeArea(
            bottom: false,
            // phone (< 600): Figma M01 stack — hero at its natural height, the
            //   white sheet fills the rest (no dead dark gap above the form).
            // tablet (600–1024): same stack in a centred 520 px column, the
            //   sheet as a floating rounded card.
            // desktop (≥ 1024): hero left, sign-in card right (max 480).
            child: LayoutBuilder(builder: (context, box) {
              final size = Responsive.ofWidth(box.maxWidth);
              if (size == WindowSize.wide) return _wide(context);
              if (size == WindowSize.medium) return _medium(context);
              return CustomScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              slivers: [
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    // Hero keeps its natural height (+ a little air on tall
                    // phones); spare height goes to the white sheet, so
                    // "Merchant Sign In" sits high and the form is above the
                    // fold. Short screens scroll the whole page.
                    _header(context),
                    SizedBox(height: box.maxHeight > 760 ? 24 : 8),
                    Expanded(child: _sheet(context, bottomInset)),
                  ]),
                ),
              ],
            );
            }),
          ),
        ]),
      ),
    );
  }

  // ── Tablet: centred 520 px stack, card with all corners rounded ──
  Widget _medium(BuildContext context) => Center(
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: Responsive.formMaxWidth),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              _header(context),
              const SizedBox(height: 8),
              _card(context),
            ]),
          ),
        ),
      );

  /// Sign-in sheet as a floating card (tablet + desktop): radius 28,
  /// hairline border + soft shadow so it reads on the dark backdrop in
  /// Light and Dark.
  Widget _card(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: AppColors.borderDefault),
          boxShadow: const [BoxShadow(color: Color(0x40000000), blurRadius: 40, offset: Offset(0, 18), spreadRadius: -12)],
        ),
        child: ClipRRect(borderRadius: BorderRadius.circular(28), child: _sheet(context, 0)),
      );

  // ── Wide windows: hero beside a floating sign-in card ──
  // Each half scrolls on its own, so short windows (e.g. 1280×600) never
  // clip the card; the language switch is pinned top-right.
  Widget _wide(BuildContext context) => Stack(children: [
        Row(children: [
          Expanded(
            flex: 11,
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(48, 72, 32, 40),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: _header(context, showLanguage: false),
                ),
              ),
            ),
          ),
          Expanded(
            flex: 10,
            child: Center(
              child: SingleChildScrollView(
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(24, 72, 48, 32),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: Responsive.formMaxWidth - 40), // 480
                  child: _card(context),
                ),
              ),
            ),
          ),
        ]),
        const Positioned(top: 20, right: 24, child: LanguageSwitch()),
      ]);

  // ── Dark header ──
  /// [showLanguage]: false on wide windows, where the switch sits top-right
  /// of the whole screen instead of beside the logo.
  Widget _header(BuildContext context, {bool showLanguage = true}) => Padding(
        padding: EdgeInsets.fromLTRB(20, 10, 20, _wrong ? 20 : 18),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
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
            // Expanded + ellipsis: the brand takes the free width, so the
            // language switch stays pinned to the end edge on every width,
            // and long Khmer "MERCHANT CENTER" never pushes it off 320 px.
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              Text('RED ANT', maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.title.copyWith(color: Colors.white, fontWeight: FontWeight.w800, letterSpacing: 0.6, height: 1.2)),
              const SizedBox(height: 1),
              Text(tr(context, 'MERCHANT CENTER'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.overline.copyWith(color: AppColors.sky300, fontSize: AppText.khmer ? 11 : 9, letterSpacing: AppText.khmer ? 0 : 1.6, height: 1.2)),
              ]),
            ),
            if (showLanguage) ...[
              const SizedBox(width: 12),
              const LanguageSwitch(),
            ],
          ]),
          const SizedBox(height: 20),
          Text(tr(context, _greeting()), style: AppText.label.copyWith(color: AppColors.sky300)),
          const SizedBox(height: 6),
          Text(tr(context, 'Ready to open your store?'), style: AppText.h1.copyWith(color: Colors.white)),
          const SizedBox(height: 6),
          Text(tr(context, 'Sign in to manage orders, menu and payouts.'), style: AppText.body.copyWith(color: AppColors.slate400)),
          if (!_wrong) ...[
            const SizedBox(height: 14),
            Wrap(spacing: 8, runSpacing: 8, children: [
              DarkPill(children: [
                Icon(Icons.schedule_rounded, size: 14, color: AppColors.sky300),
                const SizedBox(width: 6),
                Text(trn(context, 'Open {h}', {'h': '08:00 – 21:00'}),
                    style: AppText.caption.copyWith(color: Colors.white, fontWeight: FontWeight.w600)),
              ]),
              DarkPill(children: [
                Container(width: 8, height: 8, decoration: BoxDecoration(color: AppColors.green400, shape: BoxShape.circle)),
                const SizedBox(width: 6),
                Text('Hera Co. Bakery', style: AppText.caption.copyWith(color: Colors.white, fontWeight: FontWeight.w600)),
              ]),
            ]),
          ],
        ]),
      );

  // ── White sheet ──
  Widget _sheet(BuildContext context, double bottomInset) {
    final enabled = !_loading;
    final attemptsLeft = AuthSession.maxAttempts - AuthSession.failedAttempts;
    return Container(
      decoration: BoxDecoration(
        color: AppColors.bgCanvas,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.fromLTRB(24, 24, 24, 16 + bottomInset),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(tr(context, 'Merchant Sign In'), style: AppText.h2.copyWith(fontWeight: FontWeight.w800, letterSpacing: AppText.khmer ? 0 : -0.3)),
        const SizedBox(height: 4),
        Text(tr(context, 'Use the account linked to your store.'), style: AppText.caption.copyWith(fontSize: 13, fontWeight: FontWeight.w400)),
        const SizedBox(height: 14),
        AuthSegmented(
          phone: _usePhone,
          enabled: enabled,
          onChanged: (p) => setState(() {
            _usePhone = p;
            _idError = null;
            _wrong = false;
            _passwordError = null;
          }),
        ),
        if (_wrong) ...[
          const SizedBox(height: 14),
          AuthErrorBanner(
            title: _usePhone ? 'Incorrect phone number or password' : 'Incorrect email or password',
            body: attemptsLeft == 1
                ? tr(context, '1 attempt left before your account is locked for 15 minutes.')
                : trn(context, '{n} attempts left before your account is locked for 15 minutes.', {'n': attemptsLeft}),
          ),
        ],
        const SizedBox(height: 14),
        if (_usePhone)
          AuthField(
            key: const ValueKey('phone'),
            label: 'Phone number',
            controller: _phone,
            hint: '12 345 678',
            icon: Icons.phone_outlined,
            keyboard: TextInputType.phone,
            enabled: enabled,
            action: TextInputAction.next,
            autofill: const [AutofillHints.telephoneNumberNational],
            formatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(10), PhoneGroupFormatter()],
            prefix: CountryCodePrefix(code: _countryCode, enabled: enabled, onChanged: (c) => setState(() => _countryCode = c)),
            tone: _idError != null ? FieldTone.error : (_phoneValid ? FieldTone.success : FieldTone.normal),
            trailing: _phoneValid && _idError == null ? Icon(Icons.check_rounded, size: 20, color: AppColors.success) : null,
            message: _idError,
            onChanged: (_) => setState(() {
              _idError = null;
              _wrong = false;
            }),
          )
        else
          AuthField(
            key: const ValueKey('email'),
            label: 'Email address',
            controller: _email,
            hint: 'store@redant.app',
            icon: Icons.mail_outline_rounded,
            keyboard: TextInputType.emailAddress,
            enabled: enabled,
            action: TextInputAction.next,
            autofill: const [AutofillHints.email],
            tone: _idError != null ? FieldTone.error : FieldTone.normal,
            message: _idError,
            onChanged: (_) => setState(() {
              _idError = null;
              _wrong = false;
            }),
          ),
        const SizedBox(height: 14),
        AuthField(
          label: 'Password',
          controller: _password,
          hint: 'Enter your password',
          icon: Icons.lock_outline_rounded,
          password: true,
          enabled: enabled,
          action: TextInputAction.done,
          autofill: const [AutofillHints.password],
          tone: _passwordError != null ? FieldTone.error : FieldTone.normal,
          message: _passwordError,
          onChanged: (_) {
            if (_passwordError != null) setState(() => _passwordError = null);
          },
          onSubmitted: (_) => _submit(),
        ),
        const SizedBox(height: 14),
        // Checkbox left, link flush right (Spacer + loose Flexible split the free
        // space and left the link short of the right edge).
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Flexible(
            child: AuthCheckbox(value: _remember, enabled: enabled, label: 'Remember me', onChanged: (v) => setState(() => _remember = v)),
          ),
          const SizedBox(width: 12),
          InkWell(
            onTap: enabled ? _openForgot : null,
            borderRadius: BorderRadius.circular(6),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Text(tr(context, 'Forgot password?'),
                  style: AppText.bodyStrong.copyWith(color: enabled ? AppColors.textLink : AppColors.textDisabled)),
            ),
          ),
        ]),
        const SizedBox(height: 14),
        AuthCta(label: 'Sign In', loading: _loading, loadingLabel: 'Verifying credentials…', onPressed: _submit),
        // Footer right under the button (Figma auto-layout gap ~18).
        const SizedBox(height: 18),
        AuthLinkRow(
          text: 'New to Red Ant?',
          link: 'Register your store',
          enabled: enabled,
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RegisterStoreScreen())),
        ),
        const SizedBox(height: 6),
        AuthLinkRow(
          text: 'Got a team invite?',
          link: 'Join a team',
          enabled: enabled,
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const InviteCodeScreen())),
        ),
        const SizedBox(height: 10),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(Icons.verified_user_outlined, size: 14, color: AppColors.success),
          const SizedBox(width: 6),
          Flexible(
            child: Text(tr(context, '256-bit encrypted · 2-step verification on'),
                textAlign: TextAlign.center, style: AppText.caption.copyWith(color: AppColors.textDisabled)),
          ),
        ]),
        Center(
          child: TextButton.icon(
            onPressed: enabled ? () => showTestAccounts(context) : null,
            icon: Icon(Icons.science_outlined, size: 16, color: AppColors.textSecondary),
            label: Text(tr(context, 'Test accounts'), style: AppText.caption.copyWith(color: AppColors.textSecondary, fontWeight: FontWeight.w600)),
          ),
        ),
      ]),
    );
  }
}

/// "Test accounts" sheet — shows the mock logins (does not fill anything in).
Future<void> showTestAccounts(BuildContext context) => showCardSheet<void>(
      context,
      builder: (ctx) {
        Widget row(String label, String value) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(children: [
                SizedBox(width: 84, child: Text(tr(ctx, label), style: AppText.caption)),
                Expanded(child: SelectableText(value, style: AppText.bodyStrong)),
                IconButton(
                  tooltip: tr(ctx, 'Copy'),
                  visualDensity: VisualDensity.compact,
                  icon: Icon(Icons.copy_rounded, size: 18, color: AppColors.textSecondary),
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: value));
                    showToast(ctx, 'Copied', icon: Icons.copy_rounded);
                  },
                ),
              ]),
            );
        return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(tr(ctx, 'Test accounts'), style: AppText.h3),
          const SizedBox(height: 4),
          Text(tr(ctx, 'Mock logins for testing — no real accounts. They skip the new-device code.'), style: AppText.body),
          const SizedBox(height: 10),
          row('Email', 'test.store@redant.app'),
          row('Email', 'hera.bakery@redant.app'),
          row('Phone', '+855 12 345 678'),
          row('Phone', '+855 98 765 432'),
          row('Password', TestAccounts.password),
          const SizedBox(height: 8),
          Text(
            tr(ctx, 'A test email or phone with another password shows the wrong-password error. Any other valid email or phone signs in with a 6+ character password and asks for the code 123456.'),
            style: AppText.caption,
          ),
        ]);
      },
    );
