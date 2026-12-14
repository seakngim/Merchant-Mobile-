import 'package:flutter/material.dart';

import '../store/store.dart';

/// One object for the whole "Register your store" flow (RS2–RS6), so the
/// review screen's Edit links can jump back to a step and find everything as
/// the merchant left it. Front-end only — nothing is sent anywhere.
///
/// Every text field starts EMPTY. The only defaults are non-personal
/// choices: +855, opening hours 08:00 – 21:00 and weekly payouts.
class RegisterFlow {
  // ── Step 1 · Owner account ──
  final ownerName = TextEditingController();
  String phoneCode = '+855';
  final phone = TextEditingController();
  final email = TextEditingController();
  final password = TextEditingController();
  final confirm = TextEditingController();
  bool terms = false;

  /// "+85512345678" once the OTP for that number was accepted.
  String? verifiedPhone;

  // ── Step 2 · Store details ──
  final storeName = TextEditingController();
  final types = <String>[];
  bool storeSameAsOwner = false;
  String storePhoneCode = '+855';
  final storePhone = TextEditingController();
  String? address;
  TimeOfDay opens = const TimeOfDay(hour: 8, minute: 0);
  TimeOfDay closes = const TimeOfDay(hour: 21, minute: 0);
  bool allDay = false;
  MockPhoto? logo;
  MockPhoto? cover;

  // ── Step 3 · Documents ──
  MockPhoto? idFront;
  MockPhoto? idBack;
  bool homeBusiness = false;
  MockPhoto? licence;

  // ── Step 4 · Payouts ──
  String? bank;
  final bankOther = TextEditingController();
  final holder = TextEditingController();
  final account = TextEditingController();

  /// 'weekly' (every Monday) or 'daily'.
  String schedule = 'weekly';

  static const maxTypes = 3;
  static const storeTypes = ['Bakery', 'Café', 'Restaurant', 'Grocery', 'Beauty', 'Electronics', 'Fashion', 'Other'];
  static const banks = ['ABA', 'ACLEDA', 'Wing', 'Canadia', 'Other'];

  static String digits(String s) => s.replaceAll(RegExp(r'\D'), '');

  String get phoneDigits => digits(phone.text);
  String get phoneKey => '$phoneCode$phoneDigits';
  bool get phoneVerified => verifiedPhone != null && verifiedPhone == phoneKey;
  String get storePhoneDigits => digits(storePhone.text);
  String get accountDigits => digits(account.text);

  String get bankLabel => bank == 'Other' ? bankOther.text.trim() : '${bank ?? ''} Bank';

  /// "08:00 – 21:00" (or null when open 24 hours — caller shows the label).
  String? get hoursText => allDay ? null : '${hm(opens)} – ${hm(closes)}';

  static String hm(TimeOfDay t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  /// True once the merchant entered or picked anything worth warning about.
  bool get hasData =>
      [ownerName, phone, email, password, confirm, storeName, storePhone, bankOther, holder, account]
          .any((c) => c.text.trim().isNotEmpty) ||
      terms ||
      types.isNotEmpty ||
      address != null ||
      logo != null ||
      cover != null ||
      idFront != null ||
      idBack != null ||
      licence != null ||
      bank != null;

  void dispose() {
    for (final c in [ownerName, phone, email, password, confirm, storeName, storePhone, bankOther, holder, account]) {
      c.dispose();
    }
  }
}
