import 'package:flutter/material.dart';

import '../../core/i18n/tr.dart';
import '../../data/merchant_store.dart';

/// Promotions (Figma MQ3 / MQ4 / MQ7) — mock state, front-end only.

enum PromoType { percent, amount, freeDelivery, buyXGetY }

enum PromoStatus { active, scheduled, paused, ended }

/// Buy X get Y reward options (MQ4d chips).
enum PromoReward { cheapestFree, sameFree, halfThird }

/// What a promotion applies to: the whole menu, one category, or picked items.
const String scopeWholeMenu = 'Whole menu';
const String scopeItems = 'items';

class Promotion {
  Promotion({
    required this.id,
    required this.name,
    required this.type,
    required this.start,
    this.end,
    this.value = 0,
    this.minOrder = 0,
    this.scope = scopeWholeMenu,
    List<String>? itemIds,
    this.limit = 0,
    this.cap100 = false,
    this.buyQty = 2,
    this.getQty = 1,
    this.reward = PromoReward.cheapestFree,
    this.status = PromoStatus.scheduled,
    this.days,
    this.hours,
    this.appliesNote,
    this.orders = 0,
    this.sales = 0,
    this.discount = 0,
    List<int>? chart,
    List<String>? chartLabels,
    this.trend,
    this.insight,
    this.newCustomers = 0,
    this.icon,
    this.userCreated = false,
  })  : itemIds = itemIds ?? [],
        chart = chart ?? [],
        chartLabels = chartLabels ?? [];

  final String id;
  String name;
  PromoType type;

  /// % for [PromoType.percent]; $ for amount; $ covered for free delivery.
  double value;
  double minOrder;

  /// [scopeWholeMenu], a category name ("Cakes"), or [scopeItems].
  String scope;
  List<String> itemIds;
  DateTime start;
  DateTime? end; // null = no end date

  /// Uses per customer; 0 = unlimited.
  int limit;
  bool cap100;
  int buyQty, getQty;
  PromoReward reward;
  PromoStatus status;

  /// Recurring window on seeded deals: "Mon–Fri" + "14:00–17:00".
  String? days, hours;

  /// Seeded "Applies to" text ("All pastries · 8 items"); translated.
  String? appliesNote;

  int orders;
  double sales, discount;
  List<int> chart;
  List<String> chartLabels;
  String? trend, insight;
  int newCustomers;
  IconData? icon;

  /// Created in the app (amber icon tile, "1 use per customer" line).
  bool userCreated;

  /// Just published — NEW pill + highlight on MQ3.
  bool isNew = false;

  /// Started with "Start now" (MQ7b live).
  bool startedNow = false;
  DateTime? endedAt;

  bool get live => status == PromoStatus.active || status == PromoStatus.paused;

  Promotion copy(String newId) => Promotion(
        id: newId,
        name: name,
        type: type,
        start: start,
        end: end,
        value: value,
        minOrder: minOrder,
        scope: scope,
        itemIds: [...itemIds],
        limit: limit,
        cap100: cap100,
        buyQty: buyQty,
        getQty: getQty,
        reward: reward,
        icon: icon,
      );
}

class PromotionsState extends ChangeNotifier {
  PromotionsState._();
  static final instance = PromotionsState._();

  /// Mock clock: Fri 25 Sep 2026, 18:00 (Figma "Starts in 1 day 14 hours").
  static final DateTime now = DateTime(2026, 9, 25, 18, 0);

  int _seq = 10;

