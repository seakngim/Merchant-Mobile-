import 'package:flutter/material.dart';

import '../../core/i18n/tr.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/skeleton.dart';
import 'profile_state.dart';
import 'profile_widgets.dart';
import 'staff_invite.dart';

/// ST1 · Merchant — Staff & roles (+ ST2 invite sheet, ST1b invited state).
class StaffScreen extends StatelessWidget {
  const StaffScreen({super.key});

  static const _perms = <(String, bool, bool, bool)>[
    ('Accept & prepare orders', true, true, true),
    ('Edit menu & stock', true, true, false),
    ('Promotions', true, true, false),
    ('Reports & payouts', true, false, false),
    ('Bank account & staff', true, false, false),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgMuted,
      appBar: const MerchantBar('Staff & roles'),
      body: LoadingGate(
        id: 'staff',
        skeleton: const SectionsSkeleton(groups: [4, 2]),
        child: ListenableBuilder(
        listenable: ProfileState.instance,
        builder: (context, _) {
          final staff = ProfileState.instance.staff;
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
            children: [
              const InfoNote('Give your team their own login. They only see what their role allows.', icon: Icons.verified_user_outlined),
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.only(left: 2),
                child: Text('${tr(context, 'Team').toUpperCase()} · ${staff.length}',
                    style: AppText.overline.copyWith(color: AppColors.textDisabled, letterSpacing: 0.6)),
              ),
              const SizedBox(height: 12),
              GroupCard(children: [for (final m in staff) _MemberRow(m)]),
              const SizedBox(height: 12),
              const GroupLabel('What each role can do'),
              const SizedBox(height: 12),
              GroupCard(children: [
                Container(
                  color: AppColors.bgSubtle,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  child: Row(children: [
                    Expanded(child: _head(context, 'Permission', left: true)),
                    for (final r in const ['Owner', 'Manager', 'Staff']) SizedBox(width: 60, child: _head(context, r)),
                  ]),
                ),
                for (final p in _perms)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    child: Row(children: [
                      Expanded(child: Text(tr(context, p.$1), style: AppText.caption.copyWith(color: AppColors.textBody))),
                      for (final on in [p.$2, p.$3, p.$4])
                        SizedBox(
                          width: 60,
                          child: Center(
                            child: on
                                ? Icon(Icons.check_circle_outline_rounded, size: 17, color: AppColors.success)
                                : Text('—', style: AppText.label.copyWith(fontWeight: FontWeight.w500, color: AppColors.textDisabled)),
                          ),
                        ),
                    ]),
                  ),
              ]),
              const SizedBox(height: 14),
              AppButton(label: '+ Invite staff', onPressed: () => showInviteStaffSheet(context)),
            ],
          );
        },
      ),
      ),
    );
  }

  Widget _head(BuildContext context, String t, {bool left = false}) => Text(
        tr(context, t),
        textAlign: left ? TextAlign.start : TextAlign.center,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppText.caption.copyWith(fontSize: 11, fontWeight: FontWeight.w700),
      );
}

class _MemberRow extends StatelessWidget {
  const _MemberRow(this.m);
  final StaffMember m;

  @override
  Widget build(BuildContext context) {
    final (Color fg, Color bg) = m.invited
        ? (AppColors.textSecondary, AppColors.bgMuted)
        : switch (m.role) {
            StaffRole.owner => (AppColors.info, AppColors.infoBg),
            StaffRole.manager => (AppColors.success, AppColors.successBg),
            StaffRole.staff => (AppColors.warning, AppColors.warningBg),
          };
    final (Color pfg, Color pbg, String pill) = m.invited
        ? (AppColors.warning, Colors.transparent, 'INVITED')
        : switch (m.role) {
            StaffRole.owner => (AppColors.actionPrimary, AppColors.actionPrimarySubtle, m.role.label),
            StaffRole.manager => (AppColors.info, AppColors.infoBg, m.role.label),
            StaffRole.staff => (AppColors.textSecondary, AppColors.bgSubtle, m.role.label),
          };
    final sub = m.invited
        ? (m.expired
            ? trn(context, 'Invited as {r} · invite expired', {'r': tr(context, m.role.name1)})
            : m.daysLeft == 1
                ? trn(context, 'Invited as {r} · expires in 1 day', {'r': tr(context, m.role.name1)})
                : trn(context, 'Invited as {r} · expires in {n} days', {'r': tr(context, m.role.name1), 'n': m.daysLeft}))
        : m.role == StaffRole.owner
            ? tr(context, m.sub)
            : _localizeSub(context, m.sub);
    return Material(
      color: m.invited ? AppColors.warningBg : AppColors.bgCanvas,
      child: InkWell(
        onTap: () => m.invited ? showPendingInviteSheet(context, m) : _memberSheet(context, m),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(children: [
            InitialsAvatar(m.initials, size: 40, fg: fg, bg: m.invited ? AppColors.bgCanvas : bg),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(m.name, style: AppText.bodyLarge.copyWith(fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                Text(sub, style: AppText.caption.copyWith(fontWeight: FontWeight.w400)),
              ]),
            ),
            Pill(pill, fg: pfg, bg: pbg, radius: 6),
          ]),
        ),
      ),
    );
  }

  /// "+855 12 880 214 · active now" → translate the status part only.
  static String _localizeSub(BuildContext context, String sub) {
    final i = sub.lastIndexOf(' · ');
    if (i < 0) return tr(context, sub);
    return '${sub.substring(0, i)} · ${tr(context, sub.substring(i + 3))}';
  }
}

