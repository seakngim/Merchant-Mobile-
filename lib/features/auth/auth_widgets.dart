import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/i18n/tr.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/common.dart';
import '../../data/app_settings.dart';

/// Shared pieces for the Merchant auth screens (Figma M01–M07, MF1–MF5).

// ── Mock session (front-end only) ─────────────────────────────────
/// Wrong-password counter and lock-out, kept in memory for the demo.
class AuthSession {
  AuthSession._();
  static const maxAttempts = 5;
  static const lockDuration = Duration(minutes: 15);

  static int failedAttempts = 0;
  static DateTime? lockedUntil;

  /// Set once this phone passed the new-device check (M05). Later sign-ins
  /// on the same device skip the code, like the real app. Sign out keeps it.
  static bool deviceTrusted = false;

  static bool get isLocked => lockedUntil != null && DateTime.now().isBefore(lockedUntil!);

  static void reset() {
    failedAttempts = 0;
    lockedUntil = null;
  }
}

/// Mock test accounts (no server). They sign straight in — no new-device
/// code — so the dashboard can be reached quickly. A test email / phone with
/// any other password gets the wrong-password error. Any other valid email or
/// phone still works with a 6+ character password and asks for the code.
/// Fields always open empty: type these yourself.
abstract final class TestAccounts {
  static const password = 'RedAnt@2026';
  static const emails = {'test.store@redant.app', 'hera.bakery@redant.app'};

  /// Digits after +855.
  static const phones = {'12345678', '98765432'};

  static String _digits(String s) {
    var d = s.replaceAll(RegExp(r'\D'), '');
    if (d.startsWith('0')) d = d.substring(1);
    return d;
  }

  static bool isTestId({required bool phone, required String id}) =>
      phone ? phones.contains(_digits(id)) : emails.contains(id.trim().toLowerCase());

  static bool matches({required bool phone, required String id, required String pw}) => isTestId(phone: phone, id: id) && pw == password;
}

/// Mock device / account details shown on the security screens.
const kMockDevice = 'Samsung Galaxy A54';
const kMockCity = 'Phnom Penh';
const kMockPhoneMasked = '+855 12 ••• 678';
const kMockEmailMasked = 's•••••@redant.app';

String hhmm(DateTime t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

/// 42 → "00:42", 899 → "14:59".
String clock(int seconds) {
  final s = seconds < 0 ? 0 : seconds;
  return '${(s ~/ 60).toString().padLeft(2, '0')}:${(s % 60).toString().padLeft(2, '0')}';
}

/// "+855 12 ••• 678" from what the user typed (falls back to the mock number).
String maskPhone(String code, String digits) {
  final d = digits.replaceAll(RegExp(r'\D'), '');
  if (d.length < 6) return kMockPhoneMasked;
  return '$code ${d.substring(0, 2)} ••• ${d.substring(d.length - 3)}';
}

/// "s•••••@redant.app" from what the user typed.
String maskEmail(String email) {
  final at = email.indexOf('@');
  if (at < 1) return kMockEmailMasked;
  return '${email[0]}•••••${email.substring(at)}';
}

final emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$');

// ── Layout ────────────────────────────────────────────────────────
/// Full-height scroll body: children can use Spacer() to push the CTA down,
/// and the page still scrolls when the keyboard is up.
class AuthScroll extends StatelessWidget {
  const AuthScroll({super.key, required this.child, this.padding = const EdgeInsets.fromLTRB(24, 16, 24, 16)});
  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => CustomScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        slivers: [
          SliverFillRemaining(
            hasScrollBody: false,
            child: Padding(padding: padding, child: child),
          ),
        ],
      );
}

