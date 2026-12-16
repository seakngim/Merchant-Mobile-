import 'package:flutter/material.dart';

/// Merchant app models — front-end only (mock data, no API).

enum StoreStatus { open, paused, closed }

enum OrderStatus { pending, preparing, ready, pickedUp, completed, rejected }

enum Fulfilment { delivery, pickup }

class OrderLine {
  const OrderLine(this.name, this.qty, this.price, {this.option = ''});
  final String name;
  final int qty;
  final double price; // unit price
  final String option; // "Large · less sugar"
  double get total => price * qty;
}

class MerchantOrder {
  MerchantOrder({
    required this.id,
    required this.customer,
    required this.initials,
    required this.fulfilment,
    required this.distance,
    required this.payment,
    required this.lines,
    required this.placedAt,
    required this.acceptWithin,
    this.note = '',
    this.status = OrderStatus.pending,
    this.rider = '',
    this.phone = '012 345 678',
    this.isNew = false,
    this.deliveryFee = 0,
    this.packagingFee = 0,
  });

  final String id; // "#RA-48231"
  final String customer, initials, distance, payment, note, rider, phone;
  final Fulfilment fulfilment;
  final List<OrderLine> lines;
  final String placedAt; // "09:56"

  /// Charged to the customer on top of the items (0 = not shown).
  final double deliveryFee, packagingFee;

  /// Seconds left to accept when the app starts (counts down in the store).
  int acceptWithin;
  OrderStatus status;
  bool isNew; // NEW (red) vs WAITING (amber) pill
  String rejectReason = '';
  bool ticketPrinted = false;

  /// Last kitchen ticket sent: time ("15:41"), copies and how many times it
  /// was printed (2+ → the paper says REPRINT).
  String ticketPrintedAt = '';

  /// Printer the last ticket went to ('Kitchen printer' / 'Counter printer').
  String ticketPrinter = 'Kitchen printer';
  int ticketCopies = 0;
  int ticketPrints = 0;
  String problem = '';

  /// Item rows the merchant has ticked off (indexes into [lines]). Lives on
  /// the order so the ticks survive New → Preparing → Ready.
  final Set<int> packed = <int>{};

  /// New-order screen has pre-ticked every line once (see NewOrderView).
  bool ticksSeeded = false;

  /// Lines the merchant can't make (OUT OF STOCK): not charged, refunded to
  /// the customer when the order is accepted (partial fulfilment).
  final Set<int> outOfStock = <int>{};

  /// Refund recorded at accept for the out-of-stock lines (0 = none).
  double refundRecorded = 0;

  /// Lines still being made (not out of stock).
  List<int> get availableIdx => [for (var i = 0; i < lines.length; i++) if (!outOfStock.contains(i)) i];
  int get availableLines => availableIdx.length;
  bool get partial => outOfStock.isNotEmpty;

  /// Items being made only (out-of-stock lines excluded).
  double get subtotal => [for (final i in availableIdx) lines[i].total].fold(0.0, (a, b) => a + b);

  /// All ordered items, before any out-of-stock refund.
  double get orderedSubtotal => lines.fold(0.0, (a, l) => a + l.total);

  /// What goes back to the customer for out-of-stock lines.
  double get refund => [for (final i in outOfStock) if (i < lines.length) lines[i].total].fold(0.0, (a, b) => a + b);

  /// "6× Macaron" (out-of-stock lines).
  String get outOfStockSummary => [for (final i in outOfStock.toList()..sort()) if (i < lines.length) '${lines[i].qty}× ${lines[i].name}'].join(' · ');

  /// What the customer pays: items + delivery fee + packaging.
  double get total => subtotal + deliveryFee + packagingFee;
  int get itemCount => lines.fold(0, (a, l) => a + l.qty);

  /// "2× Croissant · 1× Iced latte"
  String get summary => lines.map((l) => '${l.qty}× ${l.name}').join(' · ');
  String get fulfilmentLabel => fulfilment == Fulfilment.delivery ? 'Delivery' : 'Pickup';
}

enum ProductStatus { active, hidden, soldOut }

class ProductSize {
  ProductSize(this.name, this.price);
  String name;
  double price;
}

class ProductAddOn {
  ProductAddOn(this.name, this.price);
  String name;
  double price;
}

/// One product photo (mock: emoji on a tint, or a bundled asset).
class ProductImage {
  const ProductImage(this.emoji, this.tint, [this.asset, this.crop, this.turns = 0]);
  final String emoji;
  final Color tint;
  final String? asset;

  /// Area kept by the crop step (fractions 0–1 of the full photo); null = whole photo.
  final Rect? crop;

  /// Quarter turns from the crop step's Rotate.
  final int turns;
}

class Product {
  Product({
    required this.id,
    required this.name,
    required this.category,
    required this.price,
    required this.stock,
    this.maxStock = 40,
    this.status = ProductStatus.active,
    this.emoji = '🥐',
    this.tint = const Color(0xFFFDE7C7),
    this.asset,
    this.description = '',
    this.oldPrice,
    this.soldToday = 0,
    this.lowStockAt = 5,
    List<ProductSize>? sizes,
    List<ProductAddOn>? addOns,
    this.draft = false,
    List<ProductImage>? photos,
  })  : photos = photos ?? [],
        sizes = sizes ?? [],
        addOns = addOns ?? [];

  final String id;
  String name, category, description, emoji;
  double price;
  double? oldPrice;
  int stock, maxStock, soldToday, lowStockAt;
  ProductStatus status;
  Color tint;

  /// Optional bundled image (assets/products/…). Falls back to [emoji].
  String? asset;
  List<ProductSize> sizes;

  /// All photos, cover first. Empty = only the cover ([emoji]/[tint]/[asset]).
  List<ProductImage> photos;
  List<ProductAddOn> addOns;
  bool draft;

  bool get lowStock => status == ProductStatus.active && stock > 0 && stock <= lowStockAt;
  bool get soldOut => status == ProductStatus.soldOut || stock == 0;
}

enum NoticeKind { order, stock, payment, review, store }

class MerchantNotice {
  MerchantNotice({
    required this.id,
    required this.kind,
    required this.title,
    required this.body,
    required this.time,
    this.unread = true,
    this.orderId,
    this.productId,
  });
  final String id;
  final NoticeKind kind;
  String title, body, time;
  bool unread;
  final String? orderId, productId;
}
