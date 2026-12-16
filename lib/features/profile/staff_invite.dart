import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/i18n/tr.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/theme/icon_tones.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/common.dart';
import '../../data/app_settings.dart';
import '../../data/branch_store.dart';
import '../../data/merchant_account.dart';
import '../shell/merchant_shell.dart';
import '../store/store_logo.dart';
import 'profile_state.dart';
import 'profile_widgets.dart';
import '../../core/utils/responsive.dart';

// ════════════════════════════════════════════════════════════════════
// Staff invite — owner side and invitee side (front-end only, in memory).
//
// Owner (Staff & roles):
//   ST3  showPendingInviteSheet — Resend · Copy link / code · Change role ·
//        Revoke (destructive, confirmed)
//   ST3r Change role sheet · ST3x Revoke confirm
// Invitee:
//   SI-code InviteCodeScreen (from Sign in › "Join a team")
//   SI0 / SI0r InviteSignInScreen — sign in or create a login with the
//        invited phone, then resume the invite
//   SI1 AcceptStaffInviteScreen — store, branch, role, permissions, expiry ·
//        Accept & join (#C2410C / #FFFFFF) · Decline (outlined)
//   SI2 joined → Orders (role enforced via RoleAccess) · SI2x declined
// Brand from Theme.of(context).colorScheme; surfaces from AppColors (Light /
// Dark tokens).
// ════════════════════════════════════════════════════════════════════

/// Days an invite stays valid (new invite / resend).
const kInviteDays = 7;

/// Demo invite code (Figma SI1): Vanna Nhem, Staff, Hera Co. Bakery.
const kDemoInviteCode = '7K2-M9Q';

abstract final class StaffInvites {
  static final _rnd = math.Random();
  static const _chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789'; // no 0/O/1/I

  static String newCode() {
    String part() => List.generate(3, (_) => _chars[_rnd.nextInt(_chars.length)]).join();
    return '${part()}-${part()}';
  }

  static DateTime newExpiry() => DateTime.now().add(const Duration(days: kInviteDays));

  /// Branch label for a new invite ("BKK1 · Main branch"), null with one branch.
  static String? branchLabel(BuildContext context) {
    final b = BranchStore.instance;
    if (b.branches.length < 2) return null;
    final a = b.active;
    return a.isMainBranch ? '${a.name} · ${tr(context, 'Main branch')}' : a.name;
  }

  static String normalize(String code) {
    final c = code.trim().toUpperCase();
    final i = c.lastIndexOf('/');
    final tail = (i >= 0 ? c.substring(i + 1) : c).replaceAll(RegExp(r'[^A-Z0-9]'), '');
    return tail.length == 6 ? '${tail.substring(0, 3)}-${tail.substring(3)}' : tail;
  }

  /// Pending invite for [code] (a code or a full link) in the store's team.
  /// The demo code creates Vanna's invite if it isn't there yet.
  static StaffMember? find(String code) {
    final c = normalize(code);
    final ps = ProfileState.instance;
    for (final m in ps.staff) {
      if (m.invited && m.code == c) return m;
    }
    if (c == kDemoInviteCode) {
      final m = StaffMember(
        name: 'Vanna Nhem',
        initials: 'VN',
        sub: '+855 96 552 318',
        phone: '+855 96 552 318',
        role: StaffRole.staff,
        invited: true,
        code: kDemoInviteCode,
        expiresAt: DateTime.now().add(const Duration(days: 2)),
        branch: BranchStore.instance.main.isMainBranch ? '${BranchStore.instance.main.name} · Main branch' : null,
      );
      ps.staff.add(m);
      ps.touch();
      return m;
    }
    return null;
  }

  /// "in 2 days · Sat 12 Dec 2026, 23:59".
  static String expiryLine(BuildContext context, StaffMember m) {
    final e = m.expiresAt;
    if (e == null) return '';
    final d = '${tr(context, kDaysShort[e.weekday - 1])} ${e.day} ${tr(context, kMonthsShort[e.month - 1])} ${e.year}, '
        '${e.hour.toString().padLeft(2, '0')}:${e.minute.toString().padLeft(2, '0')}';
    final n = m.daysLeft;
    return '${n == 1 ? tr(context, 'in 1 day') : trn(context, 'in {n} days', {'n': n})} · $d';
  }
}

