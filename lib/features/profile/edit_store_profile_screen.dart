import 'package:flutter/material.dart';

import '../../core/i18n/tr.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/skeleton.dart';
import '../store/store.dart';
import 'profile_state.dart';
import 'profile_widgets.dart';
import '../../data/merchant_account.dart';

/// PF2 · Merchant — Edit store profile (+ saving state, cover / logo sheets).
/// Prefilled with the store's PUBLIC info (name, about, store contact) — no
/// login credentials live here.
class EditStoreProfileScreen extends StatefulWidget {
  const EditStoreProfileScreen({super.key});

  @override
  State<EditStoreProfileScreen> createState() => _EditStoreProfileScreenState();
}

class _EditStoreProfileScreenState extends State<EditStoreProfileScreen> {
  final ps = ProfileState.instance;
  late final _name = TextEditingController(text: ps.storeName);
  late final _about = TextEditingController(text: ps.about);
  late final _phone = TextEditingController(text: ps.storePhone);
  late final _email = TextEditingController(text: ps.storeEmail);
  late final Set<String> _cats = {...ps.categories};
  late bool _cover = ps.hasCover;
  late bool _logo = ps.hasLogo;
  bool _saving = false;

  static const _allCats = ['Bakery', 'Café', 'Desserts', 'Breakfast', 'Coffee'];

  final media = StoreMedia.instance;

  void _onMedia() {
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    media.addListener(_onMedia);
  }

