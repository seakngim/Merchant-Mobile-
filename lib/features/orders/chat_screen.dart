import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/i18n/tr.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/theme/dark_mode.dart';
import '../../core/widgets/common.dart';
import '../../data/merchant_store.dart';
import '../../data/models.dart';
import 'order_widgets.dart';

class _Msg {
  _Msg(this.text, this.time, {this.mine = false, this.system = false});
  final String text, time;
  final bool mine, system;
  bool seen = false;
}

/// MO5 / MO5b · Chat with customer (masked, closes 1 h after delivery).
class CustomerChatScreen extends StatefulWidget {
  const CustomerChatScreen({super.key, required this.orderId});
  final String orderId;

  @override
  State<CustomerChatScreen> createState() => _CustomerChatScreenState();
}

class _CustomerChatScreenState extends State<CustomerChatScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final _msgs = <_Msg>[];
  bool _seeded = false;
  Timer? _reply;

  static const _quick = ['Napkins added', 'Ready in 10 min', 'Rider is on the way'];

  @override
  void dispose() {
    _reply?.cancel();
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _seed(MerchantOrder o) {
    if (_seeded) return;
    _seeded = true;
    _msgs.add(_Msg(o.note.isNotEmpty ? o.note : 'Hi! Please add extra napkins, thank you!', addMinutes(o.placedAt, -4)));
    if (o.status != OrderStatus.pending) {
      _msgs.add(_Msg('accepted', acceptedAt(o), system: true));
    }
  }

  String _quickText(String q, MerchantOrder o) => switch (q) {
        'Napkins added' => trn(context, 'Sure! Extra napkins added. Your order will be ready by {t}.', {'t': readyBy(o)}),
        'Ready in 10 min' => tr(context, 'Your order will be ready in about 10 minutes.'),
        _ => tr(context, 'The rider is on the way to pick up your order.'),
      };

  void _send(String text) {
    final t = text.trim();
    if (t.isEmpty) return;
    final m = _Msg(t, nowHhmm(), mine: true);
    setState(() {
      _msgs.add(m);
      _input.clear();
    });
    _toBottom();
    _reply?.cancel();
    _reply = Timer(const Duration(milliseconds: 1600), () {
      if (!mounted) return;
      setState(() {
        m.seen = true;
        _msgs.add(_Msg('Great, thank you!', nowHhmm()));
      });
      _toBottom();
    });
  }

  void _toBottom() => WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scroll.hasClients) {
          _scroll.animateTo(_scroll.position.maxScrollExtent, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
        }
      });

  String _statusLabel(OrderStatus s) => switch (s) {
        OrderStatus.pending => 'New',
        OrderStatus.preparing => 'Preparing',
        OrderStatus.ready => 'Ready',
        OrderStatus.pickedUp => 'Picked up',
        OrderStatus.completed => 'Delivered',
        OrderStatus.rejected => 'Rejected',
      };

  @override
  Widget build(BuildContext context) {
    final o = MerchantStore.instance.order(widget.orderId);
    if (o == null) {
      return const Scaffold(appBar: MerchantBar('Chat'), body: Center(child: EmptyState(icon: Icons.chat_bubble_outline_rounded, title: 'Order not found')));
    }
    _seed(o);
    return Scaffold(
      backgroundColor: AppColors.bgMuted,
      appBar: MerchantBar(o.customer, actions: [
        RoundTintButton(
          icon: Icons.call_outlined,
          size: 40,
          tooltip: 'Call customer',
          onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => CallingScreen(orderId: o.id))),
        ),
      ]),
      body: Column(children: [
        Expanded(
          child: ListView(
            controller: _scroll,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                decoration: BoxDecoration(color: AppColors.infoBg, borderRadius: BorderRadius.circular(12)),
                child: Row(children: [
                  Icon(Icons.inventory_2_outlined, size: 16, color: AppColors.info),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${o.id} · ${tr(context, _statusLabel(o.status))} · ${trn(context, 'ready by {t}', {'t': readyBy(o)})}',
                      style: AppText.label.copyWith(color: AppColors.textBody),
                    ),
                  ),
                ]),
              ),
              const SizedBox(height: 8),
              T('Numbers stay private. Chat closes 1 hour after delivery.',
                  textAlign: TextAlign.center, style: AppText.caption.copyWith(color: AppColors.textDisabled, fontSize: 11)),
              const SizedBox(height: 10),
              Center(child: _SystemChip(tr(context, 'Today'))),
              const SizedBox(height: 10),
              for (final m in _msgs) ...[
                if (m.system)
                  Center(child: _SystemChip(trn(context, 'You accepted the order · {t}', {'t': m.time})))
                else
                  _Bubble(m),
                const SizedBox(height: 10),
              ],
            ],
          ),
        ),
        Container(
          decoration: BoxDecoration(color: AppColors.bgCanvas, border: Border(top: BorderSide(color: AppColors.borderDefault))),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final q in _quick)
                    Material(
                      color: AppColors.actionPrimarySubtle,
                      shape: StadiumBorder(side: BorderSide(color: AppColors.textLink)),
                      child: InkWell(
                        customBorder: const StadiumBorder(),
                        onTap: () => _send(_quickText(q, o)),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          child: T(q, style: AppText.caption.copyWith(color: AppColors.textLink, fontWeight: FontWeight.w600)),
                        ),
                      ),
                    ),
                ]),
                const SizedBox(height: 10),
                Row(children: [
                  Expanded(
                    child: TextField(
                      controller: _input,
                      textInputAction: TextInputAction.send,
                      onSubmitted: _send,
                      style: AppText.bodyLarge.copyWith(color: AppColors.textPrimary),
                      decoration: InputDecoration(
                        hintText: trn(context, 'Message {name}…', {'name': firstName(o.customer)}),
                        fillColor: AppColors.bgSubtle,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide(color: AppColors.borderDefault)),
                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide(color: AppColors.borderDefault)),
                        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide(color: AppColors.textLink, width: 1.5)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Tooltip(
                    message: tr(context, 'Send'),
                    child: Material(
                      color: AppColors.actionPrimary,
                      shape: const CircleBorder(),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () => _send(_input.text),
                        child: const SizedBox(width: 46, height: 46, child: Icon(Icons.send_rounded, size: 20, color: Colors.white)),
                      ),
                    ),
                  ),
                ]),
              ]),
            ),
          ),
        ),
      ]),
    );
  }
}

