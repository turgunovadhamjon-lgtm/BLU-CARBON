import 'package:cloud_firestore/cloud_firestore.dart';

/// `categories` kolleksiyasidagi bitta kategoriya hujjati.
///
/// Firestore tuzilishi:
/// ```
/// categories/{categoryId} {
///   name:      string
///   createdAt: timestamp
/// }
/// ```
/// Hujjat id'si modelda `id` sifatida saqlanadi (mapga yozilmaydi).
class CategoryModel {
  final String id;
  final String name;
  final DateTime? createdAt;

  const CategoryModel({
    required this.id,
    required this.name,
    this.createdAt,
  });

  /// Firestore hujjatidan model yasaydi.
  factory CategoryModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? <String, dynamic>{};
    return CategoryModel(
      id: doc.id,
      name: data['name'] as String? ?? '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
    );
  }

  /// Firestore'ga yozish uchun map. `id` yozilmaydi — u hujjat id'si.
  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'createdAt': createdAt != null
          ? Timestamp.fromDate(createdAt!)
          : FieldValue.serverTimestamp(),
    };
  }

  /// Ba'zi maydonlari o'zgartirilgan nusxa qaytaradi (immutable uslub).
  CategoryModel copyWith({String? id, String? name, DateTime? createdAt}) {
    return CategoryModel(
      id: id ?? this.id,
      name: name ?? this.name,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
