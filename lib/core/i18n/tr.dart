import 'package:flutter/widgets.dart';

import 'dict_auth.dart';
import 'dict_common.dart';
import 'dict_dashboard.dart';
import 'dict_orders.dart';
import 'dict_products.dart';
import 'dict_payouts.dart';
import 'dict_profile.dart';
import 'dict_promotions.dart';
import 'dict_store.dart';

/// Lightweight UI translation. Keys are the English strings, so any text
/// without a translation simply stays in English.
///
/// Each feature keeps its own dictionary file (dict_*.dart) with two maps:
/// `km<Feature>` and `zh<Feature>`.
String tr(BuildContext context, String en) {
  final code = Localizations.maybeLocaleOf(context)?.languageCode ?? 'en';
  if (code == 'en') return en;
  final d = _dict[code];
  if (d == null) return en;
  return d[en] ?? d[_lowerKeys[code]?[en.toLowerCase()] ?? ''] ?? en;
}

/// Translate a template, then fill its `{name}` slots:
/// `trn(context, 'Accept in {t}', {'t': '0:45'})`.
String trn(BuildContext context, String template, Map<String, Object> args) {
  var s = tr(context, template);
  args.forEach((k, v) => s = s.replaceAll('{$k}', '$v'));
  return s;
}

final Map<String, Map<String, String>> _dict = {
  'km': {...kmCommon, ...kmAuth, ...kmDashboard, ...kmOrders, ...kmProducts, ...kmProfile, ...kmPromotions, ...kmPayouts, ...kmStore},
  'zh': {...zhCommon, ...zhAuth, ...zhDashboard, ...zhOrders, ...zhProducts, ...zhProfile, ...zhPromotions, ...zhPayouts, ...zhStore},
};

final _lowerKeys = <String, Map<String, String>>{
  for (final e in _dict.entries) e.key: {for (final k in e.value.keys) k.toLowerCase(): k},
};

/// Text that translates itself: `T('Accept order')`.
class T extends StatelessWidget {
  const T(this.en, {super.key, this.style, this.maxLines, this.overflow, this.textAlign});
  final String en;
  final TextStyle? style;
  final int? maxLines;
  final TextOverflow? overflow;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) =>
      Text(tr(context, en), style: style, maxLines: maxLines, overflow: overflow, textAlign: textAlign);
}
