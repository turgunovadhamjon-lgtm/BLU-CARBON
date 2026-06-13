import 'package:firebase_auth/firebase_auth.dart';

/// Firebase Authentication bilan ishlovchi xizmat.
///
/// Kirish (login), chiqish (logout) va joriy foydalanuvchi holatini
/// kuzatishni shu yer orqali bajaramiz. Shunda Firebase API'si butun
/// ilovaga tarqalmaydi, faqat shu klassda jamlanadi.
class AuthService {
  // Lazy: Firebase'ga faqat metod chaqirilganda murojaat qilamiz
  // (shunda obyektni Firebase init'siz ham yaratib bo'ladi — masalan testda).
  FirebaseAuth get _auth => FirebaseAuth.instance;

  /// Auth holati o'zgarganda (kirdi/chiqdi) xabar beruvchi oqim.
  /// `AuthGate` shu oqimni tinglab, ekranni almashtiradi.
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  /// Hozir kirgan foydalanuvchi (yoki `null`).
  User? get currentUser => _auth.currentUser;

  /// Email va parol orqali tizimga kirish.
  ///
  /// Muvaffaqiyatli bo'lsa `User` qaytadi; aks holda tushunarli
  /// o'zbekcha xato matni bilan `AuthException` tashlanadi.
  Future<User?> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      return credential.user;
    } on FirebaseAuthException catch (e) {
      throw AuthException(_mapError(e.code));
    }
  }

  /// ⚠️ VAQTINCHALIK (faqat test): yangi akkaunt yaratish.
  ///
  /// `kEnableSelfRegister` flag o'chirilganda bu metod ham olib
  /// tashlanishi mumkin — uni faqat RegisterScreen ishlatadi.
  Future<User?> signUp({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      return credential.user;
    } on FirebaseAuthException catch (e) {
      throw AuthException(_mapError(e.code));
    }
  }

  /// Tizimdan chiqish.
  Future<void> signOut() => _auth.signOut();

  /// Firebase xato kodlarini foydalanuvchiga tushunarli matnga aylantiradi.
  String _mapError(String code) {
    switch (code) {
      case 'invalid-email':
        return 'Email manzili noto‘g‘ri.';
      case 'user-disabled':
        return 'Bu foydalanuvchi bloklangan.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Email yoki parol noto‘g‘ri.';
      case 'email-already-in-use':
        return 'Bu email allaqachon ro‘yxatdan o‘tgan.';
      case 'weak-password':
        return 'Parol juda kuchsiz (kamida 6 belgi bo‘lsin).';
      case 'too-many-requests':
        return 'Juda ko‘p urinish. Birozdan so‘ng qayta urinib ko‘ring.';
      case 'network-request-failed':
        return 'Internet aloqasi yo‘q.';
      default:
        return 'Kirishda xatolik yuz berdi. Qayta urinib ko‘ring.';
    }
  }
}

/// Auth xatosini foydalanuvchiga ko'rsatish uchun oddiy istisno turi.
class AuthException implements Exception {
  final String message;
  AuthException(this.message);

  @override
  String toString() => message;
}
