import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/i18n/tr.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/utils/responsive.dart';
import '../../core/theme/icon_tones.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/common.dart';
import '../../data/branch_store.dart';
import '../auth/auth_widgets.dart' show CountryCodePrefix, PhoneGroupFormatter;
import 'profile_widgets.dart';

// ════════════════════════════════════════════════════════════════════
// BR1 · Branches — list, tap to switch the active branch, edit, Add branch.
// BR2 · Add / Edit branch — form with validation.
// Brand from Theme.of(context).colorScheme (primary #C2410C, onPrimary
// #FFFFFF); surfaces / text from AppColors (Light + Dark tokens).
// ════════════════════════════════════════════════════════════════════

class BranchesScreen extends StatelessWidget {
  const BranchesScreen({super.key});

  Future<void> _edit(BuildContext context, [Branch? b]) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => AddEditBranchScreen(branch: b)));

  void _switch(BuildContext context, Branch b) {
    final store = BranchStore.instance;
    if (b.id == store.active.id) return;
    if (!store.setActive(b.id)) {
      showToast(context, 'This branch is closed · open it to switch', icon: Icons.info_outline_rounded);
      return;
    }
    showToast(context, trn(context, 'Now managing {name}', {'name': b.name}), icon: Icons.swap_horiz_rounded);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: AppColors.bgMuted,
      appBar: const MerchantBar('Branches'),
      body: ListenableBuilder(
        listenable: BranchStore.instance,
        builder: (context, _) {
          final store = BranchStore.instance;
          final list = store.branches;
          return ListView(
            padding: EdgeInsets.fromLTRB(Responsive.gutter(context), 14, Responsive.gutter(context), 24),
            children: [
              const InfoNote('Tap a branch to manage it. Orders, menu, hours and delivery follow the active branch.'),
              const SizedBox(height: 14),
              Row(children: [
                Expanded(child: GroupLabel(trn(context, '{n} branches', {'n': list.length}))),
                Text(trn(context, '{n} active', {'n': store.activeCount}),
                    style: AppText.caption.copyWith(fontWeight: FontWeight.w600, color: AppColors.textSecondary)),
              ]),
              const SizedBox(height: 10),
              for (final b in list) ...[
                _BranchCard(
                  branch: b,
                  current: b.id == store.active.id,
                  accent: cs.primary,
                  onTap: () => _switch(context, b),
                  onEdit: () => _edit(context, b),
                ),
                const SizedBox(height: 10),
              ],
            ],
          );
        },
      ),
      bottomNavigationBar: _BottomBar(
        child: AppButton(label: 'Add branch', icon: Icons.add_rounded, color: cs.primary, onPressed: () => _edit(context)),
      ),
    );
  }
}

class _BranchCard extends StatelessWidget {
  const _BranchCard({required this.branch, required this.current, required this.accent, required this.onTap, required this.onEdit});
  final Branch branch;
  final bool current;
  final Color accent;
  final VoidCallback onTap, onEdit;