  final List<Promotion> promotions = [
    Promotion(
      id: 'pr1',
      name: '10% off all pastries',
      type: PromoType.percent,
      value: 10,
      scope: 'Pastries',
      appliesNote: 'All pastries · 8 items',
      days: 'Mon–Fri',
      hours: '14:00–17:00',
      start: DateTime(2026, 9, 14, 0, 0),
      end: DateTime(2026, 9, 30, 23, 59),
      status: PromoStatus.active,
      orders: 38,
      sales: 412.60,
      discount: 41.26,
      chart: [5, 7, 6, 9, 11, 0, 0],
      chartLabels: ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'],
      trend: '+22% vs last week',
      insight: 'Pastry sales between 14:00 and 17:00 are up 22% since this deal started. Every \$1 of discount brought in \$10 of sales.',
    ),
    Promotion(
      id: 'pr2',
      name: 'Free delivery over \$15',
      type: PromoType.freeDelivery,
      value: 2.00,
      minOrder: 15,
      start: DateTime(2026, 10, 1, 0, 0),
      end: DateTime(2026, 10, 7, 23, 59),
      status: PromoStatus.scheduled,
    ),
    Promotion(
      id: 'pr3',
      name: 'Buy 2 croissants, get 1 free',
      type: PromoType.buyXGetY,
      buyQty: 2,
      getQty: 1,
      scope: scopeItems,
      itemIds: ['p1', 'p2', 'p3'],
      appliesNote: 'Croissants · 3 items',
      start: DateTime(2026, 9, 14, 0, 0),
      end: DateTime(2026, 9, 20, 23, 59),
      limit: 1,
      status: PromoStatus.ended,
      orders: 64,
      sales: 486.40,
      discount: 32.00,
      chart: [6, 8, 7, 9, 11, 18, 5],
      chartLabels: ['14', '15', '16', '17', '18', '19', '20'],
      trend: '+31% croissant sales',
      insight: 'Best day was Sat 19 Sep with 18 orders. Weekend runs of this deal work best for you.',
      newCustomers: 19,
      icon: Icons.card_giftcard_outlined,
    )..endedAt = DateTime(2026, 9, 20, 23, 59),
  ];

  Promotion? byId(String id) => promotions.where((p) => p.id == id).firstOrNull;

  List<Promotion> get active => promotions.where((p) => p.live).toList();
  List<Promotion> get scheduled => promotions.where((p) => p.status == PromoStatus.scheduled).toList()
    ..sort((a, b) => a.start.compareTo(b.start));
  List<Promotion> get ended => promotions.where((p) => p.status == PromoStatus.ended).toList()
    ..sort((a, b) => (b.endedAt ?? b.start).compareTo(a.endedAt ?? a.start));

  String nextId() => 'pr${++_seq}';

  /// Adds a new promotion (scheduled, or active if it starts now).
  void add(Promotion p) {
    p.userCreated = true;
    p.isNew = true;
    if (!p.start.isAfter(now)) {
      p.status = PromoStatus.active;
      p.startedNow = true;
      p.start = now;
    } else {
      p.status = PromoStatus.scheduled;
    }
    promotions.insert(0, p);
    notifyListeners();
  }

  void touch() => notifyListeners();

  void pause(String id) => _set(id, (p) => p.status = PromoStatus.paused);
  void resume(String id) => _set(id, (p) => p.status = PromoStatus.active);

  void startNow(String id) => _set(id, (p) {
        p.status = PromoStatus.active;
        p.startedNow = true;
        p.start = now;
        if (p.orders == 0) _seedToday(p);
      });

  void end(String id) => _set(id, (p) {
        p.status = PromoStatus.ended;
        p.endedAt = now;
        p.isNew = false;
      });

  /// Removes a scheduled promotion; returns its index so it can be restored (Undo).
  int cancel(String id) {
    final i = promotions.indexWhere((p) => p.id == id);
    if (i < 0) return -1;
    promotions.removeAt(i);
    notifyListeners();
    return i;
  }

  void restore(Promotion p, int index) {
    promotions.insert(index.clamp(0, promotions.length), p);
    notifyListeners();
  }

  /// Drops the NEW highlight (called when MQ3 closes; no notify).
  void clearNew() {
    for (final p in promotions) {
      p.isNew = false;
    }
  }

  void _set(String id, void Function(Promotion p) f) {
    final p = byId(id);
    if (p == null) return;
    f(p);
    notifyListeners();
  }

