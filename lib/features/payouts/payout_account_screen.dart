import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/i18n/tr.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/common.dart';
import '../auth/auth_widgets.dart';
import '../auth/otp_screen.dart' show OtpErrorLine, OtpSuccessLine;
import '../auth/otp_widgets.dart';
import '../dashboard/dash_widgets.dart';
import '../dashboard/payouts_screen.dart' show nextPayoutDate;
import 'payout_account_state.dart';
import 'payout_widgets.dart';

// ── MR4 · Payout account ──────────────────────────────────────────
class PayoutAccountScreen extends StatefulWidget {
  const PayoutAccountScreen({super.key});

  @override
  State<PayoutAccountScreen> createState() => _PayoutAccountScreenState();
}

class _PayoutAccountScreenState extends State<PayoutAccountScreen> {
  final _state = PayoutAccountState.instance;
  late String _selected = _state.currentId;

  Future<void> _use() async {
    final a = _state.account(_selected);
    if (a == null) return;
    if (a.id == _state.currentId) {
      showToast(context, 'Payouts already go to this account', icon: Icons.info_outline_rounded);
      return;
    }
    final ok = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => ConfirmPayoutChangeScreen(accountId: a.id)));
    if (ok != true || !mounted) return;
    _state.setCurrent(a.id);
    showToast(context, trn(context, 'Future payouts will go to {account}', {'account': a.label}));
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgMuted,
      appBar: const MerchantBar('Payout account'),
      body: ListenableBuilder(
        listenable: _state,
        builder: (context, _) {
          final accounts = _state.accounts;
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
            children: [
              const IntroText('Choose where your weekly payouts are sent. The account name must match your business registration.'),
              const SizedBox(height: 12),
              const CapsLabel('Your accounts'),
              const SizedBox(height: 12),
              AppCard(
                radius: 16,
                padding: EdgeInsets.zero,
                child: Column(children: [
                  for (final (i, a) in accounts.indexed)
                    _AccountRow(
                      account: a,
                      current: a.id == _state.currentId,
                      selected: a.id == _selected,
                      divider: i < accounts.length - 1,
                      onTap: () {
                        if (!a.verified) {
                          showToast(context, 'We’re still verifying this account. You can use it once it’s verified.', icon: Icons.hourglass_top_rounded);
                          return;
                        }
                        setState(() => _selected = a.id);
                      },
                    ),
                ]),
              ),
              const SizedBox(height: 12),
              _AddAccountTile(onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AddBankAccountScreen()))),
              const SizedBox(height: 12),
              InfoNote(
                icon: Icons.verified_user_outlined,
                text: trn(context, 'For your security we’ll send a code to {phone} before changing where payouts go.', {'phone': kMockPhoneMasked}),
              ),
              const SizedBox(height: 12),
              CtaShadow(child: AppButton(label: 'Use this account', onPressed: _use)),
            ],
          );
        },
      ),
    );
  }
}

class _AccountRow extends StatelessWidget {
  const _AccountRow({required this.account, required this.current, required this.selected, required this.divider, required this.onTap});
  final PayoutAccount account;
  final bool current, selected, divider;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final a = account;
    return Semantics(
      selected: selected,
      button: true,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(border: divider ? Border(bottom: BorderSide(color: AppColors.borderDefault)) : null),
          child: Row(children: [
            BankLogo(a.bank),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Wrap(spacing: 6, runSpacing: 2, crossAxisAlignment: WrapCrossAlignment.center, children: [
                  Text(a.bankName, style: AppText.bodyStrong.copyWith(fontSize: 15)),
                  if (current) const MiniTag('Current'),
                  if (!a.verified) MiniTag.warning('Verifying'),
                ]),
                const SizedBox(height: 2),
                Text(
                  trn(context, a.verified ? '••• {last4} · {name} · verified' : '••• {last4} · {name} · verifying', {'last4': a.last4, 'name': a.holder}),
                  style: AppText.caption.copyWith(fontWeight: FontWeight.w400),
                ),
              ]),
            ),
            const SizedBox(width: 12),
            RadioDot(selected: selected, enabled: a.verified),
          ]),
        ),
      ),
    );
  }
}