class _SystemChip extends StatelessWidget {
  const _SystemChip(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(color: AppColors.bgCanvas, borderRadius: BorderRadius.circular(999)),
        child: Text(text, style: AppText.caption.copyWith(fontSize: 11)),
      );
}

class _Bubble extends StatelessWidget {
  const _Bubble(this.m);
  final _Msg m;

  @override
  Widget build(BuildContext context) {
    final fg = m.mine ? Colors.white : AppColors.textPrimary;
    return Align(
      alignment: m.mine ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.72),
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
          decoration: BoxDecoration(
            color: m.mine ? AppColors.actionPrimary : AppColors.bgCanvas,
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(16),
              topRight: const Radius.circular(16),
              bottomLeft: Radius.circular(m.mine ? 16 : 4),
              bottomRight: Radius.circular(m.mine ? 4 : 16),
            ),
            border: m.mine ? null : Border.all(color: AppColors.borderDefault),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(m.text, style: AppText.bodyLarge.copyWith(color: fg)),
            const SizedBox(height: 4),
            Text(
              m.mine && m.seen ? trn(context, '{t} · Seen', {'t': m.time}) : m.time,
              style: AppText.caption.copyWith(fontSize: 11, color: m.mine ? Colors.white.withValues(alpha: 0.8) : AppColors.textDisabled),
            ),
          ]),
        ),
      ),
    );
  }
}

/// MO6 · Calling customer (masked number via Red Ant).
class CallingScreen extends StatefulWidget {
  const CallingScreen({super.key, required this.orderId});
  final String orderId;

