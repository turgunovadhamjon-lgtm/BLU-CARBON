import 'package:flutter/foundation.dart';

import '../models/cart_item.dart';
import '../models/product_model.dart';

/// Savat holati (kassa ekrani uchun).
///
/// [ChangeNotifier] — qo'shimcha paket talab qilmaydi; UI
/// `ListenableBuilder` orqali o'zgarishlarni kuzatadi.
class CartController extends ChangeNotifier {
  /// productId → savat qatori
  final Map<String, CartItem> _items = {};

  List<CartItem> get items => List.unmodifiable(_items.values);

  bool get isEmpty => _items.isEmpty;

  /// Savatdagi jami dona soni.
  int get totalCount =>
      _items.values.fold(0, (sum, item) => sum + item.quantity);

  /// Savatning umumiy summasi.
  double get totalAmount =>
      _items.values.fold(0, (sum, item) => sum + item.lineTotal);

  /// Berilgan mahsulotdan savatda nechta borligi.
  int quantityOf(String productId) => _items[productId]?.quantity ?? 0;

  /// Mahsulotdan 1 dona qo'shadi.
  ///
  /// Ombor qoldig'idan oshirib bo'lmaydi — oshsa `false` qaytadi
  /// (UI ogohlantirish ko'rsatadi).
  bool add(ProductModel product) {
    final current = quantityOf(product.id);
    if (current >= product.quantity) return false;
    _items[product.id] = CartItem(product: product, quantity: current + 1);
    notifyListeners();
    return true;
  }

  /// Mahsulotdan 1 dona kamaytiradi; 0 ga tushsa qatorni o'chiradi.
  void decrement(String productId) {
    final item = _items[productId];
    if (item == null) return;
    if (item.quantity <= 1) {
      _items.remove(productId);
    } else {
      _items[productId] = item.copyWith(quantity: item.quantity - 1);
    }
    notifyListeners();
  }

  /// Qatorni butunlay o'chiradi.
  void remove(String productId) {
    if (_items.remove(productId) != null) notifyListeners();
  }

  /// Savatni tozalaydi (sotuv yakunlangach).
  void clear() {
    if (_items.isEmpty) return;
    _items.clear();
    notifyListeners();
  }
}