/// Nav bar of the light auth screens: [back]  (Step pill)  [help].
class AuthNavBar extends StatelessWidget {
  const AuthNavBar({super.key, required this.step, this.onBack, this.showBack = true});
  final String step;
  final VoidCallback? onBack;
  final bool showBack;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        child: Row(children: [
          if (showBack)
            SquareButton(icon: Icons.chevron_left_rounded, tooltip: 'Back', onTap: onBack ?? () => Navigator.maybePop(context))
          else
            const SizedBox(width: 40),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(color: AppColors.actionPrimarySubtle, borderRadius: BorderRadius.circular(999)),
            child: Text(tr(context, step), style: AppText.caption.copyWith(color: AppColors.textLink, fontWeight: FontWeight.w700)),
          ),
          const Spacer(),
          SquareButton(
            icon: Icons.help_outline_rounded,
            tooltip: 'Help',
            onTap: () => showToast(context, 'Merchant Support is available 7:00 – 22:00 every day', icon: Icons.support_agent_rounded),
          ),
        ]),
      );
}

/// 64×64 round tinted icon badge above the screen title.
class AuthIconBadge extends StatelessWidget {
  const AuthIconBadge(this.icon, {super.key, Color? fg, Color? bg, this.size = 64}) : _bg = bg, _fg = fg;
  final IconData icon;
  final Color? _bg;
  Color get bg => _bg ?? AppColors.actionPrimarySubtle;
  final Color? _fg;
  Color get fg => _fg ?? AppColors.actionPrimary;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
        child: Icon(icon, color: fg, size: size * 0.45),
      );
}

/// Title (26 extra-bold) + body (15 / 22 secondary).
class AuthHeading extends StatelessWidget {
  const AuthHeading(this.title, {super.key, this.body, this.bodyWidget, this.center = false, this.titleSize = 26});
  final String title;
  final String? body;
  final Widget? bodyWidget;
  final bool center;
  final double titleSize;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: center ? CrossAxisAlignment.center : CrossAxisAlignment.start,
        children: [
          Text(tr(context, title),
              style: AppText.h1.copyWith(fontSize: titleSize), textAlign: center ? TextAlign.center : TextAlign.start),
          if (body != null || bodyWidget != null) const SizedBox(height: 8),
          if (body != null)
            Text(tr(context, body!), style: authBodyStyle, textAlign: center ? TextAlign.center : TextAlign.start),
          ?bodyWidget,
        ],
      );
}

TextStyle get authBodyStyle => AppText.bodyLarge.copyWith(color: AppColors.textSecondary, height: AppText.khmer ? 1.6 : 22 / 15);

/// Translates [template] and renders `{name}` slots in bold primary text:
/// "We sent a 6-digit code to **+855 12 ••• 678**."
Widget richTemplate(BuildContext context, String template, Map<String, String> args,
    {TextStyle? style, TextStyle? boldStyle, List<InlineSpan> trailing = const [], TextAlign textAlign = TextAlign.start}) {
  final base = style ?? authBodyStyle;
  final bold = boldStyle ?? base.copyWith(color: AppColors.textPrimary, fontWeight: FontWeight.w600);
  final text = tr(context, template);
  final spans = <InlineSpan>[];
  final re = RegExp(r'\{(\w+)\}');
  var last = 0;
  for (final m in re.allMatches(text)) {
    if (m.start > last) spans.add(TextSpan(text: text.substring(last, m.start)));
    spans.add(TextSpan(text: args[m.group(1)] ?? m.group(0), style: bold));
    last = m.end;
  }
  if (last < text.length) spans.add(TextSpan(text: text.substring(last)));
  spans.addAll(trailing);
  return Text.rich(TextSpan(style: base, children: spans), textAlign: textAlign);
}

/// Primary CTA with the soft red drop shadow from the Figma Button.
class CtaShadow extends StatelessWidget {
  const CtaShadow({super.key, required this.child, this.on = true});
  final Widget child;
  final bool on;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          boxShadow: on ? const [BoxShadow(color: Color(0x4DDB2626), blurRadius: 22, offset: Offset(0, 10), spreadRadius: -6)] : null,
        ),
        child: child,
      );
}

/// "New to Red Ant? Register your store" style row: grey text + red link.
class AuthLinkRow extends StatelessWidget {
  const AuthLinkRow({super.key, required this.text, required this.link, required this.onTap, this.icon, this.size = 14, this.enabled = true});
  final String text, link;
  final VoidCallback onTap;
  final IconData? icon;
  final double size;
  final bool enabled;