  @override
  Widget build(BuildContext context) {
    final b = branch;
    final tone = b.isActive ? IconTone.sky : const IconTone(Color(0xFF64748B), Color(0xFF94A3B8));
    final link = AppColors.textLink; // #C2410C light / #FF8A65 dark on surfaces
    return Semantics(
      selected: current,
      button: true,
      child: Material(
        color: AppColors.bgCanvas,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: current ? link : AppColors.borderDefault, width: current ? 1.5 : 1),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 6, 14),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              IconTile(Icons.storefront_outlined, fg: tone.fg, bg: tone.bg, size: 40, iconSize: 20, radius: 12),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Flexible(
                      child: Text(b.name, maxLines: 1, overflow: TextOverflow.ellipsis,
                          style: AppText.bodyLarge.copyWith(fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                    ),
                    if (current) ...[
                      const SizedBox(width: 6),
                      Icon(Icons.check_circle_rounded, size: 16, color: link),
                    ],
                  ]),
                  const SizedBox(height: 6),
                  Wrap(spacing: 6, runSpacing: 4, children: [
                    if (b.isMainBranch) Pill('Main', fg: link, bg: AppColors.actionPrimarySubtle),
                    if (b.isActive) const Pill.success('Active', dot: true) else const Pill.neutral('Closed', dot: true),
                    if (current) Pill('Managing now', fg: AppColors.textOnColor, bg: accent),
                  ]),
                  const SizedBox(height: 8),
                  _line(Icons.location_on_outlined, '${b.address} · ${b.zone}'),
                  const SizedBox(height: 4),
                  _line(Icons.schedule_rounded,
                      '${b.openingHours} · ${b.deliveryRadiusKm} km · ${b.avgPrepMinutes} ${tr(context, 'min')}'),
                  const SizedBox(height: 4),
                  _line(Icons.call_outlined, '${b.phoneCode} ${b.phoneNumber}'),
                ]),
              ),
              IconButton(
                tooltip: tr(context, 'Edit branch'),
                onPressed: onEdit,
                icon: Icon(Icons.edit_outlined, size: 20, color: AppColors.textSecondary),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _line(IconData icon, String text) => Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(padding: const EdgeInsets.only(top: 1), child: Icon(icon, size: 14, color: AppColors.textSecondary)),
        const SizedBox(width: 6),
        Expanded(
          child: Text(text, maxLines: 2, overflow: TextOverflow.ellipsis, style: AppText.caption.copyWith(fontWeight: FontWeight.w400, color: AppColors.textBody)),
        ),
      ]);
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
        padding: EdgeInsets.fromLTRB(Responsive.gutter(context), 12, Responsive.gutter(context), 12 + MediaQuery.paddingOf(context).bottom),
        decoration: BoxDecoration(
          color: AppColors.bgCanvas,
          border: Border(top: BorderSide(color: AppColors.borderDefault)),
        ),
        child: child,
      );
}

// ── BR2 · Add / Edit branch ──────────────────────────────────────────

class AddEditBranchScreen extends StatefulWidget {
  const AddEditBranchScreen({super.key, this.branch});

  /// null = add a new branch.
  final Branch? branch;

  @override
  State<AddEditBranchScreen> createState() => _AddEditBranchScreenState();
}

class _AddEditBranchScreenState extends State<AddEditBranchScreen> {
  Branch? get _b => widget.branch;
  bool get _editing => _b != null;