// ── ST3 · Pending invite actions ─────────────────────────────────────

Future<void> showPendingInviteSheet(BuildContext context, StaffMember m) async {
  final action = await showCardSheet<String>(
    context,
    builder: (ctx) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SheetTitleRow(
        m.name,
        subtitle: m.expired
            ? trn(ctx, 'Invited as {r} · invite expired', {'r': tr(ctx, m.role.name1)})
            : trn(ctx, 'Invited as {r} · expires {when}', {'r': tr(ctx, m.role.name1), 'when': StaffInvites.expiryLine(ctx, m)}),
        translateSubtitle: false,
        icon: Icons.mail_outline_rounded,
      ),
      const SizedBox(height: 16),
      GroupCard(children: [
        MenuRow(
          icon: Icons.send_outlined,
          label: 'Resend invite',
          sub: trn(ctx, 'New SMS to {p} · valid {n} days', {'p': m.phone ?? m.sub, 'n': kInviteDays}),
          iconFg: IconTone.blue.fg,
          iconBg: IconTone.blue.bg,
          onTap: () => Navigator.pop(ctx, 'resend'),
        ),
        MenuRow(
          icon: Icons.link_rounded,
          label: 'Copy invite link / code',
          sub: trn(ctx, 'Code {c}', {'c': m.code ?? '—'}),
          iconFg: IconTone.purple.fg,
          iconBg: IconTone.purple.bg,
          onTap: () => Navigator.pop(ctx, 'copy'),
        ),
        MenuRow(
          icon: Icons.manage_accounts_outlined,
          label: 'Change role',
          sub: trn(ctx, 'Now: {r}', {'r': tr(ctx, m.role.name1)}),
          iconFg: IconTone.amber.fg,
          iconBg: IconTone.amber.bg,
          onTap: () => Navigator.pop(ctx, 'role'),
        ),
        MenuRow(
          icon: Icons.person_remove_outlined,
          label: 'Revoke invite',
          sub: 'The link and code stop working',
          danger: true,
          iconFg: AppColors.danger,
          iconBg: AppColors.dangerBg,
          onTap: () => Navigator.pop(ctx, 'revoke'),
        ),
      ]),
      const SizedBox(height: 10),
      // Front-end demo: see the invitee's side, or let them accept.
      TextButton.icon(
        onPressed: () => Navigator.pop(ctx, 'preview'),
        icon: Icon(Icons.visibility_outlined, size: 16, color: AppColors.textSecondary),
        label: T('Preview what they see', style: AppText.caption.copyWith(fontWeight: FontWeight.w600, color: AppColors.textSecondary)),
      ),
      const SizedBox(height: 4),
      AppButton(type: ButtonType.ghost, label: 'Cancel', onPressed: () => Navigator.pop(ctx)),
    ]),
  );
  if (!context.mounted || action == null) return;
  final ps = ProfileState.instance;
  switch (action) {
    case 'resend':
      m
        ..expiresAt = StaffInvites.newExpiry()
        ..code ??= StaffInvites.newCode();
      ps.touch();
      showToast(context, trn(context, 'Invite resent to {n} · valid {d} days', {'n': m.name.split(' ').first, 'd': kInviteDays}),
          icon: Icons.send_rounded);
    case 'copy':
      m.code ??= StaffInvites.newCode();
      await Clipboard.setData(ClipboardData(text: '${m.inviteLink}\n${tr(context, 'Code')}: ${m.code}'));
      if (context.mounted) showToast(context, trn(context, 'Invite link copied · code {c}', {'c': m.code!}), icon: Icons.link_rounded);
    case 'role':
      final r = await _changeRoleSheet(context, m);
      if (r != null && r != m.role && context.mounted) {
        m.role = r;
        ps.touch();
        showToast(context, trn(context, '{n} will join as {r}', {'n': m.name.split(' ').first, 'r': tr(context, r.name1)}));
      }
    case 'revoke':
      final ok = await _revokeSheet(context, m);
      if (ok == true && context.mounted) {
        ps.staff.remove(m);
        ps.touch();
        showToast(context, trn(context, 'Invite to {n} revoked', {'n': m.name}), icon: Icons.person_remove_outlined);
      }
    case 'preview':
      await Navigator.push(context, MaterialPageRoute(builder: (_) => AcceptStaffInviteScreen(invite: m, preview: true)));
  }
}