class _AddAccountTile extends StatelessWidget {
  const _AddAccountTile({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => CustomPaint(
        painter: _DashedRRectPainter(color: AppColors.borderStrong, radius: 16),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(children: [
                const IconTile(Icons.credit_card_rounded, size: 40, radius: 12, iconSize: 20),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(tr(context, 'Add bank account'), style: AppText.bodyStrong.copyWith(fontSize: 15, color: AppColors.textLink)),
                    const SizedBox(height: 2),
                    Text(tr(context, 'ABA, ACLEDA, Wing, Canadia, Prince and more'), style: AppText.caption.copyWith(fontWeight: FontWeight.w400)),
                  ]),
                ),
                const SizedBox(width: 8),
                Icon(Icons.chevron_right_rounded, size: 18, color: AppColors.textSecondary),
              ]),
            ),
          ),
        ),
      );
}

/// 1px dashed rounded-rectangle outline.
class _DashedRRectPainter extends CustomPainter {
  const _DashedRRectPainter({required this.color, required this.radius});
  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final path = Path()..addRRect(RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius)).deflate(0.5));
    for (final metric in path.computeMetrics()) {
      var d = 0.0;
      while (d < metric.length) {
        canvas.drawPath(metric.extractPath(d, d + 5), paint);
        d += 9;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRRectPainter old) => old.color != color || old.radius != radius;
}

// ── MR4o · Confirm payout change (OTP) ────────────────────────────
/// Pops `true` once a valid code is entered (any 6 digits except 000000).
class ConfirmPayoutChangeScreen extends StatefulWidget {
  const ConfirmPayoutChangeScreen({super.key, required this.accountId});
  final String accountId;

  @override
  State<ConfirmPayoutChangeScreen> createState() => _ConfirmPayoutChangeScreenState();
}

class _ConfirmPayoutChangeScreenState extends State<ConfirmPayoutChangeScreen> {
  static const _resendSeconds = 42;
  static const _maxTries = 3;

  final _code = TextEditingController(); // always starts empty
  final _otpKey = GlobalKey<OtpInputState>();
  late final Countdown _timer = Countdown(() {
    if (mounted) setState(() {});
  });

  int _triesLeft = _maxTries;
  bool _wrong = false, _verifying = false, _verified = false;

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