  /// Mock "so far today" numbers for a deal that just went live (MQ7 end sheets).
  void _seedToday(Promotion p) {
    if (p.type == PromoType.freeDelivery) {
      p
        ..orders = 4
        ..sales = 86.20
        ..discount = 6.80;
    } else {
      p
        ..orders = 6
        ..sales = 118.40
        ..discount = 17.76;
    }
  }
}

// ── Formatting helpers ─────────────────────────────────────────────
const _wd = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _mo = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
const _months = [
  'January', 'February', 'March', 'April', 'May', 'June',
  'July', 'August', 'September', 'October', 'November', 'December',
];

String weekdayShort(BuildContext c, DateTime d) => tr(c, _wd[d.weekday - 1]);

/// Calendar header letter: "M", "T" … (translated short form in km / zh).
String weekdayLetter(BuildContext c, int i) {
  final key = 'd.${_wd[i]}';
  final t = tr(c, key);
  return t == key ? _wd[i][0] : t;
}

String monthYear(BuildContext c, DateTime d) => '${tr(c, _months[d.month - 1])} ${d.year}';

/// "Sat 26 Sep"
String fmtDay(BuildContext c, DateTime d) => '${weekdayShort(c, d)} ${d.day} ${tr(c, _mo[d.month - 1])}';

/// "30 Sep"
String fmtDayShort(BuildContext c, DateTime d) => '${d.day} ${tr(c, _mo[d.month - 1])}';

/// "08:00"
String fmtTime(DateTime d) => '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

/// "Sat 26 Sep · 08:00"
String fmtDayTime(BuildContext c, DateTime d) => '${fmtDay(c, d)} · ${fmtTime(d)}';

/// "Sat 26 Sep, 08:00"
String fmtDayTimeComma(BuildContext c, DateTime d) => '${fmtDay(c, d)}, ${fmtTime(d)}';

bool sameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

/// Money without trailing ".00" for headlines: "$2", "$2.50".
String moneyShort(double v) => v == v.roundToDouble() ? '\$${v.toInt()}' : money(v);

String pctText(double v) => '${v == v.roundToDouble() ? v.toInt() : v}%';

String limitText(BuildContext c, int limit) => switch (limit) {
      0 => tr(c, 'Unlimited'),
      1 => tr(c, '1 use'),
      _ => trn(c, '{n} uses', {'n': limit}),
    };

String limitPerCustomer(BuildContext c, int limit) =>
    limit == 1 ? tr(c, '1 use per customer') : trn(c, '{n} uses per customer', {'n': limit});

/// Items in scope, from the menu.
int scopeCount(Promotion p) {
  final products = MerchantStore.instance.products;
  if (p.scope == scopeItems) return p.itemIds.length;
  if (p.scope == scopeWholeMenu) return products.length;
  return products.where((x) => x.category == p.scope).length;
}

/// "Cakes", "3 items", "everything" — used inside offer headlines.
String scopeWord(BuildContext c, Promotion p) {
  if (p.scope == scopeItems) return trn(c, '{n} items', {'n': p.itemIds.length});
  if (p.scope == scopeWholeMenu) return tr(c, 'everything');
  return tr(c, p.scope);
}

/// Details row "Applies to": "Cakes · 6 items", "Whole menu", "3 items".
String appliesText(BuildContext c, Promotion p) {
  if (p.appliesNote != null) return tr(c, p.appliesNote!);
  if (p.scope == scopeWholeMenu) return tr(c, 'Whole menu');
  if (p.scope == scopeItems) return trn(c, '{n} items', {'n': p.itemIds.length});
  return '${tr(c, p.scope)} · ${trn(c, '{n} items', {'n': scopeCount(p)})}';
}

