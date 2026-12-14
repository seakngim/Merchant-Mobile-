import 'package:flutter/foundation.dart';

import 'merchant_account.dart';

/// One outlet of the signed-in store (front-end only, in memory).
@immutable
class Branch {
  const Branch({
    required this.id,
    required this.name,
    required this.zone,
    required this.address,
    this.phoneCode = '+855',
    required this.phoneNumber,
    this.isMainBranch = false,
    this.isActive = true,
    this.openingHours = '08:00 – 21:00',
    this.deliveryRadiusKm = 3,
    this.avgPrepMinutes = 15,
  });

  final String id, name, zone, address, phoneCode, phoneNumber;
  final bool isMainBranch, isActive;

  /// "08:00 – 21:00".
  final String openingHours;
  final int deliveryRadiusKm, avgPrepMinutes;

  String get opensAt => openingHours.split('–').first.trim();
  String get closesAt => openingHours.split('–').last.trim();

  Branch copyWith({
    String? name,
    String? zone,
    String? address,
    String? phoneCode,
    String? phoneNumber,
    bool? isMainBranch,
    bool? isActive,
    String? openingHours,
    int? deliveryRadiusKm,
    int? avgPrepMinutes,
  }) =>
      Branch(
        id: id,
        name: name ?? this.name,
        zone: zone ?? this.zone,
        address: address ?? this.address,
        phoneCode: phoneCode ?? this.phoneCode,
        phoneNumber: phoneNumber ?? this.phoneNumber,
        isMainBranch: isMainBranch ?? this.isMainBranch,
        isActive: isActive ?? this.isActive,
        openingHours: openingHours ?? this.openingHours,
        deliveryRadiusKm: deliveryRadiusKm ?? this.deliveryRadiusKm,
        avgPrepMinutes: avgPrepMinutes ?? this.avgPrepMinutes,
      );
}

/// Shared branch list + the active branch. Profile, the side menu and the
/// Branches screens listen to it, so switching updates them all at once.
///
/// Branches are seeded per signed-in store (main branch = the store's own
/// area), and re-seeded when a different test account signs in.
class BranchStore extends ChangeNotifier {
  BranchStore._();
  static final instance = BranchStore._();

  /// Zones offered in the form (Phnom Penh districts / areas).
  static const zones = ['Toul Kork', 'BKK1', 'Russei Keo', 'Chamkar Mon', 'Daun Penh', 'Sen Sok', 'Mean Chey'];

  static const _samples = <String, (String address, String phone, String hours, int km, int prep)>{
    'Toul Kork': ('St. 289, near Toul Kork market', '98 765 432', '08:00 – 21:00', 3, 15),
    'BKK1': ('St. 278, Boeung Keng Kang 1', '12 345 678', '07:00 – 22:00', 3, 12),
    'Russei Keo': ('National Road 5, Russei Keo', '96 220 145', '09:00 – 20:00', 4, 18),
    'Chamkar Mon': ('St. 63, Chamkar Mon', '11 908 334', '08:00 – 21:00', 3, 15),
  };

  final _branches = <Branch>[];
  String? _seededFor;
  String _activeId = '';
  int _seq = 0;

  void _ensure() {
    final a = Accounts.current;
    if (_seededFor == a.id) return;
    _seededFor = a.id;
    _branches.clear();
    final names = [a.area, ..._samples.keys.where((z) => z != a.area)].take(3).toList();
    for (final (i, z) in names.indexed) {
      final s = _samples[z] ?? ('Street address, $z', a.storePhone, '08:00 – 21:00', 3, a.avgPrepMin);
      _branches.add(Branch(
        id: 'b${++_seq}',
        name: z,
        zone: z,
        address: s.$1,
        phoneNumber: i == 0 ? a.storePhone : s.$2,
        isMainBranch: i == 0,
        openingHours: s.$3,
        deliveryRadiusKm: s.$4,
        avgPrepMinutes: i == 0 ? a.avgPrepMin : s.$5,
      ));
    }
    _activeId = _branches.first.id;
  }

  List<Branch> get branches {
    _ensure();
    return List.unmodifiable(_branches);
  }

  Branch get active {
    _ensure();
    return _branches.firstWhere((b) => b.id == _activeId, orElse: () => _branches.first);
  }

  Branch get main {
    _ensure();
    return _branches.firstWhere((b) => b.isMainBranch, orElse: () => _branches.first);
  }

  int get activeCount => branches.where((b) => b.isActive).length;

  Branch? byId(String id) {
    for (final b in branches) {
      if (b.id == id) return b;
    }
    return null;
  }

  /// True if another branch already uses [name] (case-insensitive).
  bool nameTaken(String name, {String? exceptId}) {
    final n = name.trim().toLowerCase();
    return branches.any((b) => b.id != exceptId && b.name.trim().toLowerCase() == n);
  }

  /// Switch the branch the app is managing. Closed branches can't be active.
  bool setActive(String id) {
    final b = byId(id);
    if (b == null || !b.isActive) return false;
    if (_activeId != id) {
      _activeId = id;
      notifyListeners();
    }
    return true;
  }

  String newId() {
    _ensure();
    return 'b${++_seq}';
  }

  void add(Branch b) {
    _ensure();
    if (b.isMainBranch) _clearMain();
    _branches.add(b);
    _fixup();
    notifyListeners();
  }

  void update(Branch b) {
    _ensure();
    final i = _branches.indexWhere((x) => x.id == b.id);
    if (i < 0) return;
    if (b.isMainBranch) _clearMain();
    _branches[i] = b;
    _fixup();
    notifyListeners();
  }

  void _clearMain() {
    for (var i = 0; i < _branches.length; i++) {
      if (_branches[i].isMainBranch) _branches[i] = _branches[i].copyWith(isMainBranch: false);
    }
  }

  /// Keep exactly one main branch (always open), and an open active branch.
  void _fixup() {
    if (!_branches.any((b) => b.isMainBranch)) _branches[0] = _branches[0].copyWith(isMainBranch: true);
    final mi = _branches.indexWhere((b) => b.isMainBranch);
    if (!_branches[mi].isActive) _branches[mi] = _branches[mi].copyWith(isActive: true);
    final act = _branches.where((b) => b.id == _activeId);
    if (act.isEmpty || !act.first.isActive) _activeId = _branches[mi].id;
  }
}
