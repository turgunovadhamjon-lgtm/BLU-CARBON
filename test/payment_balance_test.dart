// Kassa avto-balans (autoCashAmount) testlari.

import 'package:flutter_test/flutter_test.dart';

import 'package:blue_ceramik/screens/seller_home.dart';

void main() {
  group('autoCashAmount (avto-balans)', () {
    test('stsenariy: jami 150 000, kartaga 30 000 → naqd 120 000', () {
      expect(
        autoCashAmount(total: 150000, card: 30000, debt: 0),
        120000,
      );
    });

    test('karta + qarz aralash: naqd qolgan summani oladi', () {
      expect(
        autoCashAmount(total: 500000, card: 200000, debt: 100000),
        200000,
      );
    });

    test('hech narsa kiritilmagan: hammasi naqd', () {
      expect(autoCashAmount(total: 150000, card: 0, debt: 0), 150000);
    });

    test('karta jamiga teng ("Hammasi karta"): naqd 0', () {
      expect(autoCashAmount(total: 150000, card: 150000, debt: 0), 0);
    });

    test('karta+qarz jamidan oshsa: manfiy emas, 0 (ortiqcha indikatorda)', () {
      expect(
        autoCashAmount(total: 150000, card: 100000, debt: 100000),
        0,
      );
    });
  });
}