Future<StaffRole?> _changeRoleSheet(BuildContext context, StaffMember m) => showCardSheet<StaffRole>(
      context,
      builder: (ctx) {
        var role = m.role;
        return StatefulBuilder(
          builder: (ctx, set) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            SheetTitleRow('Change role',
                subtitle: trn(ctx, '{n} hasn’t joined yet. They’ll join with the role you pick.', {'n': m.name.split(' ').first}),
                translateSubtitle: false,
                icon: Icons.manage_accounts_outlined),
            const SizedBox(height: 16),
            OptionTile(
              label: 'Staff',
              sub: 'Accept and prepare orders only',
              selected: role == StaffRole.staff,
              onTap: () => set(() => role = StaffRole.staff),
            ),
            OptionTile(
              label: 'Manager',
              sub: 'Also menu, stock and promotions',
              selected: role == StaffRole.manager,
              onTap: () => set(() => role = StaffRole.manager),
            ),
            const SizedBox(height: 8),
            AppButton(label: 'Save role', onPressed: () => Navigator.pop(ctx, role)),
            const SizedBox(height: 10),
            AppButton(type: ButtonType.ghost, label: 'Cancel', onPressed: () => Navigator.pop(ctx)),
          ]),
        );
      },
    );

/// Solid red in both modes (#DC2626, white label 4.8:1).
const _dangerStrong = Color(0xFFDC2626);

Future<bool?> _revokeSheet(BuildContext context, StaffMember m) => showCardSheet<bool>(
      context,
      builder: (ctx) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SheetTitleRow('Revoke invite?',
            subtitle: trn(ctx, 'The link and code sent to {n} stop working right away. You can invite them again later.', {'n': m.name}),
            translateSubtitle: false,
            icon: Icons.person_remove_outlined),
        const SizedBox(height: 18),
        AppButton(label: 'Revoke invite', icon: Icons.person_remove_outlined, color: _dangerStrong, onPressed: () => Navigator.pop(ctx, true)),
        const SizedBox(height: 10),
        AppButton(type: ButtonType.ghost, label: 'Keep invite', onPressed: () => Navigator.pop(ctx, false)),
      ]),
    );

// ── Invitee: enter code ──────────────────────────────────────────────

/// Sign in › "Join a team with an invite". Paste the SMS link or the code.
class InviteCodeScreen extends StatefulWidget {
  const InviteCodeScreen({super.key});

  @override
  State<InviteCodeScreen> createState() => _InviteCodeScreenState();
}

class _InviteCodeScreenState extends State<InviteCodeScreen> {
  final _code = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  void _continue() {
    FocusScope.of(context).unfocus();
    final m = StaffInvites.find(_code.text);
    if (m == null) {
      setState(() => _error = 'We couldn’t find that invite · check the code in your SMS');
      return;
    }
    openStaffInvite(context, m);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.bgMuted,
        appBar: const MerchantBar('Join a team'),
        body: ListView(padding: const EdgeInsets.fromLTRB(16, 18, 16, 24), children: [
          T('Open your invite', style: AppText.h2),
          const SizedBox(height: 6),
          T('Paste the link from your SMS, or type the 6-character code.', style: AppText.body.copyWith(color: AppColors.textSecondary)),
          const SizedBox(height: 18),
          AppTextField(
            label: 'Invite link or code',
            controller: _code,
            hint: 'e.g. 7K2-M9Q',
            icon: Icons.link_rounded,
            error: _error,
            onChanged: (_) => setState(() => _error = null),
          ),
          const SizedBox(height: 12),
          InfoNote(trn(context, 'Demo: use code {c}', {'c': kDemoInviteCode}), translate: false),
          const SizedBox(height: 18),
          AppButton(label: 'Continue', onPressed: _code.text.trim().isEmpty ? null : _continue),
        ]),
      );
}

