import 'product_model.dart';

/// Savatdagi bitta qator: mahsulot + tanlangan miqdor.
///
/// Bu Firestore'ga yozilmaydi — faqat kassa ekranining vaqtinchalik
/// holati. Sotuv yakunlanganda [SaleItem]ga aylantiriladi.
class CartItem {
  final ProductModel product;
  final int quantity;

  const CartItem({required this.product, required this.quantity});

  /// Qator summasi (narx × miqdor).
  double get lineTotal => product.salePrice * quantity;

  CartItem copyWith({int? quantity}) {
    return CartItem(product: product, quantity: quantity ?? this.quantity);
  }
}
