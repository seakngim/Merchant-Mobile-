import 'package:flutter_test/flutter_test.dart';
import 'package:red_ant_merchant/core/i18n/dict_auth.dart';
import 'package:red_ant_merchant/core/i18n/dict_common.dart';
import 'package:red_ant_merchant/core/i18n/dict_dashboard.dart';
import 'package:red_ant_merchant/core/i18n/dict_orders.dart';
import 'package:red_ant_merchant/core/i18n/dict_payouts.dart';
import 'package:red_ant_merchant/core/i18n/dict_products.dart';
import 'package:red_ant_merchant/core/i18n/dict_profile.dart';
import 'package:red_ant_merchant/core/i18n/dict_promotions.dart';
import 'package:red_ant_merchant/core/i18n/dict_store.dart';

/// name → (Khmer, Chinese)
const _dicts = <String, (Map<String, String>, Map<String, String>)>{
  'auth': (kmAuth, zhAuth),
  'common': (kmCommon, zhCommon),
  'dashboard': (kmDashboard, zhDashboard),
  'orders': (kmOrders, zhOrders),
  'payouts': (kmPayouts, zhPayouts),
  'products': (kmProducts, zhProducts),
  'profile': (kmProfile, zhProfile),
  'promotions': (kmPromotions, zhPromotions),
  'store': (kmStore, zhStore),
};

void main() {
  for (final MapEntry(key: name, value: (km, zh)) in _dicts.entries) {
    group('dict $name', () {
      test('km and zh have the same keys', () {
        final kmKeys = km.keys.toSet();
        final zhKeys = zh.keys.toSet();
        expect(kmKeys.difference(zhKeys), isEmpty, reason: 'keys missing from zh');
        expect(zhKeys.difference(kmKeys), isEmpty, reason: 'keys missing from km');
      });

      test('no empty keys or values', () {
        for (final (lang, dict) in [('km', km), ('zh', zh)]) {
          for (final e in dict.entries) {
            expect(e.key.trim(), isNotEmpty, reason: '$lang has an empty key');
            expect(e.value.trim(), isNotEmpty, reason: '$lang "${e.key}" is empty');
          }
        }
      });

      test('placeholders like {h} are kept in translations', () {
        final ph = RegExp(r'\{(\w+)\}');
        Set<String> names(String s) => {for (final m in ph.allMatches(s)) m.group(1)!};
        for (final (lang, dict) in [('km', km), ('zh', zh)]) {
          for (final e in dict.entries) {
            expect(names(e.value), names(e.key), reason: '$lang "${e.key}"');
          }
        }
      });
    });
  }
}