  @override
  void dispose() {
    media.removeListener(_onMedia);
    _name.dispose();
    _about.dispose();
    _phone.dispose();
    _email.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_name.text.trim().isEmpty) {
      showToast(context, 'Store name can’t be empty', icon: Icons.error_outline_rounded);
      return;
    }
    setState(() => _saving = true);
    showToast(context, 'Saving your store profile…', icon: Icons.sync_rounded);
    await Future.delayed(const Duration(milliseconds: 1100));
    if (!mounted) return;
    ps
      ..storeName = _name.text.trim()
      ..about = _about.text.trim()
      ..storePhone = _phone.text.trim()
      ..storeEmail = _email.text.trim()
      ..hasCover = _cover
      ..hasLogo = _logo;
    ps.categories
      ..clear()
      ..addAll(_cats);
    ps.touch();
    showToast(context, 'Store profile saved');
    Navigator.pop(context, true);
  }

  Future<void> _changeLocation() async {
    final a = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => StoreLocationScreen(initialAddress: media.address)),
    );
    if (a == null || !mounted) return;
    setState(() {});
    showToast(context, 'Store location updated');
  }

  Future<void> _pickPhoto({required bool cover}) async {
    final choice = await showCardSheet<String>(
      context,
      builder: (ctx) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SheetTitleRow(
          cover ? 'Change cover photo' : 'Change store logo',
          subtitle: cover ? 'Wide · min 1200×500 px · JPG or PNG, max 10 MB' : 'Square · min 512×512 px · JPG or PNG, max 5 MB',
          icon: cover ? Icons.image_outlined : Icons.storefront_outlined,
        ),
        const SizedBox(height: 18),
        GroupCard(children: [
          MenuRow(
            icon: Icons.photo_camera_outlined,
            label: 'Take photo',
            sub: cover ? 'Shoot your shopfront or best-sellers' : 'Snap your sign or packaging',
            onTap: () => Navigator.pop(ctx, 'camera'),
          ),
          MenuRow(
            icon: Icons.image_outlined,
            label: 'Choose from gallery',
            sub: cover ? 'Pick a wide, bright photo' : 'Pick your logo image',
            onTap: () => Navigator.pop(ctx, 'gallery'),
          ),
          MenuRow(
            icon: Icons.highlight_off_rounded,
            label: cover ? 'Remove cover' : 'Remove logo',
            sub: cover ? 'Use the Red Ant default cover' : 'Show your store initials instead',
            danger: true,
            onTap: () => Navigator.pop(ctx, 'remove'),
          ),
        ]),
        const SizedBox(height: 16),
        InfoNote(cover
            ? 'Tip: keep the centre clear — your logo sits on the bottom-left of the cover.'
            : 'Tip: a simple logo on a plain background reads best at small sizes — on receipts and the customer app.'),
        const SizedBox(height: 12),
        const SheetTextButton('Cancel'),
      ]),
    );
    if (choice == null || !mounted) return;
    if (choice != 'remove') {
      final p = await pickPhoto(
        context,
        target: cover ? PhotoTarget.cover : PhotoTarget.logo,
        source: choice == 'camera' ? PhotoSource.camera : PhotoSource.gallery,
      );
      if (p == null || !mounted) return;
      cover ? media.setCover(p) : media.setLogo(p);
    } else {
      cover ? media.setCover(null) : media.setLogo(null);
    }
    setState(() {
      if (cover) {
        _cover = choice != 'remove';
      } else {
        _logo = choice != 'remove';
      }
    });
    final msg = switch (choice) {
      'remove' => cover ? 'Cover removed' : 'Logo removed',
      _ => cover ? 'New cover added — save to publish' : 'New logo added — save to publish',
    };
    showToast(context, msg, icon: choice == 'remove' ? Icons.delete_outline_rounded : Icons.check_circle);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgMuted,
      appBar: const MerchantBar('Edit store profile'),
      body: LoadingGate(
        id: 'edit-store',
        skeleton: const FormSkeleton(),
        child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
        children: [
          _coverBox(),
          const SizedBox(height: 14),
          const GroupLabel('Basics'),
          const SizedBox(height: 14),
          AppTextField(
            label: 'Store name',
            controller: _name,
            icon: Icons.storefront_outlined,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 6),
          Text(trn(context, '{n}/40 · shown to customers', {'n': _name.text.length}),
              style: AppText.caption.copyWith(fontWeight: FontWeight.w400)),
          const SizedBox(height: 14),
          T('Category', style: AppText.label.copyWith(color: AppColors.textBody)),
          const SizedBox(height: 10),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final c in _allCats)
              ToggleChip(
                label: c,
                selected: _cats.contains(c),
                onTap: () => setState(() {
                  if (!_cats.remove(c)) _cats.add(c);
                }),
              ),
          ]),
          const SizedBox(height: 14),
          AppTextField(label: 'About your store', controller: _about, onChanged: (_) => setState(() {})),
          const SizedBox(height: 6),
          Text('${_about.text.length}/160', style: AppText.caption.copyWith(fontWeight: FontWeight.w400)),
          const SizedBox(height: 14),
          const GroupLabel('Contact'),
          const SizedBox(height: 14),
          AppTextField(label: 'Store phone', controller: _phone, prefixText: '+855 ⌄  ', keyboard: TextInputType.phone),
          const SizedBox(height: 14),
          AppTextField(label: 'Email', controller: _email, icon: Icons.mail_outline_rounded, keyboard: TextInputType.emailAddress),
          const SizedBox(height: 14),
          const GroupLabel('Location'),
          const SizedBox(height: 14),
          Container(
            decoration: BoxDecoration(
              color: AppColors.bgCanvas,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.borderDefault),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(children: [
              const MiniMap(height: 120),
              InkWell(
                onTap: _changeLocation,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  child: Row(children: [
                    Icon(Icons.location_on_outlined, size: 18, color: AppColors.textLink),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(media.address, style: AppText.bodyStrong),
                        Text('${media.area}, ${tr(context, 'Phnom Penh')} · ${tr(context, 'pin set')}',
                            style: AppText.caption.copyWith(fontWeight: FontWeight.w400)),
                      ]),
                    ),
                    T('Change', style: AppText.label.copyWith(fontWeight: FontWeight.w700, color: AppColors.textLink)),
                  ]),
                ),
              ),
            ]),
          ),
          const SizedBox(height: 14),
          AppButton(label: 'Save changes', loading: _saving, onPressed: _save),
          const SizedBox(height: 10),
          AppButton(
            label: 'Preview store page',
            type: ButtonType.ghost,
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => StorePreviewScreen(onEditProfile: () => Navigator.pop(context))),
            ),
          ),
        ],
      ),
      ),
    );
  }

  Widget _coverBox() => ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: SizedBox(
          height: 150,
          child: Stack(children: [
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: _cover
                      ? const LinearGradient(colors: [Color(0xFFFAD99E), Color(0xFFDB7340)])
                      : LinearGradient(colors: [AppColors.brandTint2, AppColors.brandTint]),
                ),
              ),
            ),
            if (_cover && media.cover != null)
              Positioned.fill(child: MockPhotoView(media.cover!, size: 150, width: double.infinity, radius: 0))
            else if (_cover) ...[
              _blob(right: -32, top: -30, size: 180),
              _blob(right: -12, top: 70, size: 120),
              _blob(left: -40, top: 80, size: 140),
            ],
            Positioned(
              right: 12,
              top: 12,
              child: Material(
                color: const Color(0x73000000),
                borderRadius: BorderRadius.circular(10),
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => _pickPhoto(cover: true),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      const Icon(Icons.photo_camera_outlined, size: 14, color: Colors.white),
                      const SizedBox(width: 6),
                      T('Change cover', style: AppText.caption.copyWith(fontWeight: FontWeight.w600, color: Colors.white)),
                    ]),
                  ),
                ),
              ),
            ),
            Positioned(
              left: 16,
              top: 62,
              child: GestureDetector(
                onTap: () => _pickPhoto(cover: false),
                child: Container(
                  width: 72,
                  height: 72,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: _logo ? AppColors.actionPrimary : AppColors.bgInverse,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.bgCanvas, width: 3),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: _logo && media.logo != null
                      ? MockPhotoView(media.logo!, size: 66, radius: 17)
                      : _logo
                      ? const Icon(Icons.storefront_outlined, size: 32, color: Colors.white)
                      : Text(Accounts.current.initials, style: AppText.h2.copyWith(color: Colors.white)),
                ),
              ),
            ),
            Positioned(
              left: 70,
              top: 116,
              child: GestureDetector(
                onTap: () => _pickPhoto(cover: false),
                child: Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(color: AppColors.bgCanvas, shape: BoxShape.circle),
                  child: Icon(Icons.photo_camera_outlined, size: 14, color: AppColors.textLink),
                ),
              ),
            ),
          ]),
        ),
      );

  Widget _blob({double? left, double? right, required double top, required double size}) => Positioned(
        left: left,
        right: right,
        top: top,
        child: IgnorePointer(
          child: Container(
            width: size,
            height: size,
            decoration: const BoxDecoration(color: Color(0x26FFFFFF), shape: BoxShape.circle),
          ),
        ),
      );
}