/// Customer-facing headline: "15% off Cakes", "$2 off Cakes", "Free delivery over $15", "Buy 2 Pastries, get 1 free".
String offerText(BuildContext c, Promotion p) => switch (p.type) {
      PromoType.percent => trn(c, '{v} off {s}', {'v': pctText(p.value), 's': scopeWord(c, p)}),
      PromoType.amount => trn(c, '{v} off {s}', {'v': moneyShort(p.value), 's': scopeWord(c, p)}),
      PromoType.freeDelivery => p.minOrder > 0
          ? trn(c, 'Free delivery over {m}', {'m': moneyShort(p.minOrder)})
          : tr(c, 'Free delivery'),
      PromoType.buyXGetY => p.reward == PromoReward.halfThird
          ? trn(c, 'Buy {x} {s}, get the next one 50% off', {'x': p.buyQty, 's': scopeWord(c, p)})
          : trn(c, 'Buy {x} {s}, get {y} free', {'x': p.buyQty, 's': scopeWord(c, p), 'y': p.getQty}),
    };

/// Details row "Type".
String typeText(BuildContext c, Promotion p) => switch (p.type) {
      PromoType.percent => '${tr(c, '% off')} · ${pctText(p.value)}',
      PromoType.amount => '${tr(c, '\$ off')} · ${money(p.value)}',
      PromoType.freeDelivery => '${tr(c, 'Free delivery')} · ${trn(c, 'you cover up to {v}', {'v': money(p.value)})}',
      PromoType.buyXGetY => '${tr(c, 'Buy X get Y')} · ${trn(c, 'buy {x}, get {y} free', {'x': p.buyQty, 'y': p.getQty})}',
    };

/// "Sat 26 Sep – Sun 27 Sep" / "from Sat 26 Sep"
String rangeText(BuildContext c, Promotion p) => p.end == null
    ? trn(c, 'from {d}', {'d': fmtDay(c, p.start)})
    : '${fmtDay(c, p.start)} – ${fmtDay(c, p.end!)}';

/// Second line on the MQ3 card.
String cardSubtitle(BuildContext c, Promotion p) {
  switch (p.status) {
    case PromoStatus.ended:
      final at = p.endedAt ?? p.end ?? p.start;
      if (sameDay(at, PromotionsState.now)) {
        return p.chart.isEmpty && p.orders == 0
            ? tr(c, 'Ended today · ran early')
            : trn(c, 'Ended today · {n} orders', {'n': p.orders});
      }
      return trn(c, 'Ended {d} · {n} orders', {'d': fmtDay(c, at), 'n': p.orders});
    case PromoStatus.scheduled:
    case PromoStatus.active:
    case PromoStatus.paused:
      if (p.days != null) {
        final until = p.end == null ? '' : ' · ${trn(c, 'until {d}', {'d': fmtDayShort(c, p.end!)})}';
        return '${tr(c, p.days!)} · ${p.hours ?? ''}$until';
      }
      if (!p.userCreated && p.status == PromoStatus.scheduled) {
        final week = p.end != null && p.end!.difference(p.start).inDays >= 6 ? ' · ${tr(c, 'all week')}' : '';
        return '${trn(c, 'Starts {d}', {'d': fmtDay(c, p.start)})}$week';
      }
      final min = p.minOrder > 0 && p.type != PromoType.freeDelivery ? ' · ${trn(c, 'min. {m}', {'m': moneyShort(p.minOrder)})}' : '';
      return '${offerText(c, p)} · ${rangeText(c, p)}$min';
  }
}

/// Days until the start, for the MQ7 countdown banner.
String startsIn(BuildContext c, DateTime start) {
  final d = start.difference(PromotionsState.now);
  if (d.inDays >= 2) return trn(c, 'Starts in {d} days', {'d': d.inDays});
  if (d.inDays == 1) return trn(c, 'Starts in 1 day {h} hours', {'h': d.inHours - 24});
  if (d.inHours >= 1) return trn(c, 'Starts in {h} hours', {'h': d.inHours});
  return tr(c, 'Starts in under an hour');
}