Future<void> _memberSheet(BuildContext context, StaffMember m) async {
  if (m.role == StaffRole.owner) {
    showToast(context, 'You are the store owner', icon: Icons.info_outline_rounded);
    return;
  }
  final remove = await showCardSheet<bool>(
    context,
    builder: (ctx) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SheetTitleRow(m.name, subtitle: m.role.name1, icon: Icons.person_outline_rounded),
      const SizedBox(height: 18),
      AppButton(
        label: 'Remove from team',
        type: ButtonType.destructive,
        onPressed: () => Navigator.pop(ctx, true),
      ),
      const SizedBox(height: 8),
      const SheetTextButton('Close'),
    ]),
  );
  if (remove == true && context.mounted) {
    final ps = ProfileState.instance;
    ps.staff.remove(m);
    ps.touch();
    showToast(context, trn(context, '{n} removed from your team', {'n': m.name}), icon: Icons.delete_outline_rounded);
  }
}

/// ST2 · Invite staff sheet (card). Fields always open empty.
Future<void> showInviteStaffSheet(BuildContext context) async {
  final invited = await showCardSheet<StaffMember>(context, scroll: true, builder: (_) => const _InviteSheet());
  if (invited != null && context.mounted) {
    final ps = ProfileState.instance;
    ps.staff.add(invited);
    ps.touch();
    showToast(context, trn(context, 'Invite sent to {n} by SMS', {'n': invited.name.split(' ').first}));
  }
}

class _InviteSheet extends StatefulWidget {
  const _InviteSheet();

  @override
  State<_InviteSheet> createState() => _InviteSheetState();
}

class _InviteSheetState extends State<_InviteSheet> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  StaffRole _role = StaffRole.staff;
  String? _phoneError;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  bool get _ready => _name.text.trim().isNotEmpty && _phone.text.trim().isNotEmpty;

  void _send() {
    final digits = _phone.text.replaceAll(RegExp(r'\D'), '');
    if (digits.length < 8 || digits.length > 10) {
      setState(() => _phoneError = 'Enter a valid Cambodian mobile number');
      return;
    }
    final name = _name.text.trim();
    final parts = name.split(RegExp(r'\s+'));
    final initials = (parts.first[0] + (parts.length > 1 ? parts.last[0] : '')).toUpperCase();
    Navigator.pop(
      context,
      StaffMember(
        name: name,
        initials: initials,
        sub: '+855 ${_phone.text.trim()}',
        phone: '+855 ${_phone.text.trim()}',
        role: _role,
        invited: true,
        code: StaffInvites.newCode(),
        expiresAt: StaffInvites.newExpiry(),
        branch: StaffInvites.branchLabel(context),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const SheetTitleRow('Invite staff', subtitle: 'They get an SMS link to set up their login.', icon: Icons.person_outline_rounded),
        const SizedBox(height: 16),
        AppTextField(
          label: 'Name',
          controller: _name,
          hint: 'Full name',
          icon: Icons.person_outline_rounded,
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 14),
        AppTextField(
          label: 'Phone number',
          controller: _phone,
          hint: '12 345 678',
          prefixText: '+855 ⌄  ',
          keyboard: TextInputType.phone,
          error: _phoneError,
          onChanged: (_) => setState(() => _phoneError = null),
        ),
        const SizedBox(height: 14),
        GroupLabel('Role', color: AppColors.textSecondary),
        const SizedBox(height: 10),
        OptionTile(
          label: 'Staff',
          sub: 'Accept and prepare orders only',
          selected: _role == StaffRole.staff,
          onTap: () => setState(() => _role = StaffRole.staff),
        ),
        OptionTile(
          label: 'Manager',
          sub: 'Also menu, stock and promotions',
          selected: _role == StaffRole.manager,
          onTap: () => setState(() => _role = StaffRole.manager),
        ),
        const SizedBox(height: 8),
        AppButton(label: 'Send invite', onPressed: _ready ? _send : null),
        const SizedBox(height: 8),
        const SheetTextButton('Cancel'),
      ]);
}
