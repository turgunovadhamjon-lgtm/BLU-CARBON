// Savat (CartController) logikasi testlari — Firestore'siz, sof Dart.

import 'package:flutter_test/flutter_test.dart';

import 'package:blue_ceramik/models/product_model.dart';
import 'package:blue_ceramik/services/cart_controller.dart';

/// Test uchun mahsulot yasovchi yordamchi.
ProductModel _product(String id, {int stock = 10, double price = 1000}) {
  return ProductModel(
    id: id,
    name: 'Mahsulot $id',
    categoryId: 'cat1',
    origin: ProductOrigin.zavod,
    quantity: stock,
    costPrice: price / 2,
    salePrice: price,
  );
}

void main() {
  group('CartController', () {
    test('qo‘shish miqdor va summani to‘g‘ri hisoblaydi', () {
      final cart = CartController();
      final p1 = _product('a', price: 1000);
      final p2 = _product('b', price: 2500);

      expect(cart.add(p1), isTrue);
      expect(cart.add(p1), isTrue);
      expect(cart.add(p2), isTrue);

      expect(cart.totalCount, 3);
      expect(cart.totalAmount, 2 * 1000 + 2500);
      expect(cart.quantityOf('a'), 2);
    });

    test('ombor qoldig‘idan oshirib qo‘shib bo‘lmaydi', () {
      final cart = CartController();
      final p = _product('a', stock: 2);

      expect(cart.add(p), isTrue);
      expect(cart.add(p), isTrue);
      expect(cart.add(p), isFalse); // 3-dona — omborda yo'q
      expect(cart.quantityOf('a'), 2);
    });

    test('kamaytirish 0 ga tushganda qator o‘chadi', () {
      final cart = CartController();
      final p = _product('a');

      cart.add(p);
      cart.decrement('a');

      expect(cart.isEmpty, isTrue);
      expect(cart.quantityOf('a'), 0);
    });

    test('clear savatni tozalaydi', () {
      final cart = CartController();
      cart.add(_product('a'));
      cart.add(_product('b'));

      cart.clear();

      expect(cart.isEmpty, isTrue);
      expect(cart.totalAmount, 0);
    });
  });
}
