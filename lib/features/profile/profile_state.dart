import 'package:flutter/foundation.dart';
import '../../data/merchant_account.dart';

/// Mock state for the Profile / settings area (front-end only, nothing saved).
/// Listen with `ListenableBuilder(listenable: ProfileState.instance, ...)`.

enum StaffRole { owner, manager, staff }

extension StaffRoleX on StaffRole {
  String get label => switch (this) { StaffRole.owner => 'OWNER', StaffRole.manager => 'MANAGER', StaffRole.staff => 'STAFF' };
  String get name1 => switch (this) { StaffRole.owner => 'Owner', StaffRole.manager => 'Manager', StaffRole.staff => 'Staff' };
}

class StaffMember {
  StaffMember({
    required this.name,
    required this.initials,
    required this.sub,
    required this.role,
    this.invited = false,
    this.code,
    this.expiresAt,
    this.branch,
    this.phone,
  });
  final String name, initials;

  /// "+855 12 880 214 · active now" (phone / status line, not translated except the template).
  String sub;

  /// Role on the team. Can change while the invite is pending (Change role).
  StaffRole role;

  /// true = INVITED (pending); false once the invite is accepted.
  bool invited;

  // ── Pending invite (null for members who already joined) ──
  /// Short join code "7K2-M9Q" (also the last part of the invite link).
  String? code;
  DateTime? expiresAt;

  /// Branch the invite is for ("BKK1 · Main branch"), if the store has several.
  String? branch;

  /// Invited phone "+855 96 552 318" — the invitee must sign in with it.
  String? phone;

  String get inviteLink => 'https://merchant.redant.app/join/${code ?? ''}';
  bool get expired => expiresAt != null && DateTime.now().isAfter(expiresAt!);

  /// Whole days left (at least 1 while still valid).
  int get daysLeft {
    final e = expiresAt;
    if (e == null) return 0;
    final h = e.difference(DateTime.now()).inHours;
    return h <= 0 ? 0 : ((h + 23) ~/ 24);
  }
}

class DayHours {
  DayHours(this.day, this.short, this.open, this.close, {this.enabled = true, this.breakStart, this.breakEnd});
  final String day; // 'Monday' (English key, translated at display)
  final String short; // 'Mon'
  String open, close; // '08:00'
  bool enabled;

  /// Optional mid-day break ('14:00' – '15:00'); customers can't order then.
  String? breakStart, breakEnd;
  bool get hasBreak => breakStart != null && breakEnd != null;
  String get label => '$open – $close';
  String get breakLabel => hasBreak ? '$breakStart – $breakEnd' : '';
}

/// '08:30' → 510.
int toMinutes(String hhmm) {
  final p = hhmm.split(':');
  return int.parse(p[0]) * 60 + int.parse(p[1]);
}

/// 510 → '08:30'.
String fromMinutes(int m) => '${(m ~/ 60).toString().padLeft(2, '0')}:${(m % 60).toString().padLeft(2, '0')}';

class SpecialDay {
  SpecialDay({required this.date, required this.closed, required this.reason, this.hours = '10:00 – 16:00'});
  final DateTime date;
  final bool closed;
  final String reason; // English key: 'Holiday', 'Staff training', ...
  final String hours;
}

const kMonthsShort = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
const kMonthsLong = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];
const kDaysShort = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const kDaysLong = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];

/// "08:00" − 30 min → "07:30".
String minusMinutes(String hhmm, int minutes) {
  final p = hhmm.split(':');
  var total = int.parse(p[0]) * 60 + int.parse(p[1]) - minutes;
  if (total < 0) total += 24 * 60;
  return '${(total ~/ 60).toString().padLeft(2, '0')}:${(total % 60).toString().padLeft(2, '0')}';
}

class ProfileState extends ChangeNotifier {
  ProfileState._();
  static final instance = ProfileState._();

  // ── Store profile (public store info, not credentials) ─────────
  String storeName = 'Hera Co. Bakery';
  String about = 'Fresh French pastries, baked daily.';
  String storePhone = '12 345 678';
  String storeEmail = 'hera.co.bakery@gmail.com';
  final categories = <String>{'Bakery', 'Café'};
  bool hasCover = true;
  bool hasLogo = true;

  // ── Delivery settings ─────────────────────────────────────────
  int radiusKm = 3;
  int prepMin = 15;
  double minOrder = 5.0;
  bool busyMode = true;
  bool redAntDelivery = true;
  bool riderPickup = true;
  bool selfPickup = false;
  bool cashOnDelivery = true;

  // ── Opening hours ─────────────────────────────────────────────
  final days = <DayHours>[
    for (var i = 0; i < 6; i++) DayHours(kDaysLong[i], kDaysShort[i], '08:00', '21:00'),
    DayHours('Sunday', 'Sun', '09:00', '18:00'),
  ];

  /// Index of "today" (Wed 23 Sep in the mock data).
  final todayIndex = 2;
  bool sameHours = false;
  int lastOrderMin = 30;
  final specials = <SpecialDay>[
    SpecialDay(date: DateTime(2026, 10, 17), closed: true, reason: 'Staff training'),
  ];

  // ── Staff ─────────────────────────────────────────────────────
  /// The signed-in store's team: owner (you) first, then its own manager /
  /// staff — each test account has a different team.
  final staff = _teamOf(Accounts.current);

  static List<StaffMember> _teamOf(MerchantAccount a) => [
        StaffMember(name: a.ownerName, initials: a.ownerInitials, sub: 'Owner · you', role: StaffRole.owner),
        for (final (name, initials, phone, status, manager) in a.team)
          StaffMember(name: name, initials: initials, sub: '+855 $phone · $status', role: manager ? StaffRole.manager : StaffRole.staff),
      ];

  // ── Who is signed in ──────────────────────────────────────────
  /// Role of the person using the app. Owner after a normal sign-in; Staff /
  /// Manager after accepting a team invite (see role_access.dart).
  StaffRole currentRole = StaffRole.owner;

  /// Name of the signed-in team member (null = the owner).
  String? memberName;

  // ── Misc ──────────────────────────────────────────────────────
  bool darkMode = false;
  bool marketing = true;
  bool marketingPush = true, marketingSms = false, marketingEmail = true;

  DayHours get today => days[todayIndex];
  String get hoursSummary => days.first.label;

  void touch() => notifyListeners();

  /// Load the signed-in store's public profile (name, contact, categories,
  /// owner). Called on sign-in.
  void applyAccount(MerchantAccount a) {
    storeName = a.storeName;
    about = a.about;
    storePhone = a.storePhone;
    storeEmail = a.storeEmail;
    categories
      ..clear()
      ..addAll(a.categories);
    staff
      ..clear()
      ..addAll(_teamOf(a));
    currentRole = StaffRole.owner; // a normal sign-in is the store owner
    memberName = null;
    notifyListeners();
  }

  void applySameHours() {
    final m = days.first;
    for (final d in days) {
      d
        ..open = m.open
        ..close = m.close
        ..breakStart = m.breakStart
        ..breakEnd = m.breakEnd
        ..enabled = m.enabled;
    }
  }
}