  @override
  Widget build(BuildContext context) => Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 6,
        children: [
          if (icon != null) Icon(icon, size: 16, color: AppColors.textSecondary),
          Text(tr(context, text), style: AppText.body.copyWith(fontSize: size, color: AppColors.textSecondary)),
          InkWell(
            onTap: enabled ? onTap : null,
            borderRadius: BorderRadius.circular(6),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Text(tr(context, link),
                  style: AppText.body.copyWith(
                      fontSize: size,
                      fontWeight: size >= 14 ? FontWeight.w700 : FontWeight.w600,
                      color: enabled ? AppColors.textLink : AppColors.textDisabled)),
            ),
          ),
        ],
      );
}

/// Inline info / tip banner (Figma Alert · Info).
class AuthAlert extends StatelessWidget {
  const AuthAlert(this.text, {super.key, this.icon = Icons.lock_outline_rounded});
  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(color: AppColors.infoBg, borderRadius: BorderRadius.circular(12)),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(padding: const EdgeInsets.only(top: 1), child: Icon(icon, size: 16, color: AppColors.info)),
          const SizedBox(width: 10),
          Expanded(child: Text(tr(context, text), style: AppText.caption.copyWith(color: const Color(0xFF0284C7)))),
        ]),
      );
}

/// Red error banner (M03 "Incorrect email or password").
class AuthErrorBanner extends StatelessWidget {
  const AuthErrorBanner({super.key, required this.title, required this.body});
  final String title, body;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.dangerBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.dark ? const Color(0xFF7F1D1D) : const Color(0xFFFECACA)),
        ),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(padding: EdgeInsets.only(top: 1), child: Icon(Icons.error_outline_rounded, size: 18, color: AppColors.danger)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(tr(context, title), style: AppText.label.copyWith(color: AppColors.dangerText, fontWeight: FontWeight.w700)),
              const SizedBox(height: 2),
              Text(body, style: AppText.caption.copyWith(color: AppColors.danger, fontSize: 13)),
            ]),
          ),
        ]),
      );
}

/// Square red checkbox + label (Figma Checkbox).
class AuthCheckbox extends StatelessWidget {
  const AuthCheckbox({super.key, required this.value, required this.onChanged, required this.label, this.sub, this.enabled = true});
  final bool value;
  final ValueChanged<bool> onChanged;
  final String label;
  final String? sub;
  final bool enabled;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: enabled ? () => onChanged(!value) : null,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            mainAxisSize: sub == null ? MainAxisSize.min : MainAxisSize.max,
            crossAxisAlignment: sub == null ? CrossAxisAlignment.center : CrossAxisAlignment.start,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  color: value ? AppColors.actionPrimary : AppColors.bgCanvas,
                  borderRadius: BorderRadius.circular(6),
                  border: value ? null : Border.all(color: AppColors.borderStrong, width: 1.5),
                ),
                child: value ? const Icon(Icons.check_rounded, size: 15, color: Colors.white) : null,
              ),
              const SizedBox(width: 10),
              Flexible(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                  Text(tr(context, label),
                      style: sub == null
                          ? AppText.body.copyWith(fontWeight: FontWeight.w500)
                          : AppText.bodyStrong),
                  if (sub != null) ...[
                    const SizedBox(height: 2),
                    Text(tr(context, sub!), style: AppText.caption.copyWith(fontWeight: FontWeight.w400)),
                  ],
                ]),
              ),
            ],
          ),
        ),
      );
}

// ── Text field (Figma Text field: Default / Focus / Filled / Error / Success / Disabled) ──
enum FieldTone { normal, error, success }

class AuthField extends StatefulWidget {
  const AuthField({
    super.key,
    required this.label,
    required this.controller,
    this.hint,
    this.icon,
    this.password = false,
    this.keyboard,
    this.tone = FieldTone.normal,
    this.message,
    this.helper,
    this.prefix,
    this.trailing,
    this.enabled = true,
    this.autofocus = false,
    this.onChanged,
    this.onSubmitted,
    this.formatters,
    this.autofill,
    this.action,
  });

  final String label;
  final TextEditingController controller;
  final String? hint;
  final IconData? icon;

  /// Obscured with an eye / eye-off toggle.
  final bool password;
  final TextInputType? keyboard;
  final FieldTone tone;

