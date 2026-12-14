import 'package:flutter/material.dart';

import 'models.dart';
import 'merchant_account.dart';

/// Sample data that matches the Figma frames (Hera Co. Bakery, Wed 23 Sep).
abstract final class Mock {
  // The signed-in store (see merchant_account.dart).
  static String get storeName => Accounts.current.storeName;
  static String get storeShort => Accounts.current.storeShort;
  static String get storeInitials => Accounts.current.initials;
  static String get area => Accounts.current.area;
  static const today = 'Wed 23 Sep';
  static const hours = '08:00 – 21:00';
  static String get ownerName => Accounts.current.ownerName;
  static const payoutAccount = 'ABA ••• 7710';

  static List<MerchantOrder> orders() => [
        MerchantOrder(
          id: '#RA-48231',
          customer: 'Sophea K.',
          initials: 'SK',
          fulfilment: Fulfilment.delivery,
          distance: '1.2 km',
          payment: 'Cash',
          placedAt: '09:56',
          acceptWithin: 45,
          isNew: true,
          note: 'Please warm the croissants.',
          // Figma MO1: $10.00 items + $1.50 delivery + $0.90 packaging = $12.40.
          lines: const [OrderLine('Croissant', 2, 3.50), OrderLine('Iced latte', 1, 3.00, option: 'Less ice')],
          deliveryFee: 1.50,
          packagingFee: 0.90,
        ),
        MerchantOrder(
          id: '#RA-48229',
          customer: 'Dara M.',
          initials: 'DM',
          fulfilment: Fulfilment.pickup,
          distance: 'Red Ant rider',
          payment: 'Paid online',
          placedAt: '09:49',
          acceptWithin: 92,
          rider: 'Dara Sok',
          // Figma MO1: $32.00 + $6.90 = $38.90.
          lines: const [OrderLine('Birthday cake (M)', 1, 32.00, option: 'Write “Happy birthday Lina”'), OrderLine('Macaron', 6, 1.15, option: 'Mixed flavours')],
        ),
        MerchantOrder(
          id: '#RA-48227',
          customer: 'Vannak S.',
          initials: 'VS',
          fulfilment: Fulfilment.delivery,
          distance: '3.4 km',
          payment: 'ABA Pay',
          placedAt: '09:55',
          acceptWithin: 130,
          lines: const [OrderLine('Pain au chocolat', 3, 3.2667)],
        ),
        // Preparing (4)
        for (final (i, c) in const [('#RA-48225', 'Lina T.'), ('#RA-48223', 'Rith S.'), ('#RA-48221', 'Chenda M.'), ('#RA-48219', 'Bopha N.')].indexed)
          MerchantOrder(
            id: c.$1,
            customer: c.$2,
            initials: c.$2.split(' ').map((w) => w[0]).join(),
            fulfilment: i.isEven ? Fulfilment.delivery : Fulfilment.pickup,
            distance: i.isEven ? '${1 + i}.${i + 3} km' : 'Red Ant rider',
            payment: i == 1 ? 'Cash' : 'Paid online',
            placedAt: '09:${30 + i * 4}',
            acceptWithin: 0,
            status: OrderStatus.preparing,
            lines: [OrderLine(const ['Almond croissant', 'Red velvet slice', 'Cinnamon roll', 'Iced latte'][i], 1 + i % 2, const [3.50, 5.00, 3.20, 2.50][i])],
          ),
        // Ready (2)
        for (final (i, c) in const [('#RA-48217', 'Sreymom K.'), ('#RA-48215', 'Piseth L.')].indexed)
          MerchantOrder(
            id: c.$1,
            customer: c.$2,
            initials: c.$2.split(' ').map((w) => w[0]).join(),
            fulfilment: Fulfilment.delivery,
            distance: '${2 + i}.1 km',
            payment: 'Paid online',
            placedAt: '09:1${i * 4}',
            acceptWithin: 0,
            status: OrderStatus.ready,
            rider: i == 0 ? 'Dara Sok' : 'Vuthy P.',
            lines: [OrderLine(i == 0 ? 'Chocolate croissant' : 'Cheesecake slice', 2, i == 0 ? 3.80 : 4.80)],
          ),
        // Completed (15)
        for (var i = 0; i < 15; i++)
          MerchantOrder(
            id: '#RA-${48213 - i * 2}',
            customer: const ['Kanha P.', 'Dalin S.', 'Nary C.', 'Sothy V.', 'Mony R.'][i % 5],
            initials: const ['KP', 'DS', 'NC', 'SV', 'MR'][i % 5],
            fulfilment: i % 3 == 0 ? Fulfilment.pickup : Fulfilment.delivery,
            distance: '${1 + i % 4}.${i % 9} km',
            payment: i % 2 == 0 ? 'Paid online' : 'Cash',
            placedAt: '0${8 + i ~/ 8}:${(i * 7 % 60).toString().padLeft(2, '0')}',
            acceptWithin: 0,
            status: OrderStatus.completed,
            lines: [OrderLine(const ['Croissant', 'Almond croissant', 'Macaron', 'Iced latte', 'Cinnamon roll'][i % 5], 1 + i % 3, const [3.00, 3.50, 1.20, 2.50, 3.20][i % 5])],
          ),
      ];