  late final _name = TextEditingController(text: _b?.name ?? '');
  late final _zone = TextEditingController(text: _b?.zone ?? '');
  late final _address = TextEditingController(text: _b?.address ?? '');
  late final _phone = TextEditingController(text: _b?.phoneNumber ?? '');
  late String _code = _b?.phoneCode ?? '+855';
  late String _open = _b?.opensAt ?? '08:00';
  late String _close = _b?.closesAt ?? '21:00';
  late int _radius = _b?.deliveryRadiusKm ?? 3;
  late int _prep = _b?.avgPrepMinutes ?? 15;
  late bool _active = _b?.isActive ?? true;
  late bool _main = _b?.isMainBranch ?? false;
  bool _showErrors = false, _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _zone.dispose();
    _address.dispose();
    _phone.dispose();
    super.dispose();
  }

  // ── Validation ──
  String? get _nameErr {
    final n = _name.text.trim();
    if (n.length < 2) return 'Enter a branch name';
    if (BranchStore.instance.nameTaken(n, exceptId: _b?.id)) return 'You already have a branch with this name';
    return null;
  }

  String? get _zoneErr => _zone.text.trim().isEmpty ? 'Choose or enter a district / zone' : null;
  String? get _addressErr => _address.text.trim().length < 5 ? 'Enter the street address' : null;

  String? get _phoneErr {
    final d = _phone.text.replaceAll(RegExp(r'\D'), '');
    final (min, max) = _code == '+855' ? (8, 9) : (8, 11);
    if (d.isEmpty) return 'Enter the branch phone number';
    if (d.length < min || d.length > max) return 'Enter a valid phone number';
    return null;
  }

  int _mins(String hhmm) {
    final p = hhmm.split(':');
    return int.parse(p[0]) * 60 + int.parse(p[1]);
  }

  String? get _hoursErr => _mins(_close) <= _mins(_open) ? 'Closing time must be after opening time' : null;

  bool get _valid => [_nameErr, _zoneErr, _addressErr, _phoneErr, _hoursErr].every((e) => e == null);

  /// The main branch must stay open.
  bool get _lockActive => _main;

  Future<void> _pickTime(bool open) async {
    final cur = open ? _open : _close;
    final p = cur.split(':');
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: int.parse(p[0]), minute: int.parse(p[1])),
      builder: (ctx, child) => MediaQuery(data: MediaQuery.of(ctx).copyWith(alwaysUse24HourFormat: true), child: child!),
    );
    if (t == null || !mounted) return;
    final s = '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
    setState(() => open ? _open = s : _close = s);
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (!_valid) {
      setState(() => _showErrors = true);
      showToast(context, 'Please fix the highlighted fields', icon: Icons.error_outline_rounded);
      return;
    }
    setState(() => _saving = true);
    await Future<void>.delayed(const Duration(milliseconds: 500)); // mock request
    if (!mounted) return;
    final store = BranchStore.instance;
    final data = Branch(
      id: _b?.id ?? store.newId(),
      name: _name.text.trim(),
      zone: _zone.text.trim(),
      address: _address.text.trim(),
      phoneCode: _code,
      phoneNumber: _phone.text.trim(),
      isMainBranch: _main,
      isActive: _main || _active,
      openingHours: '$_open – $_close',
      deliveryRadiusKm: _radius,
      avgPrepMinutes: _prep,
    );
    _editing ? store.update(data) : store.add(data);
    showToast(context, _editing ? 'Branch updated' : 'Branch added');
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    String? err(String? e) => _showErrors ? e : null;
    return Scaffold(
      backgroundColor: AppColors.bgMuted,
      appBar: MerchantBar(_editing ? 'Edit branch' : 'Add branch'),
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          children: [
            const GroupLabel('Branch'),
            const SizedBox(height: 12),
            _RequiredField(
              label: 'Branch name',
              error: err(_nameErr),
              child: TextField(
                controller: _name,
                textInputAction: TextInputAction.next,
                textCapitalization: TextCapitalization.words,
                onChanged: (_) => setState(() {}),
                style: AppText.bodyLarge.copyWith(color: AppColors.textPrimary),
                decoration: branchFieldDecoration(context,
                    hint: 'e.g. Toul Kork', error: err(_nameErr), prefixIcon: Icon(Icons.storefront_outlined, size: 20, color: AppColors.textSecondary)),
              ),
            ),
            const SizedBox(height: 14),
            _RequiredField(
              label: 'District / zone',
              error: err(_zoneErr),
              child: TextField(
                controller: _zone,
                textInputAction: TextInputAction.next,
                textCapitalization: TextCapitalization.words,
                onChanged: (_) => setState(() {}),
                style: AppText.bodyLarge.copyWith(color: AppColors.textPrimary),
                decoration: branchFieldDecoration(context,
                    hint: 'e.g. BKK1', error: err(_zoneErr), prefixIcon: Icon(Icons.map_outlined, size: 20, color: AppColors.textSecondary)),
              ),
            ),
            const SizedBox(height: 10),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final z in BranchStore.zones)
                ToggleChip(
                  label: z,
                  selected: _zone.text.trim() == z,
                  onTap: () => setState(() {
                    _zone.text = z;
                    if (_name.text.trim().isEmpty) _name.text = z;
                  }),
                ),
            ]),
            const SizedBox(height: 14),
            _RequiredField(
              label: 'Street address',
              error: err(_addressErr),
              child: TextField(
                controller: _address,
                maxLines: 2,
                textInputAction: TextInputAction.next,
                textCapitalization: TextCapitalization.words,
                onChanged: (_) => setState(() {}),
                style: AppText.bodyLarge.copyWith(color: AppColors.textPrimary),
                decoration: branchFieldDecoration(context,
                    hint: 'House no., street, landmark', error: err(_addressErr), prefixIcon: Icon(Icons.location_on_outlined, size: 20, color: AppColors.textSecondary)),
              ),
            ),
            const SizedBox(height: 14),
            _phoneField(context, err(_phoneErr)),
            const SizedBox(height: 18),
            const GroupLabel('Operations'),
            const SizedBox(height: 12),
            GroupCard(children: [
              SettingRow(
                title: 'Opening hours',
                sub: err(_hoursErr) ?? 'Every day',
                subColor: err(_hoursErr) != null ? AppColors.danger : null,
                trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                  _TimeChip(_open, () => _pickTime(true)),
                  Padding(padding: const EdgeInsets.symmetric(horizontal: 6), child: Text('–', style: AppText.bodyStrong)),
                  _TimeChip(_close, () => _pickTime(false)),
                ]),
              ),
              SettingRow(
                title: 'Delivery radius',
                sub: 'How far riders deliver from this branch',
                trailing: ValueStepper(
                  value: '$_radius km',
                  onMinus: _radius > 1 ? () => setState(() => _radius--) : null,
                  onPlus: _radius < 15 ? () => setState(() => _radius++) : null,
                ),
              ),
              SettingRow(
                title: 'Avg prep time',
                sub: 'Shown to customers at checkout',
                trailing: ValueStepper(
                  value: '$_prep ${tr(context, 'min')}',
                  valueWidth: 60,
                  onMinus: _prep > 5 ? () => setState(() => _prep -= 5) : null,
                  onPlus: _prep < 90 ? () => setState(() => _prep += 5) : null,
                ),
              ),
            ]),
            const SizedBox(height: 18),
            const GroupLabel('Status'),
            const SizedBox(height: 12),
            GroupCard(children: [
              SettingRow(
                title: 'Branch is active',
                sub: _lockActive ? 'The main branch is always active' : (_active ? 'Taking orders' : 'Closed · hidden from customers'),
                onTap: _lockActive ? null : () => setState(() => _active = !_active),
                trailing: Opacity(
                  opacity: _lockActive ? 0.5 : 1,
                  child: GreenSwitch(
                    value: _main || _active,
                    onChanged: (v) {
                      if (!_lockActive) setState(() => _active = v);
                    },
                  ),
                ),
              ),
              SettingRow(
                title: 'Main branch',
                sub: 'Used for your store profile and receipts',
                onTap: () => setState(() => _main = !_main),
                trailing: GreenSwitch(value: _main, onChanged: (v) => setState(() => _main = v)),
              ),
            ]),
            if (_editing && widget.branch!.isMainBranch && !_main) ...[
              const SizedBox(height: 10),
              InfoNote('Turn on “Main branch” on another branch instead — a store always has one main branch.',
                  icon: Icons.warning_amber_rounded, fg: AppColors.warning, bg: AppColors.warningBg),
            ],
          ],
        ),
      ),
      bottomNavigationBar: _BottomBar(
        child: AppButton(
          label: _editing ? 'Save changes' : 'Add branch',
          icon: _editing ? Icons.check_rounded : Icons.add_rounded,
          color: cs.primary,
          loading: _saving,
          onPressed: _saving ? null : _save,
        ),
      ),
    );
  }

  /// Single-line "+855 ⌄ | 12 345 678" input (country selector + divider).
  Widget _phoneField(BuildContext context, String? error) => _RequiredField(
        label: 'Branch phone',
        error: error,
        child: TextField(
          controller: _phone,
          keyboardType: TextInputType.phone,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(11), PhoneGroupFormatter()],
          onChanged: (_) => setState(() {}),
          style: AppText.bodyLarge.copyWith(color: AppColors.textPrimary),
          decoration: branchFieldDecoration(
            context,
            hint: '12 345 678',
            translateHint: false,
            error: error,
            prefixIcon: Padding(
              padding: const EdgeInsets.only(left: 14),
              child: CountryCodePrefix(code: _code, onChanged: (c) => setState(() => _code = c)),
            ),
          ),
        ),
      );
}