  /// Error / success line under the box (translated).
  final String? message;

  /// Grey helper under the box (translated).
  final String? helper;

  /// Widget before the input (country code picker).
  final Widget? prefix;
  final Widget? trailing;
  final bool enabled, autofocus;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final List<TextInputFormatter>? formatters;
  final Iterable<String>? autofill;
  final TextInputAction? action;

  @override
  State<AuthField> createState() => _AuthFieldState();
}

class _AuthFieldState extends State<AuthField> {
  final _focus = FocusNode();
  bool _hidden = true;

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final focused = _focus.hasFocus && widget.enabled;
    final error = widget.tone == FieldTone.error;
    final success = widget.tone == FieldTone.success;
    final hasText = widget.controller.text.isNotEmpty;

    final Color border = error
        ? AppColors.danger
        : focused
            ? AppColors.actionPrimary
            : success
                ? AppColors.success
                : AppColors.borderDefault;
    final double borderW = (error || focused) ? 1.5 : 1;
    final Color fill = !widget.enabled
        ? AppColors.bgMuted
        : error
            ? AppColors.dangerBg
            : (focused || hasText || success)
                ? AppColors.bgCanvas
                : AppColors.bgSubtle;
    final Color iconColor = !widget.enabled
        ? AppColors.textDisabled
        : (error || focused)
            ? AppColors.actionPrimary
            : AppColors.textPrimary;

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(tr(context, widget.label),
            style: AppText.label.copyWith(color: widget.enabled ? AppColors.textBody : AppColors.textDisabled)),
      ),
      AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        height: 50,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: border, width: borderW),
          boxShadow: (focused || error) && widget.enabled
              ? const [BoxShadow(color: Color(0x24DB2626), spreadRadius: 4)]
              : null,
        ),
        child: Row(children: [
          if (widget.icon != null) ...[Icon(widget.icon, size: 20, color: iconColor), const SizedBox(width: 10)],
          if (widget.prefix != null) widget.prefix!,
          Expanded(
            child: TextField(
              controller: widget.controller,
              focusNode: _focus,
              enabled: widget.enabled,
              autofocus: widget.autofocus,
              obscureText: widget.password && _hidden,
              obscuringCharacter: '•',
              keyboardType: widget.keyboard,
              textInputAction: widget.action,
              inputFormatters: widget.formatters,
              autofillHints: widget.autofill,
              enableSuggestions: !widget.password,
              autocorrect: false,
              onChanged: (v) {
                setState(() {});
                widget.onChanged?.call(v);
              },
              onSubmitted: widget.onSubmitted,
              cursorColor: AppColors.actionPrimary,
              cursorWidth: 2,
              style: AppText.bodyLarge.copyWith(
                color: widget.enabled ? AppColors.textPrimary : AppColors.textSecondary,
                fontWeight: FontWeight.w500,
                letterSpacing: widget.password && _hidden ? 2 : 0,
              ),
              decoration: InputDecoration(
                isCollapsed: true,
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                disabledBorder: InputBorder.none,
                errorBorder: InputBorder.none,
                focusedErrorBorder: InputBorder.none,
                hintText: widget.hint == null ? null : tr(context, widget.hint!),
                hintStyle: AppText.bodyLarge.copyWith(color: AppColors.textDisabled),
              ),
            ),
          ),
          if (widget.password)
            InkResponse(
              radius: 20,
              onTap: widget.enabled ? () => setState(() => _hidden = !_hidden) : null,
              child: Tooltip(
                message: tr(context, _hidden ? 'Show password' : 'Hide password'),
                child: Icon(_hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                    size: 20, color: focused || error ? AppColors.textSecondary : AppColors.textPrimary),
              ),
            ),
          if (widget.trailing != null) ...[const SizedBox(width: 8), widget.trailing!],
        ]),
      ),
      if (widget.message != null)
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Row(children: [
            Icon(success ? Icons.check_rounded : Icons.error_outline_rounded,
                size: 14, color: success ? AppColors.success : AppColors.danger),
            const SizedBox(width: 6),
            Expanded(
              child: Text(tr(context, widget.message!),
                  style: AppText.caption.copyWith(color: success ? AppColors.success : AppColors.danger)),
            ),
          ]),
        )
      else if (widget.helper != null)
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(tr(context, widget.helper!), style: AppText.caption.copyWith(fontWeight: FontWeight.w400)),
        ),
    ]);
  }
}

