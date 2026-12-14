import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/i18n/tr.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/common.dart';
import 'profile_widgets.dart';
import '../../data/merchant_account.dart';

/// CS1 · Merchant — Contact merchant support.
class ContactSupportScreen extends StatelessWidget {
  const ContactSupportScreen({super.key});

  void _chat(BuildContext context) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => const SupportChatScreen()));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgMuted,
      appBar: const MerchantBar('Contact support'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
        children: [
          AppCard(
            padding: const EdgeInsets.all(16),
            child: Row(children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(color: AppColors.successBg, shape: BoxShape.circle),
                child: Icon(Icons.headset_mic_outlined, size: 24, color: AppColors.success),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  T('We’re here 24/7', style: AppText.h3),
                  const SizedBox(height: 2),
                  Row(children: [
                    Container(width: 7, height: 7, decoration: BoxDecoration(color: AppColors.success, shape: BoxShape.circle)),
                    const SizedBox(width: 5),
                    Flexible(
                      child: T('5 agents online · avg reply 3 min',
                          style: AppText.caption.copyWith(fontWeight: FontWeight.w600, color: AppColors.success)),
                    ),
                  ]),
                ]),
              ),
            ]),
          ),
          const SizedBox(height: 14),
          const GroupLabel('Get in touch'),
          const SizedBox(height: 12),
          GroupCard(children: [
            MenuRow(icon: Icons.chat_bubble_outline_rounded, label: 'Live chat', sub: 'Fastest · usually under 3 min', value: 'Start', onTap: () => _chat(context)),
            MenuRow(
              icon: Icons.phone_outlined,
              label: 'Call merchant hotline',
              sub: '023 999 888 · Khmer & English',
              onTap: () => showToast(context, 'Calling 023 999 888…', icon: Icons.phone_outlined),
            ),
            MenuRow(
              icon: Icons.near_me_outlined,
              label: 'Telegram',
              sub: '@RedAntMerchant',
              onTap: () => showToast(context, 'Opening Telegram…', icon: Icons.near_me_outlined),
            ),
            MenuRow(
              icon: Icons.mail_outline_rounded,
              label: 'Email',
              sub: 'merchant@redant.com.kh · reply in 24h',
              onTap: () => showToast(context, 'Opening your email app…', icon: Icons.mail_outline_rounded),
            ),
          ]),
          const SizedBox(height: 14),
          const GroupLabel('Your tickets'),
          const SizedBox(height: 12),
          GroupCard(children: [
            _Ticket(id: '#SUP-20931', title: 'Rider is late or not here · #RA-48231', solved: false, onTap: () => _chat(context)),
            _Ticket(id: '#SUP-20874', title: 'Payout date question', solved: true, onTap: () => _chat(context)),
          ]),
          const SizedBox(height: 14),
          InfoNote(
            'Safety emergency with a rider or customer? Call 117 first, then tell us.',
            icon: Icons.warning_amber_rounded,
            fg: AppColors.danger,
            bg: AppColors.dangerBg,
          ),
          const SizedBox(height: 14),
          AppButton(label: 'Start live chat', onPressed: () => _chat(context)),
        ],
      ),
    );
  }
}

class _Ticket extends StatelessWidget {
  const _Ticket({required this.id, required this.title, required this.solved, required this.onTap});
  final String id, title;
  final bool solved;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    // "Rider is late or not here · #RA-48231" → translate the text, keep the order number.
    final i = title.indexOf(' · #');
    final text = i < 0 ? tr(context, title) : '${tr(context, title.substring(0, i))}${title.substring(i)}';
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(id, style: mono(14, weight: FontWeight.w700)),
              Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.caption.copyWith(fontWeight: FontWeight.w400)),
            ]),
          ),
          const SizedBox(width: 8),
          solved ? Pill.success('SOLVED') : Pill.warning('IN REVIEW'),
          const SizedBox(width: 6),
          Icon(Icons.chevron_right_rounded, size: 18, color: AppColors.textDisabled),
        ]),
      ),
    );
  }
}

class _Msg {
  _Msg(this.text, {required this.mine, required this.time, this.translate = false, this.args = const {}});
  final String text, time;

  /// {placeholders} filled after translating.
  final Map<String, Object> args;
  final bool mine;

  /// Agent lines are English keys and get translated at display.
  final bool translate;
}

/// CS2 · Merchant — Support chat (mock agent "Srey").
class SupportChatScreen extends StatefulWidget {
  const SupportChatScreen({super.key});

  @override
  State<SupportChatScreen> createState() => _SupportChatScreenState();
}