  static List<Product> products() => [
        // Pastries · 4
        Product(id: 'p1', name: 'Almond croissant', category: 'Pastries', price: 3.50, stock: 27, emoji: '🥐', soldToday: 18,
            description: 'Twice-baked butter croissant filled with almond frangipane and topped with toasted flaked almonds.',
            sizes: [ProductSize('Single', 3.50), ProductSize('Box of 4', 12.80)], addOns: [ProductAddOn('Warm it up', 0), ProductAddOn('Extra almond cream', 0.50)]),
        Product(id: 'p2', name: 'Croissant', category: 'Pastries', price: 3.00, stock: 3, emoji: '🥐', soldToday: 37, description: 'Classic all-butter croissant, baked every morning at 6 AM.'),
        Product(id: 'p3', name: 'Chocolate croissant', category: 'Pastries', price: 3.80, stock: 18, emoji: '🥐', tint: const Color(0xFFF1DFC9), soldToday: 9),
        Product(id: 'p4', name: 'Cinnamon roll', category: 'Pastries', price: 3.20, stock: 12, emoji: '🥯', soldToday: 6),
        // Cakes · 3
        Product(id: 'p5', name: 'Red velvet slice', category: 'Cakes', price: 5.00, stock: 8, maxStock: 16, emoji: '🍰', tint: const Color(0xFFFBE0E0), soldToday: 4),
        Product(id: 'p6', name: 'Cheesecake slice', category: 'Cakes', price: 4.80, stock: 6, maxStock: 16, emoji: '🍰', tint: const Color(0xFFF7F1E3), soldToday: 3),
        Product(id: 'p7', name: 'Durian layer cake', category: 'Cakes', price: 5.00, stock: 0, maxStock: 12, emoji: '🍰', tint: const Color(0xFFFBF6C9), status: ProductStatus.soldOut, soldToday: 12),
        // Celebration cakes · 2
        Product(id: 'p8', name: 'Birthday cake (M)', category: 'Celebration cakes', price: 31.70, stock: 4, maxStock: 6, emoji: '🎂', tint: const Color(0xFFFCE7F3), soldToday: 1,
            sizes: [ProductSize('Small', 24.00), ProductSize('Medium', 31.70), ProductSize('Large', 42.00)]),
        Product(id: 'p9', name: 'Mango mousse cake', category: 'Celebration cakes', price: 28.00, stock: 3, maxStock: 6, emoji: '🎂', tint: const Color(0xFFFFF1C7)),
        // Sweets · 2
        Product(id: 'p10', name: 'Macaron', category: 'Sweets', price: 1.20, stock: 54, maxStock: 80, emoji: '🍬', tint: const Color(0xFFE0F2FE), soldToday: 22),
        Product(id: 'p11', name: 'Pain au chocolat', category: 'Sweets', price: 3.30, stock: 20, emoji: '🥐', soldToday: 7),
        // Drinks · 3
        Product(id: 'p12', name: 'Iced latte', category: 'Drinks', price: 2.50, stock: 30, emoji: '🧋', tint: const Color(0xFFEFE3D3), soldToday: 15,
            sizes: [ProductSize('Regular', 2.50), ProductSize('Large', 3.20)], addOns: [ProductAddOn('Extra shot', 0.50), ProductAddOn('Oat milk', 0.40)]),
        Product(id: 'p13', name: 'Hot cappuccino', category: 'Drinks', price: 2.80, stock: 30, emoji: '☕', tint: const Color(0xFFEFE3D3), soldToday: 8),
        Product(id: 'p14', name: 'Matcha latte', category: 'Drinks', price: 3.20, stock: 25, emoji: '🍵', tint: const Color(0xFFE3F2DA), status: ProductStatus.hidden),
      ];

  static List<MerchantNotice> notices() => [
        MerchantNotice(id: 'n1', kind: NoticeKind.order, title: 'New order #RA-48231', body: '2× Croissant · 1× Iced latte · \$12.40', time: 'now', orderId: '#RA-48231'),
        MerchantNotice(id: 'n2', kind: NoticeKind.stock, title: 'Croissant is running low', body: '3 left — mark sold out or restock', time: '25m', productId: 'p2'),
        MerchantNotice(id: 'n3', kind: NoticeKind.payment, title: 'Payout sent \$2,105.10', body: 'To ABA ••• 7710 · for 14–20 Sep', time: '1d'),
        MerchantNotice(id: 'n4', kind: NoticeKind.order, title: 'Order #RA-48220 delivered', body: 'Rider Dara Sok · 09:12 · \$18.60', time: '1h', unread: false, orderId: '#RA-48220'),
        MerchantNotice(id: 'n5', kind: NoticeKind.review, title: 'New 5-star review', body: '“Best almond croissant in BKK1!” — Lina T.', time: '2h', unread: false),
        MerchantNotice(id: 'n6', kind: NoticeKind.store, title: 'Opening hours updated', body: 'Mon–Sun 08:00 – 21:00', time: '2d', unread: false),
      ];
}