/// Opens an invite: signed in → Accept screen; signed out → sign in / create
/// a login first, then the Accept screen (the invite is resumed).
void openStaffInvite(BuildContext context, StaffMember m) {
  final signedIn = AppSettings.instance.sessionValid && MerchantShell.isActive;
  Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => signedIn ? AcceptStaffInviteScreen(invite: m) : InviteSignInScreen(invite: m)),
  );
}

// ── SI0 / SI0r · Sign in or create a login, then resume ──────────────

class InviteSignInScreen extends StatefulWidget {
  const InviteSignInScreen({super.key, required this.invite});
  final StaffMember invite;

  @override
  State<InviteSignInScreen> createState() => _InviteSignInScreenState();
}

class _InviteSignInScreenState extends State<InviteSignInScreen> {
  // Always empty when the screen opens — never pre-filled.
  final _phone = TextEditingController();
  final _password = TextEditingController();
  bool _create = false, _hide = true, _loading = false, _showErrors = false;

  @override
  void dispose() {
    _phone.dispose();
    _password.dispose();
    super.dispose();
  }

  String _digits(String s) {
    var d = s.replaceAll(RegExp(r'\D'), '');
    if (d.startsWith('855')) d = d.substring(3);
    if (d.startsWith('0')) d = d.substring(1);
    return d;
  }

  String? get _phoneErr {
    final d = _digits(_phone.text);
    if (d.length < 8 || d.length > 9) return 'Enter a valid Cambodian mobile number';
    final invited = _digits(widget.invite.phone ?? widget.invite.sub);
    if (invited.isNotEmpty && d != invited) return 'Use the phone number this invite was sent to';
    return null;
  }

  String? get _passwordErr {
    final p = _password.text;
    if (_create) {
      if (p.length < 8 || !RegExp(r'[A-Za-z]').hasMatch(p) || !RegExp(r'\d').hasMatch(p)) {
        return 'At least 8 characters with letters and numbers';
      }
    } else if (p.length < 6) {
      return 'Enter your password';
    }
    return null;
  }

  /// "+855 •• ••• 318".
  String get _maskedPhone {
    final d = _digits(widget.invite.phone ?? widget.invite.sub);
    if (d.length < 3) return '+855';
    return '+855 •• ••• ${d.substring(d.length - 3)}';
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (_phoneErr != null || _passwordErr != null) {
      setState(() => _showErrors = true);
      return;
    }
    setState(() => _loading = true);
    await Future<void>.delayed(const Duration(milliseconds: 900)); // mock auth
    if (!mounted) return;
    setState(() => _loading = false);
    // Resume the invite (replaces this screen).
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => AcceptStaffInviteScreen(invite: widget.invite, freshLogin: true)));
  }

  @override
  Widget build(BuildContext context) {
    String? err(String? e) => _showErrors ? e : null;
    return Scaffold(
      backgroundColor: AppColors.bgMuted,
      appBar: MerchantBar(_create ? 'Create your login' : 'Sign in to accept'),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 18, 16, 24), children: [
        _InviteSummaryCard(invite: widget.invite),
        const SizedBox(height: 16),
        T(_create ? 'Set up your login' : 'Sign in to continue', style: AppText.h3),
        const SizedBox(height: 4),
        Text(trn(context, 'Use the number your invite was sent to ({p}).', {'p': _maskedPhone}),
            style: AppText.body.copyWith(color: AppColors.textSecondary)),
        const SizedBox(height: 16),
        AppTextField(
          label: 'Phone number',
          controller: _phone,
          hint: '12 345 678',
          prefixText: '+855 ⌄  ',
          keyboard: TextInputType.phone,
          autofill: const [AutofillHints.telephoneNumber],
          error: err(_phoneErr),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 14),
        AppTextField(
          label: _create ? 'Create a password' : 'Password',
          controller: _password,
          hint: _create ? 'At least 8 characters' : 'Your password',
          icon: Icons.lock_outline_rounded,
          obscure: _hide,
          autofill: [_create ? AutofillHints.newPassword : AutofillHints.password],
          error: err(_passwordErr),
          helper: _create && !_showErrors ? 'Use letters and numbers' : null,
          onChanged: (_) => setState(() {}),
          suffix: IconButton(
            tooltip: tr(context, _hide ? 'Show password' : 'Hide password'),
            onPressed: () => setState(() => _hide = !_hide),
            icon: Icon(_hide ? Icons.visibility_outlined : Icons.visibility_off_outlined, size: 20, color: AppColors.textSecondary),
          ),
        ),
        const SizedBox(height: 18),
        AppButton(
          label: _create ? 'Create login & continue' : 'Sign in & continue',
          loading: _loading,
          onPressed: _loading ? null : _submit,
        ),
        const SizedBox(height: 12),
        Center(
          child: TextButton(
            onPressed: _loading
                ? null
                : () => setState(() {
                      _create = !_create;
                      _showErrors = false;
                      _password.clear();
                    }),
            child: T(_create ? 'Already have a login? Sign in' : 'New to Red Ant? Create your login',
                style: AppText.bodyStrong.copyWith(color: AppColors.textLink)),
          ),
        ),
      ]),
    );
  }
}