// ── Required fields: label + "*" and high-contrast validation ──────────

/// Error palette for form fields, per mode:
/// * required "*" and border — #DC2626 light / #F87171 dark
/// * helper text — #DC2626 light / #FCA5A5 dark (≥ 7:1 on the dark field)
/// * fill — subtle #EF4444 tint: #FEF2F2 light / 9 % over the dark surface
///   (replaces the muddy dark-red fill).
abstract final class _ErrorColors {
  static Color get star => AppColors.dark ? const Color(0xFFF87171) : const Color(0xFFDC2626);
  static Color get border => star;
  static Color get text => AppColors.dark ? const Color(0xFFFCA5A5) : const Color(0xFFDC2626);
  static Color get fill => AppColors.dark
      ? Color.alphaBlend(const Color(0xFFEF4444).withValues(alpha: 0.09), AppColors.bgCanvas)
      : const Color(0xFFFEF2F2);
}

OutlineInputBorder _outline(Color c, double w) =>
    OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: c, width: w));

/// Input decoration for the branch form: normal / focus (brand) / error.
InputDecoration branchFieldDecoration(BuildContext context,
    {required String hint, String? error, Widget? prefixIcon, bool translateHint = true}) {
  final hasError = error != null;
  return InputDecoration(
    hintText: translateHint ? tr(context, hint) : hint,
    hintStyle: AppText.bodyLarge.copyWith(color: AppColors.textDisabled),
    prefixIcon: prefixIcon,
    prefixIconConstraints: const BoxConstraints(minWidth: 44, minHeight: 0),
    filled: true,
    fillColor: hasError ? _ErrorColors.fill : AppColors.bgCanvas,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
    enabledBorder: _outline(hasError ? _ErrorColors.border : AppColors.borderDefault, hasError ? 1.5 : 1),
    focusedBorder: _outline(hasError ? _ErrorColors.border : AppColors.textLink, 1.5),
    errorBorder: _outline(_ErrorColors.border, 1.5),
    focusedErrorBorder: _outline(_ErrorColors.border, 1.5),
    // The message is drawn by _RequiredField (icon + readable colour).
    errorText: null,
  );
}

