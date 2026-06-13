import 'package:cloud_firestore/cloud_firestore.dart';

import '../utils/app_constants.dart';

/// `users` kolleksiyasidagi bitta foydalanuvchi hujjatini ifodalaydi.
///
/// Firestore tuzilishi:
/// ```
/// users/{uid} {
///   uid:       string   // Firebase Auth UID (hujjat id bilan bir xil)
///   email:     string
///   fullName:  string
///   role:      string   // 'seller' | 'admin' | 'director'
///   createdAt: timestamp
/// }
/// ```
class UserModel {
  final String uid;
  final String email;
  final String fullName;
  final UserRole role;
  final DateTime? createdAt;

  const UserModel({
    required this.uid,
    required this.email,
    required this.fullName,
    required this.role,
    this.createdAt,
  });

  /// Firestore hujjatidan `UserModel` yasaydi.
  factory UserModel.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? <String, dynamic>{};
    return UserModel(
      uid: doc.id,
      email: data['email'] as String? ?? '',
      // Eski hujjatlarda maydon 'name' deb atalgan bo'lishi mumkin —
      // ikkalasini ham qo'llab-quvvatlaymiz.
      fullName: data['fullName'] as String? ?? data['name'] as String? ?? '',
      role: UserRole.fromKey(data['role'] as String?),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
    );
  }

  /// Firestore'ga yozish uchun map ko'rinishiga aylantiradi.
  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'email': email,
      'fullName': fullName,
      'role': role.key,
      'createdAt': createdAt != null
          ? Timestamp.fromDate(createdAt!)
          : FieldValue.serverTimestamp(),
    };
  }
}