// ── SI1 · Accept & join ──────────────────────────────────────────────

class AcceptStaffInviteScreen extends StatefulWidget {
  const AcceptStaffInviteScreen({super.key, required this.invite, this.preview = false, this.freshLogin = false});
  final StaffMember invite;

  /// Owner previewing the invitee's screen: buttons don't change anything.
  final bool preview;

  /// Arrived here right after the invite sign-in (start a session on accept).
  final bool freshLogin;

  @override
  State<AcceptStaffInviteScreen> createState() => _AcceptStaffInviteScreenState();
}

class _AcceptStaffInviteScreenState extends State<AcceptStaffInviteScreen> {
  bool _busy = false;

  StaffMember get m => widget.invite;

  /// (permission, allowed for Staff, allowed for Manager, who can if not).
  static const _perms = <(IconData, String, bool, bool, String)>[
    (Icons.receipt_long_outlined, 'Accept & prepare orders', true, true, ''),
    (Icons.inventory_2_outlined, 'Edit menu & stock', false, true, 'Manager or owner'),
    (Icons.card_giftcard_rounded, 'Promotions', false, true, 'Manager or owner'),
    (Icons.trending_up_rounded, 'Reports & payouts', false, false, 'Owner only'),
    (Icons.account_balance_outlined, 'Bank account & staff', false, false, 'Owner only'),
  ];

