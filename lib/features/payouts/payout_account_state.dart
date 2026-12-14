import 'dart:async';

import 'package:flutter/material.dart';
import '../../data/merchant_account.dart';

/// Mock payout-account state for MR4–MR7 (front-end only, no API).

/// A bank / wallet the merchant can be paid into (MR5 bank picker).
class PayoutBank {
  const PayoutBank({
    required this.id,
    required this.short,
    required this.name,
    required this.logo,
    required this.logoBg,
    this.logoFg = Colors.white,
    this.logoSize = 12,
  });
  final String id;

  /// Picker label: "ABA", "Wing", "Other" (Other is translated).
  final String short;

  /// Full name: "ABA Bank", "Wing Bank".
  final String name;
  final String logo;
  final Color logoBg, logoFg;
  final double logoSize;
}

const payoutBanks = [
  PayoutBank(id: 'aba', short: 'ABA', name: 'ABA Bank', logo: 'ABA', logoBg: Color(0xFF005D7B)),
  PayoutBank(id: 'acleda', short: 'ACLEDA', name: 'ACLEDA Bank', logo: 'ACLEDA', logoBg: Color(0xFF1B3F94), logoSize: 9),
  PayoutBank(id: 'wing', short: 'Wing', name: 'Wing Bank', logo: 'WING', logoBg: Color(0xFFA6CE39), logoFg: Color(0xFF1F2937), logoSize: 9),
  PayoutBank(id: 'canadia', short: 'Canadia', name: 'Canadia Bank', logo: 'CNB', logoBg: Color(0xFFE31E24)),
  PayoutBank(id: 'prince', short: 'Prince', name: 'Prince Bank', logo: 'PB', logoBg: Color(0xFF0A2C5B)),
  PayoutBank(id: 'other', short: 'Other', name: 'Other bank', logo: '…', logoBg: Color(0xFF94A3B8)),
];

PayoutBank bankById(String id) => payoutBanks.firstWhere((b) => b.id == id, orElse: () => payoutBanks.last);

class PayoutAccount {
  PayoutAccount({required this.id, required this.bankId, required this.number, required this.holder, this.verified = true, this.customBankName});
  final String id, bankId, number, holder;

  /// Name typed by the merchant when the bank is "Other".
  final String? customBankName;
  bool verified;

  PayoutBank get bank => bankById(bankId);
  String get bankName => customBankName ?? bank.name;

  String get last4 {
    final d = number.replaceAll(RegExp(r'\D'), '');
    return d.length <= 4 ? d : d.substring(d.length - 4);
  }

  /// "ABA Bank ••• 7710"
  String get label => '$bankName ••• $last4';
}

enum PayoutFrequency { daily, weekly, monthly }

class PayoutAccountState extends ChangeNotifier {
  PayoutAccountState._();
  static final instance = PayoutAccountState._();

  static String get businessName => Accounts.current.businessName;

  final List<PayoutAccount> accounts = [
    PayoutAccount(id: 'a1', bankId: 'aba', number: '000 337 710', holder: businessName),
    PayoutAccount(id: 'a2', bankId: 'acleda', number: '0001 2033 302', holder: businessName),
  ];

  String currentId = 'a1';
  PayoutFrequency frequency = PayoutFrequency.weekly;

  PayoutAccount get current => accounts.firstWhere((a) => a.id == currentId, orElse: () => accounts.first);
  PayoutAccount? account(String id) {
    for (final a in accounts) {
      if (a.id == id) return a;
    }
    return null;
  }

  void setCurrent(String id) {
    if (account(id) == null) return;
    currentId = id;
    notifyListeners();
  }

  void setFrequency(PayoutFrequency f) {
    frequency = f;
    notifyListeners();
  }

  int _seq = 3;

  /// Adds an account in "verifying" state; the mock bank verifies it after
  /// ~12 s. With [useForPayouts] it becomes the payout account once verified.
  PayoutAccount addAccount({required String bankId, required String number, required String holder, String? customBankName, bool useForPayouts = false}) {
    final a = PayoutAccount(id: 'a${_seq++}', bankId: bankId, number: number, holder: holder, verified: false, customBankName: customBankName);
    accounts.add(a);
    notifyListeners();
    Timer(const Duration(seconds: 12), () {
      a.verified = true;
      if (useForPayouts) currentId = a.id;
      notifyListeners();
    });
    return a;
  }
}