class _SupportChatScreenState extends State<SupportChatScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final _msgs = <_Msg>[
    _Msg('Hi {name}! I’m Srey from Red Ant. How can I help your store today?', mine: false, time: '10:14', translate: true,
        args: {'name': Accounts.current.storeShort}),
  ];
  bool _typing = false;
  Timer? _reply;
  int _minute = 15;

  static const _quick = ['Payout question', 'Order problem', 'Menu help', 'Account & login'];

  @override
  void dispose() {
    _reply?.cancel();
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  String _now() => '10:${(_minute++).clamp(15, 59).toString().padLeft(2, '0')}';

  void _send(String text) {
    final t = text.trim();
    if (t.isEmpty) return;
    setState(() {
      _msgs.add(_Msg(t, mine: true, time: _now()));
      _typing = true;
    });
    _input.clear();
    _toBottom();
    _reply?.cancel();
    _reply = Timer(const Duration(milliseconds: 1600), () {
      if (!mounted) return;
      setState(() {
        _typing = false;
        _msgs.add(_Msg('Thanks! I’m checking this for your store now — one moment please.', mine: false, time: _now(), translate: true));
      });
      _toBottom();
    });
  }

  void _toBottom() => WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scroll.hasClients) {
          _scroll.animateTo(_scroll.position.maxScrollExtent, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
        }
      });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgMuted,
      appBar: const MerchantBar('Red Ant Support'),
      body: Column(children: [
        Expanded(
          child: ListView(
            controller: _scroll,
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(color: AppColors.infoBg, borderRadius: BorderRadius.circular(12)),
                child: Row(children: [
                  InitialsAvatar('SR', size: 32, bg: AppColors.info, fg: Colors.white),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Srey · ${tr(context, 'Merchant support')}', style: AppText.bodyStrong.copyWith(fontWeight: FontWeight.w700)),
                      Row(children: [
                        Container(width: 7, height: 7, decoration: BoxDecoration(color: AppColors.success, shape: BoxShape.circle)),
                        const SizedBox(width: 5),
                        Flexible(child: T('Online · replies in ~3 min', style: AppText.caption.copyWith(color: AppColors.success))),
                      ]),
                    ]),
                  ),
                ]),
              ),
              const SizedBox(height: 10),
              Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: AppColors.bgSubtle, borderRadius: BorderRadius.circular(8)),
                  child: Text(trn(context, 'Today · Chat started {t}', {'t': '10:14'}), style: AppText.caption.copyWith(fontSize: 11)),
                ),
              ),
              const SizedBox(height: 10),
              for (final m in _msgs) _Bubble(m),
              if (_typing)
                Align(
                  alignment: Alignment.centerLeft,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: T('Srey is typing…', style: AppText.caption.copyWith(fontStyle: FontStyle.italic)),
                  ),
                ),
            ],
          ),
        ),
        Container(
          decoration: BoxDecoration(color: AppColors.bgCanvas, border: Border(top: BorderSide(color: AppColors.borderDefault))),
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          child: SafeArea(
            top: false,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final q in _quick)
                  Material(
                    color: AppColors.bgCanvas,
                    shape: StadiumBorder(side: BorderSide(color: AppColors.textLink)),
                    child: InkWell(
                      customBorder: const StadiumBorder(),
                      onTap: () => _send(tr(context, q)),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                        child: T(q, style: AppText.caption.copyWith(fontWeight: FontWeight.w600, color: AppColors.textLink)),
                      ),
                    ),
                  ),
              ]),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(
                  child: TextField(
                    controller: _input,
                    onSubmitted: _send,
                    textInputAction: TextInputAction.send,
                    style: AppText.body.copyWith(color: AppColors.textPrimary),
                    decoration: InputDecoration(
                      hintText: tr(context, 'Message support…'),
                      isDense: true,
                      filled: true,
                      fillColor: AppColors.bgSubtle,
                      prefixIcon: IconButton(
                        tooltip: tr(context, 'Attach photo'),
                        icon: Icon(Icons.image_outlined, size: 18, color: AppColors.textSecondary),
                        onPressed: () => showToast(context, 'Photo attachments are coming soon', icon: Icons.info_outline_rounded),
                      ),
                      contentPadding: const EdgeInsets.symmetric(vertical: 12),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(22), borderSide: BorderSide(color: AppColors.borderDefault)),
                      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(22), borderSide: BorderSide(color: AppColors.borderDefault)),
                      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(22), borderSide: BorderSide(color: AppColors.textLink)),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Material(
                  color: AppColors.actionPrimary,
                  shape: const CircleBorder(),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () => _send(_input.text),
                    child: Tooltip(
                      message: tr(context, 'Send'),
                      child: const SizedBox(width: 44, height: 44, child: Icon(Icons.send_rounded, size: 20, color: Colors.white)),
                    ),
                  ),
                ),
              ]),
            ]),
          ),
        ),
      ]),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble(this.m);
  final _Msg m;

  @override
  Widget build(BuildContext context) => Align(
        alignment: m.mine ? Alignment.centerRight : Alignment.centerLeft,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.72),
          child: Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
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
              Text(m.translate ? trn(context, m.text, m.args) : m.text,
                  style: AppText.bodyLarge.copyWith(color: m.mine ? Colors.white : AppColors.textPrimary)),
              const SizedBox(height: 4),
              Text(m.time, style: AppText.caption.copyWith(fontSize: 11, color: m.mine ? Colors.white70 : AppColors.textDisabled)),
            ]),
          ),
        ),
      );
}