  Future<void> _accept() async {
    if (widget.preview) {
      showToast(context, 'Preview only · nothing was changed', icon: Icons.visibility_outlined);
      return;
    }
    setState(() => _busy = true);
    await Future<void>.delayed(const Duration(milliseconds: 800)); // mock request
    if (!mounted) return;
    final ps = ProfileState.instance;
    // INVITED → STAFF / MANAGER.
    m
      ..invited = false
      ..sub = '${m.phone ?? m.sub} · joined just now'
      ..code = null
      ..expiresAt = null;
    ps
      ..currentRole = m.role
      ..memberName = m.name;
    ps.touch();
    AppSettings.instance.startSession(accountId: Accounts.current.id, remember: false);
    Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => StaffJoinedScreen(member: m)),
      (_) => false,
    );
  }

  Future<void> _decline() async {
    final ok = await showCardSheet<bool>(
      context,
      builder: (ctx) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SheetTitleRow('Decline this invite?',
            subtitle: trn(ctx, 'You won’t join {s}. Ask the owner to invite you again if you change your mind.', {'s': Accounts.current.storeName}),
            translateSubtitle: false,
            icon: Icons.close_rounded),
        const SizedBox(height: 18),
        AppButton(label: 'Decline invite', color: _dangerStrong, onPressed: () => Navigator.pop(ctx, true)),
        const SizedBox(height: 10),
        AppButton(type: ButtonType.ghost, label: 'Go back', onPressed: () => Navigator.pop(ctx, false)),
      ]),
    );
    if (ok != true || !mounted) return;
    if (widget.preview) {
      showToast(context, 'Preview only · nothing was changed', icon: Icons.visibility_outlined);
      return;
    }
    final ps = ProfileState.instance;
    ps.staff.remove(m);
    ps.touch();
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const _InviteDeclinedScreen()));
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final expired = m.expired;
    final isManager = m.role == StaffRole.manager;
    return Scaffold(
      backgroundColor: AppColors.bgMuted,
      appBar: MerchantBar(widget.preview ? 'Invite preview' : 'Team invite'),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 24), children: [
        if (widget.preview) ...[
          const InfoNote('This is what your invitee sees. Buttons here don’t change anything.', icon: Icons.visibility_outlined),
          const SizedBox(height: 12),
        ],
        _InviteSummaryCard(invite: m),
        const SizedBox(height: 12),
        GroupCard(children: [
          if (m.branch != null)
            _Detail(tone: IconTone.sky, icon: Icons.location_on_outlined, label: 'Branch', value: m.branch!),
          _Detail(
            tone: IconTone.terracotta,
            icon: Icons.badge_outlined,
            label: 'Your role',
            value: tr(context, m.role.name1),
            trailing: Pill(m.role.label, fg: AppColors.textLink, bg: AppColors.actionPrimarySubtle, radius: 6),
          ),
          _Detail(
            tone: expired ? const IconTone(Color(0xFFDC2626), Color(0xFFF87171)) : IconTone.amber,
            icon: Icons.schedule_rounded,
            label: expired ? 'Invite expired' : 'Expires',
            value: expired ? tr(context, 'Ask the owner to resend it') : StaffInvites.expiryLine(context, m),
          ),
        ]),
        const SizedBox(height: 16),
        GroupLabel(isManager ? 'As a manager you can' : 'As staff you can'),
        const SizedBox(height: 10),
        GroupCard(children: [
          for (final (icon, label, staff, manager, who) in _perms)
            Builder(builder: (context) {
              final ok = isManager ? manager : staff;
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                child: Row(children: [
                  Icon(icon, size: 18, color: ok ? AppColors.textBody : AppColors.textDisabled),
                  const SizedBox(width: 12),
                  Expanded(
                    child: T(label, style: AppText.body.copyWith(color: ok ? AppColors.textPrimary : AppColors.textSecondary)),
                  ),
                  if (ok)
                    Icon(Icons.check_circle_rounded, size: 18, color: AppColors.success)
                  else
                    Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(Icons.lock_outline_rounded, size: 14, color: AppColors.textDisabled),
                      const SizedBox(width: 4),
                      T(who, style: AppText.caption.copyWith(fontSize: 11)),
                    ]),
                ]),
              );
            }),
        ]),
        const SizedBox(height: 12),
        T('You can leave the team any time from Profile.', style: AppText.caption.copyWith(fontWeight: FontWeight.w400)),
      ]),
      bottomNavigationBar: Container(
        padding: EdgeInsets.fromLTRB(16, 12, 16, 12 + MediaQuery.paddingOf(context).bottom),
        decoration: BoxDecoration(color: AppColors.bgCanvas, border: Border(top: BorderSide(color: AppColors.borderDefault))),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          AppButton(
            label: 'Accept & join',
            icon: Icons.check_rounded,
            color: cs.primary,
            loading: _busy,
            onPressed: expired || _busy ? null : _accept,
          ),
          const SizedBox(height: 10),
          AppButton(type: ButtonType.ghost, label: 'Decline', onPressed: _busy ? null : _decline),
        ]),
      ),
    );
  }
}

/// Store logo, name, "Hera Chan (Owner) invited you".
class _InviteSummaryCard extends StatelessWidget {
  const _InviteSummaryCard({required this.invite});
  final StaffMember invite;

