import 'dart:async';

import 'package:flutter/foundation.dart';

import 'mock_data.dart';
import 'models.dart';

/// App-wide mock state (front-end only). Every screen listens to
/// [MerchantStore.instance] with a ListenableBuilder.
class MerchantStore extends ChangeNotifier {
  MerchantStore._() {
    // Accept timers tick down once a second, like the Figma "Accept in 0:45".
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }
  static final instance = MerchantStore._();

  late final Timer _timer;
  final orders = Mock.orders();
  final products = Mock.products();
  final notices = Mock.notices();

  // ── Store availability ────────────────────────────────────────
  StoreStatus status = StoreStatus.open;
  String pausedFor = ''; // "30 min", "Until I resume"
  String closedReason = '';

  void pauseOrders(String duration) {
    status = StoreStatus.paused;
    pausedFor = duration;
    notifyListeners();
  }

  void closeStore(String reason) {
    status = StoreStatus.closed;
    closedReason = reason;
    notifyListeners();
  }

  void reopen() {
    status = StoreStatus.open;
    pausedFor = '';
    closedReason = '';
    notifyListeners();
  }

  // ── Orders ────────────────────────────────────────────────────
  List<MerchantOrder> byStatus(OrderStatus s) => orders.where((o) => o.status == s).toList();
  List<MerchantOrder> get pending => byStatus(OrderStatus.pending);
  int count(OrderStatus s) => orders.where((o) => o.status == s).length;
  int get todayOrders => orders.where((o) => o.status != OrderStatus.rejected).length;
  MerchantOrder? order(String id) => orders.where((o) => o.id == id).firstOrNull;

  /// Accept → Preparing. Out-of-stock lines are refunded (recorded on the
  /// order). An order with nothing left to make can't be accepted — use
  /// [reject] instead. Returns false when nothing changed.
  bool accept(String id) {
    final o = order(id);
    if (o == null || o.status != OrderStatus.pending || o.availableLines == 0) return false;
    o
      ..status = OrderStatus.preparing
      ..isNew = false
      ..acceptWithin = 0
      ..refundRecorded = o.refund;
    // Ticks only make sense for lines still being made.
    o.packed.removeAll(o.outOfStock);
    notifyListeners();
    return true;
  }

  /// Partial fulfilment: [idx] lines can't be made → OUT OF STOCK (refunded on accept).
  void markOutOfStock(String id, Iterable<int> idx) => _set(id, (o) {
        o.outOfStock.addAll(idx);
        o.packed.removeAll(idx);
        if (o.availableLines == 0) o.outOfStock.removeAll(idx); // never 0 items
      });

  /// Undo out of stock for one line (still pending) — ticks it again.
  void backInStock(String id, int i) => _set(id, (o) {
        if (o.status != OrderStatus.pending) return;
        o.outOfStock.remove(i);
        o.packed.add(i);
      });

  void reject(String id, String reason) => _set(id, (o) {
        o.status = OrderStatus.rejected;
        o.rejectReason = reason;
      });

  void markReady(String id) => _set(id, (o) => o.status = OrderStatus.ready);
  void handOver(String id) => _set(id, (o) => o.status = OrderStatus.pickedUp);
  void complete(String id) => _set(id, (o) => o.status = OrderStatus.completed);
  void printTicket(String id, {int copies = 1, required String at, String printer = 'Kitchen printer'}) => _set(id, (o) {
        o.ticketPrinted = true;
        o.ticketPrintedAt = at;
        o.ticketCopies = copies;
        o.ticketPrinter = printer;
        o.ticketPrints++;
      });
  void reportProblem(String id, String problem) => _set(id, (o) => o.problem = problem);

  void _set(String id, void Function(MerchantOrder) f) {
    final o = order(id);
    if (o == null) return;
    f(o);
    notifyListeners();
  }

  void _tick() {
    var changed = false;
    for (final o in orders) {
      if (o.status == OrderStatus.pending && o.acceptWithin > 0) {
        o.acceptWithin--;
        changed = true;
      }
    }
    if (changed) notifyListeners();
  }

  // ── Sales (Figma MD1) ─────────────────────────────────────────
  static const commissionRate = 0.15;
  double get grossToday => 486.20;
  double get commissionToday => double.parse((grossToday * commissionRate).toStringAsFixed(2));
  double get netToday => grossToday - commissionToday;

  // ── Products ──────────────────────────────────────────────────
  Product? product(String id) => products.where((p) => p.id == id).firstOrNull;
  List<String> get categories => {for (final p in products) p.category}.toList();

  void addProduct(Product p) {
    products.insert(0, p);
    notifyListeners();
  }

  void updateProduct(Product p, void Function(Product) f) {
    f(p);
    if (p.status == ProductStatus.soldOut && p.stock > 0) p.status = ProductStatus.active;
    notifyListeners();
  }

  void deleteProduct(String id) {
    products.removeWhere((p) => p.id == id);
    notifyListeners();
  }

  void setStock(String id, int stock) {
    final p = product(id);
    if (p == null) return;
    p.stock = stock;
    if (stock == 0) {
      p.status = ProductStatus.soldOut;
    } else if (p.status == ProductStatus.soldOut) {
      p.status = ProductStatus.active;
    }
    notifyListeners();
  }

  // ── Notifications ─────────────────────────────────────────────
  int get unreadCount => notices.where((n) => n.unread).length;

  void markRead(String id) {
    for (final n in notices) {
      if (n.id == id) n.unread = false;
    }
    notifyListeners();
  }

  void markAllRead() {
    for (final n in notices) {
      n.unread = false;
    }
    notifyListeners();
  }

  /// Lets screens refresh after editing a model in place.
  void touch() => notifyListeners();

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }
}

/// "0:45"
String mmss(int seconds) => '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';

/// "$12.40", "$2,318.40"
String money(double v) {
  final neg = v < 0;
  final parts = v.abs().toStringAsFixed(2).split('.');
  final whole = parts[0].replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');
  return '${neg ? '−' : ''}\$$whole.${parts[1]}';
}