  Future<void> _confirm() async {
    if (!_complete || _blocked || _verifying) return;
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
    setState(() {
      _verifying = false;
      _verified = true;
    });
    await Future.delayed(const Duration(milliseconds: 500));
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final a = PayoutAccountState.instance.account(widget.accountId) ?? PayoutAccountState.instance.current;
    final small = AppText.body.copyWith(color: AppColors.textSecondary, fontSize: 13);
    final link = AppText.label.copyWith(color: AppColors.textLink);
    return Scaffold(
      backgroundColor: AppColors.bgCanvas,
      body: SafeArea(
        child: Column(children: [
          const AuthNavBar(step: 'Security check'),
          Expanded(
            child: AuthScroll(
              padding: const EdgeInsets.fromLTRB(24, 18, 24, 12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                const Align(alignment: Alignment.centerLeft, child: AuthIconBadge(Icons.gpp_good_outlined)),
                const SizedBox(height: 18),
                AuthHeading(
                  'Confirm payout change',
                  bodyWidget: richTemplate(context, 'Enter the 6-digit code we sent to {p} to send future payouts to the account below.', {'p': kMockPhoneMasked}),
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: AppColors.bgSubtle,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.borderDefault),
                  ),
                  child: Row(children: [
                    BankLogo(a.bank),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(a.label, style: AppText.bodyStrong.copyWith(fontWeight: FontWeight.w700)),
                        const SizedBox(height: 2),
                        Text(trn(context, '{name} · from next payout ({date})', {'name': a.holder, 'date': nextPayoutDate(context)}),
                            style: AppText.caption.copyWith(fontWeight: FontWeight.w400)),
                      ]),
                    ),
                    const SizedBox(width: 8),
                    Pill('NEW', fg: AppColors.warning, bg: AppColors.warningBg),
                  ]),
                ),
                const SizedBox(height: 18),
                OtpInput(
                  key: _otpKey,
                  controller: _code,
                  enabled: !_verifying && !_verified,
                  tone: _verified ? OtpTone.success : (_wrong ? OtpTone.error : OtpTone.normal),
                  onChanged: (_) {
                    if (_wrong) setState(() => _wrong = false);
                  },
                  onCompleted: (_) => setState(() {}),
                ),
                if (_verified) ...[
                  const SizedBox(height: 12),
                  const OtpSuccessLine(),
                ] else if (_wrong || _blocked) ...[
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
                  label: 'Confirm change',
                  loading: _verifying,
                  loadingLabel: 'Verifying…',
                  onPressed: _complete && !_blocked && !_verified ? _confirm : null,
                ),
                const SizedBox(height: 14),
                Wrap(alignment: WrapAlignment.center, crossAxisAlignment: WrapCrossAlignment.center, spacing: 6, children: [
                  Text(tr(context, 'Try another way:'), style: small),
                  InkWell(
                    onTap: () => showToast(context, 'We emailed a code to your store email', icon: Icons.mail_outline_rounded),
                    child: Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: Text(tr(context, 'Email code'), style: link)),
                  ),
                  Text('·', style: small.copyWith(color: AppColors.textDisabled)),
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
}

// ── MR5 · Add bank account ────────────────────────────────────────
class AddBankAccountScreen extends StatefulWidget {
  const AddBankAccountScreen({super.key});

  @override
  State<AddBankAccountScreen> createState() => _AddBankAccountScreenState();
}

class _AddBankAccountScreenState extends State<AddBankAccountScreen> {
  // Form always starts empty.
  final _holder = TextEditingController();
  final _number = TextEditingController();
  final _otherName = TextEditingController();
  String? _bankId;
  bool _usePayouts = true;
  bool _submitted = false, _saving = false;

  @override
  void dispose() {
    _holder.dispose();
    _number.dispose();
    _otherName.dispose();
    super.dispose();
  }

  String get _digits => _number.text.replaceAll(RegExp(r'\D'), '');

  String? get _bankError => _bankId == null ? 'Choose your bank' : null;
  String? get _otherError => _bankId == 'other' && _otherName.text.trim().length < 2 ? 'Enter the bank name' : null;
  String? get _holderError {
    final t = _holder.text.trim();
    if (t.isEmpty) return 'Enter the account holder name';
    if (t.length < 3) return 'Name is too short';
    if (RegExp(r'\d').hasMatch(t)) return 'Name can’t contain numbers';
    return null;
  }

  String? get _numberError {
    if (_digits.isEmpty) return 'Enter the account number';
    if (_digits.length < 6 || _digits.length > 16) return 'Account numbers are 6–16 digits';
    return null;
  }

  bool get _valid => _bankError == null && _otherError == null && _holderError == null && _numberError == null;

  Future<void> _add() async {
    setState(() => _submitted = true);
    if (!_valid) return;
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    await Future.delayed(const Duration(milliseconds: 900));
    if (!mounted) return;
    final a = PayoutAccountState.instance.addAccount(
      bankId: _bankId!,
      number: _number.text.trim(),
      holder: _holder.text.trim().toUpperCase(),
      customBankName: _bankId == 'other' ? _otherName.text.trim() : null,
      useForPayouts: _usePayouts,
    );
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => BankAccountAddedScreen(accountId: a.id)));
  }

  @override
  Widget build(BuildContext context) {
    final bank = _bankId == null ? null : bankById(_bankId!);
    return Scaffold(
      backgroundColor: AppColors.bgMuted,
      appBar: const MerchantBar('Add bank account'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        children: [
          const CapsLabel('Bank'),
          const SizedBox(height: 12),
          LayoutBuilder(builder: (context, c) {
            final w = (c.maxWidth - 16) / 3;
            return Wrap(spacing: 8, runSpacing: 8, children: [
              for (final b in payoutBanks)
                SizedBox(
                  width: w,
                  child: _BankChoice(bank: b, selected: b.id == _bankId, onTap: () => setState(() => _bankId = b.id)),
                ),
            ]);
          }),
          if (_submitted && _bankError != null) ...[
            const SizedBox(height: 8),
            Text(tr(context, _bankError!), style: AppText.caption.copyWith(color: AppColors.danger)),
          ],
          if (_bankId == 'other') ...[
            const SizedBox(height: 12),
            AppTextField(
              label: 'Bank name',
              controller: _otherName,
              hint: 'e.g. Sathapana Bank',
              icon: Icons.account_balance_outlined,
              error: _submitted ? _otherError : null,
              onChanged: (_) => setState(() {}),
            ),
          ],
          const SizedBox(height: 12),
          AppTextField(
            label: 'Account holder name',
            controller: _holder,
            hint: 'As shown on your bank account',
            icon: Icons.person_outline_rounded,
            error: _submitted ? _holderError : null,
            helper: 'Must match your business registration',
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 12),
          AppTextField(
            label: 'Account number',
            controller: _number,
            hint: 'e.g. 010 555 612',
            icon: Icons.tag_rounded,
            keyboard: TextInputType.number,
            error: _submitted ? _numberError : null,
            helper: bank == null || bank.id == 'other'
                ? 'Digits only — spaces are fine'
                : trn(context, '{bank} account · USD', {'bank': bank.short}),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 12),
          AppCard(
            radius: 16,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            onTap: () => setState(() => _usePayouts = !_usePayouts),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(tr(context, 'Use for payouts'), style: AppText.bodyStrong.copyWith(fontSize: 15)),
                  const SizedBox(height: 2),
                  Text(tr(context, 'Starting from the next payout after it’s verified'), style: AppText.caption.copyWith(fontWeight: FontWeight.w400)),
                ]),
              ),
              const SizedBox(width: 12),
              AppSwitch(value: _usePayouts, onChanged: (v) => setState(() => _usePayouts = v)),
            ]),
          ),
          const SizedBox(height: 12),
          CtaShadow(child: AppButton(label: 'Add account', loading: _saving, onPressed: _add)),
        ],
      ),
    );
  }
}

