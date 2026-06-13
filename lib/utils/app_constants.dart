/// Ilova bo'ylab ishlatiladigan o'zgarmas qiymatlar (konstantalar).
///
/// Firestore kolleksiya nomlari va boshqa "sehrli matnlar"ni
/// bitta joyda saqlaymiz — xato yozib qo'yish ehtimoli kamayadi.
class AppConstants {
  AppConstants._();

  /// Ilova nomi (AppBar va login ekranida ko'rsatiladi)
  static const String appName = 'Blue Ceramik';

  // ----- Firestore kolleksiya nomlari -----
  static const String usersCollection = 'users';
  static const String productsCollection = 'products';
  static const String categoriesCollection = 'categories';
  static const String salesCollection = 'sales';
  static const String customersCollection = 'customers';

  /// Mijoz tanlanmagan sotuvda ko'rsatiladigan umumiy nom.
  static const String walkInCustomer = 'Mijoz';

  /// Ombor qoldig'i shu sondan kam bo'lsa "kam qoldi" ogohlantirishi chiqadi.
  static const int lowStockThreshold = 10;
}

/// ⚠️ VAQTINCHALIK — FAQAT TEST UCHUN!
///
/// `true` bo'lsa login ekranida "Ro'yxatdan o'tish" havolasi ko'rinadi va
/// har kim o'zi rol tanlab akkaunt yarata oladi (Firebase Console'siz test
/// foydalanuvchi ochish uchun qulay).
///
/// PRODUCTION'DAN OLDIN `false` QILINSIN — aks holda istalgan odam o'ziga
/// "direktor" roli bilan akkaunt ochishi mumkin! `false` qilinganda havola
/// yo'qoladi; keyin RegisterScreen faylini va firestore.rules'dagi
/// "users create" ruxsatini ham olib tashlash kerak.
const bool kEnableSelfRegister = true;

/// Foydalanuvchi rollari.
///
/// Firestore'dagi `users/{uid}` hujjatining `role` maydoni shu
/// enum qiymatlaridan biriga teng bo'ladi (matn ko'rinishida saqlanadi).
enum UserRole {
  /// Sotuvchi (kassir) — sotuvlarni amalga oshiradi.
  seller,

  /// Admin — mahsulot va kategoriyalarni boshqaradi.
  admin,

  /// Boshliq (direktor) — hisobot va umumiy ko'rsatkichlarni ko'radi.
  director;

  /// Firestore'da saqlanadigan matnli kalit.
  String get key => name; // 'seller', 'admin', 'director'

  /// Foydalanuvchiga ko'rsatish uchun o'zbekcha nom.
  String get label {
    switch (this) {
      case UserRole.seller:
        return 'Sotuvchi';
      case UserRole.admin:
        return 'Admin';
      case UserRole.director:
        return 'Boshliq';
    }
  }

  /// Firestore'dan kelgan matnni `UserRole`ga aylantiradi.
  /// Noma'lum qiymat kelsa, eng kam huquqli `seller` qaytadi.
  static UserRole fromKey(String? value) {
    return UserRole.values.firstWhere(
      (role) => role.key == value,
      orElse: () => UserRole.seller,
    );
  }
}
