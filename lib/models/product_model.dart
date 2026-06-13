import 'package:cloud_firestore/cloud_firestore.dart';

import '../utils/app_constants.dart';

/// Mahsulot kelib chiqishi (manbasi).
enum ProductOrigin {
  zavod('Zavodda ishlab chiqarilgan'),
  xitoy('Xitoydan keltirilgan'),
  boshqa('Boshqa manba');

  const ProductOrigin(this.label);

  /// Foydalanuvchiga ko'rsatiladigan o'zbekcha nom.
  final String label;

  /// Firestore'da saqlanadigan kalit ('zavod' | 'xitoy' | 'boshqa').
  String get key => name;

  /// Firestore'dan kelgan matnni enumga aylantiradi.
  /// Noma'lum qiymat kelsa `boshqa` qaytadi.
  static ProductOrigin fromKey(String? value) {
    return ProductOrigin.values.firstWhere(
      (o) => o.key == value,
      orElse: () => ProductOrigin.boshqa,
    );
  }
}

/// `products` kolleksiyasidagi bitta mahsulot hujjati.
///
/// Firestore tuzilishi:
/// ```
/// products/{productId} {
///   name:        string
///   categoryId:  string     // categories hujjatiga havola
///   origin:      string     // 'zavod' | 'xitoy' | 'boshqa'
///   size:        string     // masalan "60x60" (ixtiyoriy, bo'sh bo'lishi mumkin)
///   quantity:    number     // ombordagi qoldiq (dona)
///   costPrice:   number     // tannarx (so'm)
///   salePrice:   number     // sotuv narxi (so'm)
///   description: string     // ixtiyoriy
///   imageUrl:    string     // ixtiyoriy (keyin Firebase Storage ulanadi)
///   barcode:     string     // ixtiyoriy
///   createdAt:   timestamp
///   updatedAt:   timestamp  // har yozuvda server tomonidan yangilanadi
/// }
/// ```
class ProductModel {
  final String id;
  final String name;
  final String categoryId;
  final ProductOrigin origin;
  final String size;
  final int quantity;
  final double costPrice;
  final double salePrice;
  final String description;
  final String imageUrl;
  final String barcode;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const ProductModel({
    required this.id,
    required this.name,
    required this.categoryId,
    required this.origin,
    this.size = '',
    required this.quantity,
    required this.costPrice,
    required this.salePrice,
    this.description = '',
    this.imageUrl = '',
    this.barcode = '',
    this.createdAt,
    this.updatedAt,
  });

  /// Ombor qoldig'i kam qolganmi? (ogohlantirish belgisi uchun)
  bool get isLowStock => quantity < AppConstants.lowStockThreshold;

  /// Firestore hujjatidan model yasaydi.
  factory ProductModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? <String, dynamic>{};
    return ProductModel(
      id: doc.id,
      name: data['name'] as String? ?? '',
      categoryId: data['categoryId'] as String? ?? '',
      origin: ProductOrigin.fromKey(data['origin'] as String?),
      size: data['size'] as String? ?? '',
      quantity: (data['quantity'] as num?)?.toInt() ?? 0,
      costPrice: (data['costPrice'] as num?)?.toDouble() ?? 0,
      salePrice: (data['salePrice'] as num?)?.toDouble() ?? 0,
      description: data['description'] as String? ?? '',
      imageUrl: data['imageUrl'] as String? ?? '',
      barcode: data['barcode'] as String? ?? '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
    );
  }

  /// Firestore'ga yozish uchun map. `id` yozilmaydi — u hujjat id'si.
  /// `updatedAt` har doim server vaqti bilan yangilanadi.
  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'categoryId': categoryId,
      'origin': origin.key,
      'size': size,
      'quantity': quantity,
      'costPrice': costPrice,
      'salePrice': salePrice,
      'description': description,
      'imageUrl': imageUrl,
      'barcode': barcode,
      'createdAt': createdAt != null
          ? Timestamp.fromDate(createdAt!)
          : FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  /// Ba'zi maydonlari o'zgartirilgan nusxa qaytaradi (immutable uslub).
  ProductModel copyWith({
    String? id,
    String? name,
    String? categoryId,
    ProductOrigin? origin,
    String? size,
    int? quantity,
    double? costPrice,
    double? salePrice,
    String? description,
    String? imageUrl,
    String? barcode,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return ProductModel(
      id: id ?? this.id,
      name: name ?? this.name,
      categoryId: categoryId ?? this.categoryId,
      origin: origin ?? this.origin,
      size: size ?? this.size,
      quantity: quantity ?? this.quantity,
      costPrice: costPrice ?? this.costPrice,
      salePrice: salePrice ?? this.salePrice,
      description: description ?? this.description,
      imageUrl: imageUrl ?? this.imageUrl,
      barcode: barcode ?? this.barcode,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
