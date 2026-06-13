// Narx formatlovchisi testlari.

import 'package:flutter_test/flutter_test.dart';

import 'package:blue_ceramik/utils/formatters.dart';

void main() {
  group('Formatters.number', () {
    test('minglik guruhlash', () {
      expect(Formatters.number(0), '0');
      expect(Formatters.number(999), '999');
      expect(Formatters.number(1000), '1 000');
      expect(Formatters.number(150000), '150 000');
      expect(Formatters.number(1500000), '1 500 000');
    });

    test('kasr yaxlitlanadi va manfiy ishlaydi', () {
      expect(Formatters.number(1499.6), '1 500');
      expect(Formatters.number(-25000), '-25 000');
    });
  });

  test('Formatters.price so‘m qo‘shadi', () {
    expect(Formatters.price(150000), '150 000 so‘m');
  });
}
