import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:red_ant_merchant/data/merchant_store.dart';
import 'package:red_ant_merchant/data/mock_data.dart';
import 'package:red_ant_merchant/data/models.dart';

/// MerchantStore is a singleton (with a 1 s accept-countdown timer), so every
/// test starts from fresh mock data and never asserts on `acceptWithin`.
final store = MerchantStore.instance;

void _reset() {
  store.orders
    ..clear()
    ..addAll(Mock.orders());
  store.products
    ..clear()
    ..addAll(Mock.products());
  store.notices
    ..clear()
    ..addAll(Mock.notices());
  store.reopen();
}

void main() {
  setUp(_reset);
  tearDownAll(store.dispose);

  group('mock orders', () {
    test('totals match the Figma frames', () {
      expect(store.order('#RA-48231')!.total, closeTo(12.40, 0.001));
      expect(store.order('#RA-48229')!.total, closeTo(38.90, 0.001));
      expect(store.order('#RA-48227')!.total.toStringAsFixed(2), '9.80');
      expect(money(store.order('#RA-48231')!.total), r'$12.40');
    });

    test('counts by status', () {
      expect(store.count(OrderStatus.pending), 3);
      expect(store.count(OrderStatus.preparing), 4);
      expect(store.count(OrderStatus.ready), 2);
      expect(store.count(OrderStatus.completed), 15);
      expect(store.count(OrderStatus.rejected), 0);
      expect(store.pending.map((o) => o.id), ['#RA-48231', '#RA-48229', '#RA-48227']);
      expect(store.todayOrders, 24);
    });

    test('order ids are unique and unknown ids return null', () {
      final ids = store.orders.map((o) => o.id).toList();
      expect(ids.toSet(), hasLength(ids.length));
      expect(store.order('#RA-00000'), isNull);
    });
  });

  group('order transitions', () {
    test('accept → preparing and clears NEW', () {
      expect(store.order('#RA-48231')!.isNew, isTrue);
      store.accept('#RA-48231');
      final o = store.order('#RA-48231')!;
      expect(o.status, OrderStatus.preparing);
      expect(o.isNew, isFalse);
      expect(store.count(OrderStatus.pending), 2);
      expect(store.count(OrderStatus.preparing), 5);
    });

    test('reject keeps the reason and drops out of todayOrders', () {
      store.reject('#RA-48229', 'Out of stock');
      final o = store.order('#RA-48229')!;
      expect(o.status, OrderStatus.rejected);
      expect(o.rejectReason, 'Out of stock');
      expect(store.todayOrders, 23);
    });

    test('accept → markReady → handOver → complete', () {
      const id = '#RA-48227';
      store.accept(id);
      store.markReady(id);
      expect(store.order(id)!.status, OrderStatus.ready);
      store.handOver(id);
      expect(store.order(id)!.status, OrderStatus.pickedUp);
      store.complete(id);
      expect(store.order(id)!.status, OrderStatus.completed);
      expect(store.count(OrderStatus.completed), 16);
    });

    test('printTicket and reportProblem', () {
      store.printTicket('#RA-48225', at: '10:15');
      store.reportProblem('#RA-48225', 'Item missing');
      expect(store.order('#RA-48225')!.ticketPrinted, isTrue);
      expect(store.order('#RA-48225')!.ticketPrintedAt, '10:15');
      expect(store.order('#RA-48225')!.ticketPrinter, 'Kitchen printer');
      expect(store.order('#RA-48225')!.problem, 'Item missing');
    });

    test('actions on an unknown id do nothing', () {
      store.accept('#RA-00000');
      expect(store.count(OrderStatus.pending), 3);
    });

    test('notifies listeners on change', () {
      var calls = 0;
      void listener() => calls++;
      store.addListener(listener);
      store.accept('#RA-48231');
      store.removeListener(listener);
      expect(calls, greaterThanOrEqualTo(1));
    });
  });

  group('store status', () {
    test('pause, close and reopen', () {
      expect(store.status, StoreStatus.open);

      store.pauseOrders('30 min');
      expect(store.status, StoreStatus.paused);
      expect(store.pausedFor, '30 min');

      store.closeStore('Holiday');
      expect(store.status, StoreStatus.closed);
      expect(store.closedReason, 'Holiday');

      store.reopen();
      expect(store.status, StoreStatus.open);
      expect(store.pausedFor, isEmpty);
      expect(store.closedReason, isEmpty);
    });
  });

  group('products', () {
    test('setStock(0) → soldOut, restock → active', () {
      store.setStock('p1', 0);
      expect(store.product('p1')!.status, ProductStatus.soldOut);
      expect(store.product('p1')!.soldOut, isTrue);

      store.setStock('p1', 12);
      expect(store.product('p1')!.status, ProductStatus.active);
      expect(store.product('p1')!.stock, 12);
      expect(store.product('p1')!.soldOut, isFalse);
    });

    test('setStock does not un-hide a hidden product', () {
      store.setStock('p14', 5);
      expect(store.product('p14')!.status, ProductStatus.hidden);
    });

    test('updateProduct re-activates a sold-out product that has stock', () {
      final p = store.product('p7')!;
      expect(p.status, ProductStatus.soldOut);
      store.updateProduct(p, (p) => p.stock = 6);
      expect(p.status, ProductStatus.active);
    });

    test('low stock from mock data', () {
      expect(store.product('p2')!.lowStock, isTrue); // Croissant · 3 left
      expect(store.product('p1')!.lowStock, isFalse);
    });

    test('categories are unique and in first-seen order', () {
      expect(store.categories, ['Pastries', 'Cakes', 'Celebration cakes', 'Sweets', 'Drinks']);
    });

    test('add and delete product', () {
      final n = store.products.length;
      store.addProduct(Product(id: 'new', name: 'Scone', category: 'Pastries', price: 2.5, stock: 10));
      expect(store.products.first.id, 'new');
      expect(store.products, hasLength(n + 1));
      store.deleteProduct('new');
      expect(store.product('new'), isNull);
      expect(store.products, hasLength(n));
    });

    test('photos list is kept on a Product', () {
      final p = store.product('p1')!;
      expect(p.photos, isEmpty);
      store.updateProduct(p, (p) => p.photos = [
            ProductImage(p.emoji, p.tint),
            const ProductImage('🥯', Color(0xFFF1DFC9), null, null, 2),
          ]);
      expect(store.product('p1')!.photos, hasLength(2));
      expect(store.product('p1')!.photos[1].emoji, '🥯');
      expect(store.product('p1')!.photos[1].turns, 2);
    });
  });

  group('notifications', () {
    test('unreadCount, markRead, markAllRead', () {
      expect(store.unreadCount, 3);
      store.markRead('n1');
      expect(store.unreadCount, 2);
      expect(store.notices.firstWhere((n) => n.id == 'n1').unread, isFalse);
      store.markRead('n1'); // idempotent
      expect(store.unreadCount, 2);
      store.markAllRead();
      expect(store.unreadCount, 0);
    });
  });

  group('sales', () {
    test('commission is 15 % of gross, rounded to cents', () {
      expect(store.commissionToday, closeTo(72.93, 0.001));
      expect(store.netToday, closeTo(store.grossToday - store.commissionToday, 1e-9));
    });
  });

  group('partial fulfilment (out of stock)', () {
    test('out-of-stock line is refunded and excluded from the total', () {
      const id = '#RA-48229';
      store.markOutOfStock(id, [1]); // 6× Macaron
      final o = store.order(id)!;
      expect(o.availableLines, 1);
      expect(o.refund, closeTo(6.90, 0.001));
      expect(o.total, closeTo(32.00, 0.001));
      expect(store.accept(id), isTrue);
      expect(o.status, OrderStatus.preparing);
      expect(o.acceptWithin, 0);
      expect(o.refundRecorded, closeTo(6.90, 0.001));
    });

    test('an order with 0 items left cannot be accepted', () {
      const id = '#RA-48227'; // one line only
      store.markOutOfStock(id, [0]);
      expect(store.order(id)!.availableLines, 1, reason: 'never marks every line out of stock');
      store.order(id)!.outOfStock.add(0);
      expect(store.accept(id), isFalse);
      expect(store.order(id)!.status, OrderStatus.pending);
    });
  });
}