/// Label with a required "*", the field, and an error line with an icon.
class _RequiredField extends StatelessWidget {
  const _RequiredField({required this.label, required this.child, this.error});
  final String label;
  final String? error;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
          padding: const EdgeInsets.only(left: 2, bottom: 6),
          child: Semantics(
            label: '${tr(context, label)}, ${tr(context, 'required')}',
            excludeSemantics: true,
            child: Text.rich(TextSpan(children: [
              TextSpan(text: tr(context, label), style: AppText.label.copyWith(color: AppColors.textBody)),
              TextSpan(text: ' *', style: AppText.label.copyWith(color: _ErrorColors.star, fontWeight: FontWeight.w700)),
            ])),
          ),
        ),
        child,
        if (error != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 6, 4, 0),
            child: Semantics(
              liveRegion: true,
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Padding(padding: const EdgeInsets.only(top: 1), child: Icon(Icons.error_outline_rounded, size: 14, color: _ErrorColors.text)),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(tr(context, error!),
                      style: AppText.caption.copyWith(color: _ErrorColors.text, fontWeight: FontWeight.w500)),
                ),
              ]),
            ),
          ),
      ]);
}

class _TimeChip extends StatelessWidget {
  const _TimeChip(this.time, this.onTap);
  final String time;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: AppColors.bgSubtle,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10), side: BorderSide(color: AppColors.borderDefault)),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: Text(time, style: AppText.label.copyWith(fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
          ),
        ),
      );
}