class _BankChoice extends StatelessWidget {
  const _BankChoice({required this.bank, required this.selected, required this.onTap});
  final PayoutBank bank;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        selected: selected,
        button: true,
        child: Material(
          color: AppColors.bgCanvas,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: selected ? AppColors.textLink : AppColors.borderDefault, width: selected ? 2 : 1),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () {
              HapticFeedback.selectionClick();
              onTap();
            },
            child: Padding(
              padding: const EdgeInsets.fromLTRB(6, 12, 6, 10),
              child: Column(children: [
                BankLogo(bank),
                const SizedBox(height: 6),
                Text(tr(context, bank.short), maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.label.copyWith(color: AppColors.textPrimary)),
              ]),
            ),
          ),
        ),
      );
}

// ── MR6 · Bank account added ──────────────────────────────────────
class BankAccountAddedScreen extends StatelessWidget {
  const BankAccountAddedScreen({super.key, required this.accountId});
  final String accountId;

  @override
  Widget build(BuildContext context) {
    final state = PayoutAccountState.instance;
    return Scaffold(
      backgroundColor: AppColors.bgMuted,
      appBar: const MerchantBar('Add bank account'),
      body: SafeArea(
        top: false,
        child: ListenableBuilder(
          listenable: state,
          builder: (context, _) {
            final a = state.account(accountId) ?? state.current;
            return Column(children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 40, 16, 24),
                  children: [
                    Center(
                      child: Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(color: AppColors.successBg, shape: BoxShape.circle),
                        child: Icon(Icons.check_circle_outline_rounded, size: 36, color: AppColors.success),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(tr(context, 'Bank account added'), textAlign: TextAlign.center, style: AppText.h2),
                    const SizedBox(height: 8),
                    Text(
                      trn(context, 'We’re verifying it with {bank}. This usually takes under 1 hour — we’ll notify you when it’s ready.', {'bank': a.bankName}),
                      textAlign: TextAlign.center,
                      style: AppText.body.copyWith(color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 20),
                    AppCard(
                      radius: 16,
                      padding: const EdgeInsets.all(16),
                      child: Row(children: [
                        BankLogo(a.bank),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(a.label, style: AppText.title),
                            const SizedBox(height: 2),
                            Text(a.holder, style: AppText.caption.copyWith(fontWeight: FontWeight.w400)),
                          ]),
                        ),
                        const SizedBox(width: 8),
                        a.verified ? const MiniTag('Verified') : MiniTag.warning('Verifying'),
                      ]),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: CtaShadow(child: AppButton(label: 'Done', onPressed: () => Navigator.pop(context))),
              ),
            ]);
          },
        ),
      ),
    );
  }
}
