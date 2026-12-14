/// Which store is signed in (front-end only, mock accounts).
///
/// Each test login opens its own store, so names, IDs, ratings and contact
/// details across Profile, Dashboard, side menu and receipts match the
/// account you signed in with. Any other valid login opens the demo store
/// (Hera Co. Bakery). Credentials are never stored — only which store is open.
class MerchantAccount {
  const MerchantAccount({
    required this.id,
    required this.storeName,
    required this.storeShort,
    required this.initials,
    required this.area,
    required this.categoryLine,
    required this.categories,
    required this.ownerName,
    required this.ownerInitials,
    required this.businessName,
    required this.loginEmail,
    required this.loginPhone,
    required this.storePhone,
    required this.storeEmail,
    required this.about,
    required this.rating,
    required this.reviews,
    required this.team,
    required this.ordersThisMonth,
    required this.acceptance,
    required this.avgPrepMin,
  });

  /// Team besides the owner: (name, initials, phone after +855, status, manager?).
  final List<(String, String, String, String, bool)> team;

  /// Profile stats row.
  final int ordersThisMonth, acceptance, avgPrepMin;

  /// Merchant ID "M-10482".
  final String id;
  final String storeName, storeShort, initials, area;

  /// "Bakery & café" (translated on screen).
  final String categoryLine;
  final Set<String> categories;
  final String ownerName, ownerInitials, businessName;

  /// Test login (email) and phone digits after +855.
  final String loginEmail, loginPhone;
  final String storePhone, storeEmail, about;
  final double rating;
  final int reviews;
}

abstract final class Accounts {
  static const hera = MerchantAccount(
    id: 'M-10482',
    storeName: 'Hera Co. Bakery',
    storeShort: 'Hera Co.',
    initials: 'HC',
    area: 'BKK1',
    categoryLine: 'Bakery & café',
    categories: {'Bakery', 'Café'},
    ownerName: 'Hera Chan',
    ownerInitials: 'HC',
    businessName: 'Hera Co. Ltd',
    loginEmail: 'hera.bakery@redant.app',
    loginPhone: '12345678',
    storePhone: '12 345 678',
    storeEmail: 'hera.co.bakery@gmail.com',
    about: 'Fresh French pastries, baked daily.',
    rating: 4.8,
    reviews: 326,
    team: [
      ('Sokha Keo', 'SK', '12 880 214', 'active now', true),
      ('Dara Rin', 'DR', '97 441 008', 'last seen 2h', false),
    ],
    ordersThisMonth: 583,
    acceptance: 97,
    avgPrepMin: 12,
  );

  static const testStore = MerchantAccount(
    id: 'M-20517',
    storeName: 'Red Ant Test Kitchen',
    storeShort: 'Test Kitchen',
    initials: 'TK',
    area: 'Toul Kork',
    categoryLine: 'Khmer food',
    categories: {'Restaurant'},
    ownerName: 'Dara Sok',
    ownerInitials: 'DS',
    businessName: 'Test Kitchen Co.',
    loginEmail: 'test.store@redant.app',
    loginPhone: '98765432',
    storePhone: '98 765 432',
    storeEmail: 'test.store@redant.app',
    about: 'Rice dishes and noodle soups — a test store for QA.',
    rating: 4.6,
    reviews: 58,
    team: [
      ('Chenda Lim', 'CL', '98 112 340', 'active now', true),
      ('Vibol Chea', 'VC', '96 557 201', 'last seen 40m', false),
    ],
    ordersThisMonth: 211,
    acceptance: 94,
    avgPrepMin: 15,
  );

  static const all = [hera, testStore];

  /// The store that's open now.
  static MerchantAccount current = hera;

  static MerchantAccount? byId(String? id) {
    for (final a in all) {
      if (a.id == id) return a;
    }
    return null;
  }

  /// Store for a login: a test account's own store, else the demo store.
  static MerchantAccount forLogin({required bool phone, required String id}) {
    final v = phone ? id.replaceAll(RegExp(r'\D'), '').replaceFirst(RegExp('^0'), '') : id.trim().toLowerCase();
    for (final a in all) {
      if (phone ? a.loginPhone == v : a.loginEmail == v) return a;
    }
    return hera;
  }
}
