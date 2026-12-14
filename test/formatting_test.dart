import 'package:flutter_test/flutter_test.dart';
import 'package:red_ant_merchant/data/merchant_store.dart';

void main() {
  group('money()', () {
    test('formats two decimals with a dollar sign', () {
      expect(money(12.4), r'$12.40');
      expect(money(0), r'$0.00');
      expect(money(3), r'$3.00');
    });

    test('groups thousands with commas', () {
      expect(money(2318.4), r'$2,318.40');
      expect(money(1234567.891), r'$1,234,567.89');
      expect(money(999.99), r'$999.99');
    });

    test('negative values use the U+2212 minus sign', () {
      expect(money(-5), '−\$5.00');
      expect(money(-2318.4), '−\$2,318.40');
      expect(money(-5).startsWith('-'), isFalse);
    });
  });

  group('mmss()', () {
    test('formats seconds as m:ss', () {
      expect(mmss(0), '0:00');
      expect(mmss(5), '0:05');
      expect(mmss(45), '0:45');
      expect(mmss(60), '1:00');
      expect(mmss(130), '2:10');
    });
  });
}
