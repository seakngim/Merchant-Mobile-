import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:red_ant_merchant/data/models.dart';

Product _product({int stock = 10, int lowStockAt = 5, ProductStatus status = ProductStatus.active, List<ProductImage>? photos}) => Product(
      id: 'x',
      name: 'Test',
      category: 'Pastries',
      price: 1,
      stock: stock,
      lowStockAt: lowStockAt,
      status: status,
      photos: photos,
    );

void main() {
  group('Product', () {
    test('defaults', () {
      final p = _product();
      expect(p.maxStock, 40);
      expect(p.status, ProductStatus.active);
      expect(p.photos, isEmpty);
      expect(p.sizes, isEmpty);
      expect(p.addOns, isEmpty);
      expect(p.draft, isFalse);
      expect(p.asset, isNull);
    });

    test('lowStock only for active products with 1..lowStockAt left', () {
      expect(_product(stock: 3).lowStock, isTrue);
      expect(_product(stock: 5).lowStock, isTrue);
      expect(_product(stock: 6).lowStock, isFalse);
      expect(_product(stock: 0).lowStock, isFalse);
      expect(_product(stock: 3, status: ProductStatus.hidden).lowStock, isFalse);
      expect(_product(stock: 3, status: ProductStatus.soldOut).lowStock, isFalse);
    });

    test('soldOut when status is soldOut or stock is 0', () {
      expect(_product(stock: 0).soldOut, isTrue);
      expect(_product(stock: 4, status: ProductStatus.soldOut).soldOut, isTrue);
      expect(_product(stock: 4).soldOut, isFalse);
    });

    test('keeps the photos list it was given', () {
      const photos = [ProductImage('🥐', Color(0xFFFDE7C7)), ProductImage('🍰', Color(0xFFFBE0E0), 'assets/products/cake.jpg')];
      final p = _product(photos: [...photos]);
      expect(p.photos, hasLength(2));
      expect(p.photos.first.emoji, '🥐');
      expect(p.photos[1].asset, 'assets/products/cake.jpg');
    });
  });

  group('ProductImage', () {
    test('defaults: no asset, whole photo, no rotation', () {
      const img = ProductImage('🥐', Color(0xFFFDE7C7));
      expect(img.asset, isNull);
      expect(img.crop, isNull);
      expect(img.turns, 0);
    });

    test('keeps crop and turns', () {
      const img = ProductImage('🥐', Color(0xFFFDE7C7), null, Rect.fromLTWH(0.1, 0.1, 0.8, 0.8), 1);
      expect(img.crop, const Rect.fromLTWH(0.1, 0.1, 0.8, 0.8));
      expect(img.turns, 1);
    });
  });

  group('MerchantOrder', () {
    test('summary, itemCount and fulfilmentLabel', () {
      final o = MerchantOrder(
        id: '#T-1',
        customer: 'A B.',
        initials: 'AB',
        fulfilment: Fulfilment.pickup,
        distance: '',
        payment: 'Cash',
        placedAt: '10:00',
        acceptWithin: 0,
        lines: const [OrderLine('Croissant', 2, 3.00), OrderLine('Iced latte', 1, 6.40)],
      );
      expect(o.summary, '2× Croissant · 1× Iced latte');
      expect(o.itemCount, 3);
      expect(o.total, closeTo(12.40, 1e-9));
      expect(o.fulfilmentLabel, 'Pickup');
      expect(o.status, OrderStatus.pending);
    });
  });
}