/// "+855 ⌄ |" country-code prefix for phone fields. Tap opens a card sheet.
class CountryCodePrefix extends StatelessWidget {
  const CountryCodePrefix({super.key, required this.code, required this.onChanged, this.enabled = true});
  final String code;
  final ValueChanged<String> onChanged;
  final bool enabled;

  static const codes = [
    ('+855', 'Cambodia'),
    ('+66', 'Thailand'),
    ('+84', 'Vietnam'),
    ('+86', 'China'),
  ];

  Future<void> _pick(BuildContext context) async {
    final picked = await showCardSheet<String>(
      context,
      builder: (ctx) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const SheetHeader('Country code'),
        const SizedBox(height: 14),
        for (final c in codes)
          OptionTile(
            label: c.$2,
            sub: c.$1,
            selected: c.$1 == code,
            onTap: () => Navigator.pop(ctx, c.$1),
          ),
      ]),
    );
    if (picked != null) onChanged(picked);
  }

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: enabled ? () => _pick(context) : null,
        borderRadius: BorderRadius.circular(8),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Text(code, style: AppText.bodyLarge.copyWith(color: AppColors.textPrimary, fontWeight: FontWeight.w600)),
          const SizedBox(width: 4),
          Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: AppColors.textDisabled),
          const SizedBox(width: 8),
          Container(width: 1, height: 22, color: AppColors.borderDefault),
          const SizedBox(width: 10),
        ]),
      );
}

/// Email | Phone number segmented control (Figma Segmented).
class AuthSegmented extends StatelessWidget {
  const AuthSegmented({super.key, required this.phone, required this.onChanged, this.enabled = true});
  final bool phone;
  final ValueChanged<bool> onChanged;
  final bool enabled;

  Widget _tab(BuildContext context, {required bool active, required IconData icon, required String label, required VoidCallback onTap}) {
    final fg = !enabled
        ? AppColors.textDisabled
        : active
            ? AppColors.textPrimary
            : AppColors.textSecondary;
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: enabled ? onTap : null,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          height: 38,
          decoration: BoxDecoration(
            color: active ? AppColors.bgCanvas : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
            boxShadow: active
                ? const [
                    BoxShadow(color: Color(0x0F0F172A), blurRadius: 8, offset: Offset(0, 2)),
                    BoxShadow(color: Color(0x140F172A), blurRadius: 3, offset: Offset(0, 1)),
                  ]
                : null,
          ),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(icon, size: 16, color: active && enabled ? AppColors.textLink : (active ? AppColors.red400 : fg)),
            const SizedBox(width: 8),
            Flexible(
              child: Text(tr(context, label),
                  maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.bodyStrong.copyWith(color: fg)),
            ),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(color: AppColors.bgMuted, borderRadius: BorderRadius.circular(12)),
        child: Row(children: [
          _tab(context, active: !phone, icon: Icons.mail_outline_rounded, label: 'Email', onTap: () => onChanged(false)),
          const SizedBox(width: 4),
          _tab(context, active: phone, icon: Icons.phone_outlined, label: 'Phone number', onTap: () => onChanged(true)),
        ]),
      );
}

// ── Dark header bits ──────────────────────────────────────────────
/// Soft blurred colour blob (Figma "Glow").
class Glow extends StatelessWidget {
  const Glow({super.key, required this.color, required this.size, this.opacity = 0.9});
  final Color color;
  final double size, opacity;

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(colors: [
              color.withValues(alpha: opacity),
              color.withValues(alpha: opacity * 0.55),
              color.withValues(alpha: 0),
            ], stops: const [0, 0.45, 1]),
          ),
        ),
      );
}

/// Dark pill on navy (language switch, shift chips).
class DarkPill extends StatelessWidget {
  const DarkPill({super.key, required this.children, this.padding = const EdgeInsets.fromLTRB(10, 6, 12, 6)});
  final List<Widget> children;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Container(
        padding: padding,
        decoration: BoxDecoration(
          color: AppColors.bgInverseRaised,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: AppColors.slate700),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: children),
      );
}