  @override
  State<CallingScreen> createState() => _CallingScreenState();
}

class _CallingScreenState extends State<CallingScreen> {
  late final Timer _timer;
  int _secs = 0;
  bool _mute = false, _speaker = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => setState(() => _secs++));
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  String get _clock => '${(_secs ~/ 60).toString().padLeft(2, '0')}:${(_secs % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final o = MerchantStore.instance.order(widget.orderId);
    final name = o?.customer ?? '';
    final digits = (o?.phone ?? '').replaceAll(RegExp(r'\D'), '');
    final last3 = digits.length >= 3 ? digits.substring(digits.length - 3) : digits;
    final connected = _secs >= 6;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.bgInverse,
        // The call screen is always dark (keeps its colours in dark mode).
        body: DarkExempt(child: Container(
          width: double.infinity,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [AppColors.bgInverse, Color(0xFF3A1418), Color(0xFF5B1A1E)],
            ),
          ),
          child: SafeArea(
            child: Column(children: [
              const SizedBox(height: 36),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(999)),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.shield_outlined, size: 13, color: Colors.white),
                  const SizedBox(width: 6),
                  T('Calling via Red Ant · number hidden', style: AppText.caption.copyWith(color: Colors.white, fontSize: 11)),
                ]),
              ),
              const SizedBox(height: 24),
              Container(
                width: 108,
                height: 108,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white.withValues(alpha: 0.25), width: 4),
                ),
                child: Text(o?.initials ?? '', style: AppText.display.copyWith(color: Colors.white)),
              ),
              const SizedBox(height: 16),
              Text(name, style: AppText.h1.copyWith(color: Colors.white)),
              const SizedBox(height: 8),
              Text(trn(context, 'Customer · Order {id}', {'id': widget.orderId}), style: AppText.label.copyWith(color: AppColors.slate400, fontWeight: FontWeight.w400)),
              const SizedBox(height: 8),
              Text(
                connected ? trn(context, 'On call {t}', {'t': _clock}) : trn(context, 'Calling… {t}', {'t': _clock}),
                style: AppText.title.copyWith(color: AppColors.green400),
              ),
              const SizedBox(height: 8),
              Text('+855 •• ••• $last3', style: AppText.caption.copyWith(color: AppColors.slate400)),
              const Spacer(),
              Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                _CallAction(icon: _mute ? Icons.mic_off_rounded : Icons.mic_none_rounded, label: 'Mute', on: _mute, onTap: () => setState(() => _mute = !_mute)),
                _CallAction(icon: Icons.volume_up_outlined, label: 'Speaker', on: _speaker, onTap: () => setState(() => _speaker = !_speaker)),
                _CallAction(
                  icon: Icons.chat_bubble_outline_rounded,
                  label: 'Message',
                  onTap: () => Navigator.of(context).pushReplacement(MaterialPageRoute<void>(builder: (_) => CustomerChatScreen(orderId: widget.orderId))),
                ),
              ]),
              const SizedBox(height: 28),
              Material(
                color: AppColors.actionPrimary,
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => Navigator.of(context).maybePop(),
                  child: const SizedBox(width: 72, height: 72, child: Icon(Icons.call_end_rounded, size: 30, color: Colors.white)),
                ),
              ),
              const SizedBox(height: 8),
              T('End call', style: AppText.caption.copyWith(color: Colors.white)),
              const SizedBox(height: 32),
            ]),
          ),
        )),
      ),
    );
  }
}

class _CallAction extends StatelessWidget {
  const _CallAction({required this.icon, required this.label, required this.onTap, this.on = false});
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool on;

  @override
  Widget build(BuildContext context) => Column(children: [
        Material(
          color: on ? Colors.white : Colors.white.withValues(alpha: 0.14),
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox(width: 64, height: 64, child: Icon(icon, size: 24, color: on ? AppColors.bgInverse : Colors.white)),
          ),
        ),
        const SizedBox(height: 8),
        T(label, style: AppText.caption.copyWith(color: Colors.white)),
      ]);
}
