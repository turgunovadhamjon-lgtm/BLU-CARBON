import 'package:cloud_firestore/cloud_firestore.dart';

/// `customers` kolleksiyasidagi bitta mijoz/tashkilot hujjati.
///
/// Firestore tuzilishi:
/// ```
/// customers/{customerId} {
///   name:      string     // mijoz yoki tashkilot nomi
///   phone:     string     // telefon (ixtiyoriy)
///   address:   string     // manzil yoki qo'shimcha izoh (ixtiyoriy)
///   createdAt: timestamp
/// }
/// ```
/// Mijozning joriy qarzi alohida saqlanmaydi — u `sales` cheklaridan
/// real vaqtda hisoblanadi (yagona haqiqat manbai chek bo'lsin).
class CustomerModel {
  final String id;
  final String name;
  final String phone;
  final String address;
  final DateTime? createdAt;

  const CustomerModel({
    required this.id,
    required this.name,
    this.phone = '',
    this.address = '',
    this.createdAt,
  });

  factory CustomerModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? <String, dynamic>{};
    return CustomerModel(
      id: doc.id,
      name: data['name'] as String? ?? '',
      phone: data['phone'] as String? ?? '',
      address: data['address'] as String? ?? '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
    );
  }

  /// Firestore'ga yozish uchun map. `id` yozilmaydi — u hujjat id'si.
  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'phone': phone,
      'address': address,
      'createdAt': createdAt != null
          ? Timestamp.fromDate(createdAt!)
          : FieldValue.serverTimestamp(),
    };
  }

  CustomerModel copyWith({
    String? id,
    String? name,
    String? phone,
    String? address,
    DateTime? createdAt,
  }) {
    return CustomerModel(
      id: id ?? this.id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      address: address ?? this.address,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