/// Header language picker: 🌐 EN ⌄ → English / ខ្មែរ / 中文.
class LanguageSwitch extends StatelessWidget {
  const LanguageSwitch({super.key});

  static String short(AppLanguage l) => switch (l) { AppLanguage.en => 'EN', AppLanguage.km => 'ខ្មែរ', AppLanguage.zh => '中文' };

  @override
  Widget build(BuildContext context) {
    final current = AppSettings.instance.language;
    return PopupMenuButton<AppLanguage>(
      tooltip: tr(context, 'Language'),
      position: PopupMenuPosition.under,
      offset: const Offset(0, 6),
      color: AppColors.bgCanvas,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: BorderSide(color: AppColors.borderDefault)),
      onSelected: AppSettings.instance.setLanguage,
      itemBuilder: (_) => [
        for (final l in AppLanguage.values)
          PopupMenuItem<AppLanguage>(
            value: l,
            height: 44,
            child: Row(children: [
              Expanded(
                child: Text(l.label,
                    style: AppText.bodyStrong.copyWith(color: l == current ? AppColors.textLink : AppColors.textPrimary)),
              ),
              if (l == current) Icon(Icons.check_rounded, size: 18, color: AppColors.textLink),
            ]),
          ),
      ],
      child: DarkPill(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        children: [
          Icon(Icons.language_rounded, size: 14, color: AppColors.sky300),
          const SizedBox(width: 6),
          Text(short(current), style: AppText.caption.copyWith(color: Colors.white, fontWeight: FontWeight.w600)),
          const SizedBox(width: 6),
          Icon(Icons.keyboard_arrow_down_rounded, size: 14, color: AppColors.slate400),
        ],
      ),
    );
  }
}

/// 112 success badge: light ring + green disc + check.
class SuccessBadge extends StatelessWidget {
  const SuccessBadge({super.key, Color? ring}) : _ring = ring;
  final Color? _ring;
  Color get ring => _ring ?? AppColors.successBg;

  @override
  Widget build(BuildContext context) => Container(
        width: 112,
        height: 112,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: ring, shape: BoxShape.circle),
        child: Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(
            color: AppColors.success,
            shape: BoxShape.circle,
            boxShadow: [BoxShadow(color: Color(0x8016A34A), blurRadius: 30, offset: Offset(0, 10), spreadRadius: -6)],
          ),
          child: const Icon(Icons.check_rounded, size: 44, color: Colors.white),
        ),
      );
}

/// Primary CTA of the auth screens: red with drop shadow, optional trailing
/// arrow, and a "spinner + label" loading state (M04 "Verifying credentials…").
class AuthCta extends StatelessWidget {
  const AuthCta({super.key, required this.label, this.onPressed, this.loading = false, this.loadingLabel, this.arrow = true, this.icon});
  final String label;
  final String? loadingLabel;
  final VoidCallback? onPressed;
  final bool loading, arrow;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return Container(
        height: 54,
        width: double.infinity,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: AppColors.actionPrimary, borderRadius: BorderRadius.circular(14)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white)),
          const SizedBox(width: 10),
          Flexible(
            child: Text(tr(context, loadingLabel ?? label),
                maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.button.copyWith(color: Colors.white)),
          ),
        ]),
      );
    }
    return CtaShadow(
      on: onPressed != null,
      child: SizedBox(
        height: 54,
        child: AppButton(label: label, onPressed: onPressed, icon: icon, trailingIcon: arrow ? Icons.arrow_forward_rounded : null),
      ),
    );
  }
}

/// Shows a national number as "12 345 678" while typing (digits only).
class PhoneGroupFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final d = newValue.text.replaceAll(RegExp(r'\D'), '');
    final b = StringBuffer();
    for (var i = 0; i < d.length; i++) {
      if (i == 2 || i == 5) b.write(' ');
      b.write(d[i]);
    }
    final s = b.toString();
    return TextEditingValue(text: s, selection: TextSelection.collapsed(offset: s.length));
  }
}
