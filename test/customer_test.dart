// Mijoz moduli testlari: CustomerModel, telefon formatlash, sotuvga bog'lash.

import 'package:flutter_test/flutter_test.dart';

import 'package:blue_ceramik/models/sale_model.dart';
import 'package:blue_ceramik/utils/formatters.dart';

void main() {
  group('Formatters.phone', () {
    test('12 xonali +998 raqamini guruhlaydi', () {
      expect(Formatters.phone('998901234567'), '+998 90 123 45 67');
    });

    test('9 xonali raqamga +998 qo‘shadi', () {
      expect(Formatters.phone('901234567'), '+998 90 123 45 67');
    });

    test('noma’lum uzunlik o‘z holicha qaytadi', () {
      expect(Formatters.phone('12345'), '12345');
      expect(Formatters.phone(''), '');
    });
  });

  group('Formatters.normalizePhone', () {
    test('belgilarni tozalab, 9 xonaliga +998 qo‘shadi', () {
      expect(Formatters.normalizePhone('90 123 45 67'), '998901234567');
      expect(Formatters.normalizePhone('+998 (90) 123-45-67'), '998901234567');
    });

    test('bo‘sh — bo‘sh qaytadi', () {
      expect(Formatters.normalizePhone(''), '');
      expect(Formatters.normalizePhone('   '), '');
    });
  });

  group('SaleModel mijoz', () {
    test('mijozsiz sotuvda displayCustomer = umumiy "Mijoz"', () {
      const sale = SaleModel(
        id: 's',
        sellerId: 'u',
        sellerName: 'Sotuvchi',
        items: [],
        totalAmount: 1000,
        payments: {PaymentType.naqd: 1000},
      );
      expect(sale.displayCustomer, 'Mijoz');
      expect(sale.toMap()['customerId'], '');
    });

    test('mijoz nomi/telefoni chekда saqlanadi (nusxa)', () {
      const sale = SaleModel(
        id: 's',
        sellerId: 'u',
        sellerName: 'Sotuvchi',
        items: [],
        totalAmount: 1000,
        payments: {PaymentType.naqd: 1000},
        customerId: 'c1',
        customerName: 'Vali aka',
        customerPhone: '998935550011',
      );
      expect(sale.displayCustomer, 'Vali aka');
      final map = sale.toMap();
      expect(map['customerId'], 'c1');
      expect(map['customerName'], 'Vali aka');
      expect(map['customerPhone'], '998935550011');
    });
  });
}
