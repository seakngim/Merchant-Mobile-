import 'package:flutter/material.dart';

import '../../core/i18n/tr.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/skeleton.dart';
import '../../data/merchant_store.dart';
import 'profile_state.dart';
import 'profile_widgets.dart';

/// PF3 · Merchant — Delivery settings. Edits a local copy; "Save settings"
/// writes it to [ProfileState] and shows the "Delivery settings saved" toast.
class DeliverySettingsScreen extends StatefulWidget {
  const DeliverySettingsScreen({super.key});

  @override
  State<DeliverySettingsScreen> createState() => _DeliverySettingsScreenState();
}

class _DeliverySettingsScreenState extends State<DeliverySettingsScreen> {
  final ps = ProfileState.instance;
  late int _radius = ps.radiusKm;
  late int _prep = ps.prepMin;
  late double _minOrder = ps.minOrder;
  late bool _busy = ps.busyMode;
  late bool _delivery = ps.redAntDelivery;
  late bool _riderPickup = ps.riderPickup;
  late bool _selfPickup = ps.selfPickup;
  late bool _cash = ps.cashOnDelivery;

  static const _radii = [2, 3, 5, 8];
  static const _circle = {2: 90.0, 3: 120.0, 5: 160.0, 8: 186.0};
  static const _reach = {2: ('~1,900', 12), 3: ('~4,200', 18), 5: ('~9,800', 24), 8: ('~17,500', 32)};

  void _save() {
    if (!_delivery && !_riderPickup && !_selfPickup) {
      showToast(context, 'Turn on at least one way for customers to get orders', icon: Icons.error_outline_rounded);
      return;
    }
    ps
      ..radiusKm = _radius
      ..prepMin = _prep
      ..minOrder = _minOrder
      ..busyMode = _busy
      ..redAntDelivery = _delivery
      ..riderPickup = _riderPickup
      ..selfPickup = _selfPickup
      ..cashOnDelivery = _cash;
    ps.touch();
    showToast(context, trn(context, 'Delivery settings saved · {r} km radius', {'r': _radius}));
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final reach = _reach[_radius]!;
    return Scaffold(
      backgroundColor: AppColors.bgMuted,
      appBar: const MerchantBar('Delivery settings'),
      body: LoadingGate(
        id: 'delivery-settings',
        skeleton: const SectionsSkeleton(),
        child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
        children: [
          const GroupLabel('Delivery radius'),
          const SizedBox(height: 12),
          Container(
            decoration: BoxDecoration(
              color: AppColors.bgCanvas,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.borderDefault),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(children: [
              MiniMap(height: 190, radius: _circle[_radius]),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                child: Column(children: [
                  Row(children: [
                    for (final (i, r) in _radii.indexed) ...[
                      if (i > 0) const SizedBox(width: 8),
                      Expanded(child: _RadiusChip(km: r, selected: r == _radius, onTap: () => setState(() => _radius = r))),
                    ],
                  ]),
                  const SizedBox(height: 10),
                  Row(children: [
                    Icon(Icons.person_outline_rounded, size: 14, color: AppColors.textSecondary),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(trn(context, '{c} customers in range · deliveries in ~{m} min', {'c': reach.$1, 'm': reach.$2}),
                          style: AppText.caption),
                    ),
                  ]),
                ]),
              ),
            ]),
          ),
          const SizedBox(height: 14),
          const GroupLabel('Orders'),
          const SizedBox(height: 12),
          GroupCard(children: [
            SettingRow(
              title: 'Default prep time',
              sub: 'Customers see this as “ready in”',
              trailing: ValueStepper(
                value: '$_prep ${tr(context, 'min')}',
                onMinus: _prep > 5 ? () => setState(() => _prep -= 5) : null,
                onPlus: _prep < 60 ? () => setState(() => _prep += 5) : null,
              ),
            ),
            SettingRow(
              title: 'Minimum order',
              sub: 'Smaller orders can’t check out',
              trailing: ValueStepper(
                value: money(_minOrder),
                onMinus: _minOrder > 0 ? () => setState(() => _minOrder -= 0.5) : null,
                onPlus: _minOrder < 20 ? () => setState(() => _minOrder += 0.5) : null,
              ),
            ),
            SettingRow(
              title: 'Busy mode',
              sub: 'Add +10 min when 6+ orders are preparing',
              trailing: GreenSwitch(value: _busy, onChanged: (v) => setState(() => _busy = v)),
            ),
          ]),
          const SizedBox(height: 14),
          const GroupLabel('How customers get orders'),
          const SizedBox(height: 12),
          GroupCard(children: [
            SettingRow(
              title: 'Red Ant delivery',
              sub: 'Riders bring orders to customers',
              trailing: GreenSwitch(value: _delivery, onChanged: (v) => setState(() => _delivery = v)),
            ),
            SettingRow(
              title: 'Rider pickup for customers',
              sub: 'Customer sends a Red Ant rider',
              trailing: GreenSwitch(value: _riderPickup, onChanged: (v) => setState(() => _riderPickup = v)),
            ),
            SettingRow(
              title: 'Self-pickup at store',
              sub: 'Customer collects at the counter',
              trailing: GreenSwitch(value: _selfPickup, onChanged: (v) => setState(() => _selfPickup = v)),
            ),
            SettingRow(
              title: 'Accept cash on delivery',
              sub: 'Rider collects and pays you weekly',
              trailing: GreenSwitch(value: _cash, onChanged: (v) => setState(() => _cash = v)),
            ),
          ]),
          const SizedBox(height: 14),
          const InfoNote('Delivery fees are set by Red Ant by distance. A bigger radius brings more orders but longer trips.'),
          const SizedBox(height: 14),
          AppButton(label: 'Save settings', onPressed: _save),
        ],
      ),
      ),
    );
  }
}

class _RadiusChip extends StatelessWidget {
  const _RadiusChip({required this.km, required this.selected, required this.onTap});
  final int km;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: selected ? AppColors.actionPrimarySubtle : AppColors.bgCanvas,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: selected ? AppColors.textLink : AppColors.borderDefault),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 9),
            child: Center(
              child: Text('$km km',
                  style: AppText.label.copyWith(
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                      color: selected ? AppColors.actionPrimary : AppColors.textPrimary)),
            ),
          ),
        ),
      );
}
