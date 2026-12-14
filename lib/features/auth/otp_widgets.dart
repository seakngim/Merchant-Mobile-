import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/i18n/tr.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import 'auth_widgets.dart';

/// OTP pieces shared by M05 and MF3: 6-box input, countdown, resend row.

// ── OTP input (6 boxes, numeric, auto-advance, paste) ─────────────
enum OtpTone { normal, success, error }

/// One invisible text field drives six boxes, so typing auto-advances,
/// backspace goes back, and pasting a whole code (even "482 719") fills all six.
class OtpInput extends StatefulWidget {
  const OtpInput({super.key, required this.controller, this.tone = OtpTone.normal, this.onCompleted, this.onChanged, this.autofocus = true, this.enabled = true});
  final TextEditingController controller;
  final OtpTone tone;
  final ValueChanged<String>? onCompleted;
  final ValueChanged<String>? onChanged;
  final bool autofocus, enabled;

  static const length = 6;

  @override
  State<OtpInput> createState() => OtpInputState();
}

class OtpInputState extends State<OtpInput> {
  final focus = FocusNode();

  @override
  void initState() {
    super.initState();
    focus.addListener(() => setState(() {}));
    widget.controller.addListener(_onText);
  }

  @override
  void didUpdateWidget(covariant OtpInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onText);
      widget.controller.addListener(_onText);
    }
  }

  void _onText() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onText);
    focus.dispose();
    super.dispose();
  }

  void requestFocus() => focus.requestFocus();

  Widget _box(int i, String code) {
    final filled = i < code.length;
    final current = focus.hasFocus && i == code.length && widget.tone == OtpTone.normal;
    final (Color bg, Color border, double bw, Color fg) = switch (widget.tone) {
      OtpTone.success => (AppColors.bgCanvas, AppColors.success, 1.5, AppColors.textPrimary),
      OtpTone.error => (AppColors.dangerBg, AppColors.danger, 1.5, AppColors.danger),
      OtpTone.normal => current
          ? (AppColors.bgCanvas, AppColors.actionPrimary, 1.5, AppColors.textPrimary)
          : filled
              ? (AppColors.bgCanvas, AppColors.borderStrong, 1.0, AppColors.textPrimary)
              : (AppColors.bgSubtle, AppColors.borderDefault, 1.0, AppColors.textPrimary),
    };
    return Expanded(
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        height: 58,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: border, width: bw),
          boxShadow: current ? const [BoxShadow(color: Color(0x24DC2626), spreadRadius: 4)] : null,
        ),
        child: filled
            ? Text(code[i], style: AppText.h1.copyWith(fontSize: 24, fontWeight: FontWeight.w700, color: fg, letterSpacing: 0))
            : current
                ? const _BlinkingCaret()
                : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final code = widget.controller.text;
    return Stack(children: [
      Row(children: [
        for (var i = 0; i < OtpInput.length; i++) ...[
          if (i > 0) const SizedBox(width: 9),
          _box(i, code),
        ],
      ]),
      // Transparent input on top: receives taps, typing, long-press paste.
      Positioned.fill(
        child: TextField(
          controller: widget.controller,
          focusNode: focus,
          enabled: widget.enabled,
          autofocus: widget.autofocus,
          keyboardType: TextInputType.number,
          autofillHints: const [AutofillHints.oneTimeCode],
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(OtpInput.length),
          ],
          showCursor: false,
          enableSuggestions: false,
          autocorrect: false,
          style: const TextStyle(color: Colors.transparent, fontSize: 1, height: 1),
          decoration: const InputDecoration(
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            disabledBorder: InputBorder.none,
            errorBorder: InputBorder.none,
            focusedErrorBorder: InputBorder.none,
            filled: false,
            counterText: '',
            contentPadding: EdgeInsets.symmetric(vertical: 24),
          ),
          onChanged: (v) {
            widget.onChanged?.call(v);
            if (v.length == OtpInput.length) widget.onCompleted?.call(v);
          },
        ),
      ),
    ]);
  }
}

class _BlinkingCaret extends StatefulWidget {
  const _BlinkingCaret();

  @override
  State<_BlinkingCaret> createState() => _BlinkingCaretState();
}

class _BlinkingCaretState extends State<_BlinkingCaret> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1000))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        builder: (_, _) => Opacity(
          opacity: _c.value < 0.55 ? 1 : 0,
          child: Container(width: 2, height: 24, color: AppColors.actionPrimary),
        ),
      );
}

// ── Countdown ─────────────────────────────────────────────────────
/// Ticks every second from [seconds] down to 0.
class Countdown {
  Countdown(this.onTick);
  final VoidCallback onTick;
  Timer? _t;
  int left = 0;

  bool get done => left <= 0;

  void start(int seconds) {
    _t?.cancel();
    left = seconds;
    _t = Timer.periodic(const Duration(seconds: 1), (t) {
      left--;
      if (left <= 0) {
        left = 0;
        t.cancel();
      }
      onTick();
    });
  }

  void dispose() => _t?.cancel();
}

/// "🕓 Resend code in 00:42            Resend"
class ResendRow extends StatelessWidget {
  const ResendRow({super.key, required this.secondsLeft, required this.onResend, this.urgent = false});
  final int secondsLeft;
  final VoidCallback onResend;

  /// Code expired / wrong: "Didn't get it? 00:00" and a red Resend.
  final bool urgent;

  @override
  Widget build(BuildContext context) {
    final ready = secondsLeft <= 0;
    return Row(children: [
      // Left group takes the free space so "Resend" sits flush right.
      Expanded(
        child: Row(children: [
          Icon(Icons.schedule_rounded, size: 16, color: AppColors.textSecondary),
          const SizedBox(width: 6),
          Flexible(
            child: Text(tr(context, ready && urgent ? 'Didn’t get it?' : 'Resend code in'),
                style: AppText.body.copyWith(color: AppColors.textSecondary), overflow: TextOverflow.ellipsis),
          ),
          const SizedBox(width: 6),
          Text(clock(secondsLeft), style: AppText.bodyStrong.copyWith(fontWeight: FontWeight.w700)),
        ]),
      ),
      const SizedBox(width: 8),
      InkWell(
        onTap: ready ? onResend : null,
        borderRadius: BorderRadius.circular(6),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
          child: Text(tr(context, 'Resend'),
              style: AppText.bodyStrong.copyWith(color: ready ? AppColors.textLink : AppColors.textDisabled, fontWeight: ready ? FontWeight.w700 : FontWeight.w600)),
        ),
      ),
    ]);
  }
}