  @override
  Widget build(BuildContext context) {
    final a = Accounts.current;
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Row(children: [
        StoreLogo(
          size: 52,
          radius: 15,
          fallback: Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(color: AppColors.actionPrimary, borderRadius: BorderRadius.circular(15)),
            child: Icon(Icons.storefront_outlined, size: 26, color: AppColors.onPrimary),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(ProfileState.instance.storeName, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.title),
            const SizedBox(height: 2),
            Text(trn(context, '{o} (Owner) invited {n} to join the team', {'o': a.ownerName, 'n': invite.name}),
                style: AppText.caption.copyWith(fontWeight: FontWeight.w400)),
          ]),
        ),
      ]),
    );
  }
}

class _Detail extends StatelessWidget {
  const _Detail({required this.tone, required this.icon, required this.label, required this.value, this.trailing});
  final IconTone tone;
  final IconData icon;
  final String label, value;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(children: [
          IconTile(icon, fg: tone.fg, bg: tone.bg, size: 36, iconSize: 18, radius: 10),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              T(label, style: AppText.caption.copyWith(fontWeight: FontWeight.w400)),
              Text(value, style: AppText.bodyStrong.copyWith(color: AppColors.textPrimary)),
            ]),
          ),
          if (trailing != null) trailing!,
        ]),
      );
}

// ── SI2 · Joined ─────────────────────────────────────────────────────

class StaffJoinedScreen extends StatelessWidget {
  const StaffJoinedScreen({super.key, required this.member});
  final StaffMember member;

  @override
  Widget build(BuildContext context) {
    final manager = member.role == StaffRole.manager;
    return Scaffold(
      backgroundColor: AppColors.bgMuted,
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(20, 48, 20, 24), children: [
          Center(
            child: Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(color: AppColors.successBg, shape: BoxShape.circle),
              child: Icon(Icons.check_rounded, size: 36, color: AppColors.success),
            ),
          ),
          const SizedBox(height: 16),
          Text(trn(context, 'You joined {s}', {'s': ProfileState.instance.storeName}), textAlign: TextAlign.center, style: AppText.h2),
          const SizedBox(height: 6),
          Text(
            trn(context, 'Signed in as {r} · {n}', {'r': tr(context, member.role.name1), 'n': member.name}),
            textAlign: TextAlign.center,
            style: AppText.body.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 20),
          InfoNote(
            manager
                ? 'You can take orders and edit the menu, stock and promotions. Reports, payouts, bank and staff stay with the owner.'
                : 'You can accept and prepare orders. Menu, reports, payouts and settings stay with the manager and owner.',
            icon: Icons.verified_user_outlined,
          ),
          const SizedBox(height: 24),
          AppButton(
            label: 'Go to orders',
            icon: Icons.receipt_long_outlined,
            color: Theme.of(context).colorScheme.primary,
            onPressed: () => Navigator.of(context).pushAndRemoveUntil(
              fullWidthRoute<void>('shell', (_) => const MerchantShell(initialTab: 1)),
              (_) => false,
            ),
          ),
        ]),
      ),
    );
  }
}

class _InviteDeclinedScreen extends StatelessWidget {
  const _InviteDeclinedScreen();

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.bgMuted,
        appBar: const MerchantBar('Invite declined', showBack: false),
        body: ListView(padding: const EdgeInsets.fromLTRB(20, 40, 20, 24), children: [
          Center(child: IconTile(Icons.close_rounded, size: 64, fg: AppColors.textSecondary, bg: AppColors.bgCanvas)),
          const SizedBox(height: 16),
          T('You declined the invite', textAlign: TextAlign.center, style: AppText.h2),
          const SizedBox(height: 6),
          T('The owner has been told. Nothing else changed.', textAlign: TextAlign.center, style: AppText.body.copyWith(color: AppColors.textSecondary)),
          const SizedBox(height: 24),
          AppButton(type: ButtonType.ghost, label: 'Close', onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst)),
        ]),
      );
}
