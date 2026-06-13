import 'package:flutter/material.dart';

/// Ilovaning markaziy rang palitrasi.
///
/// Barcha ekranlarda shu yerdagi ranglardan foydalanamiz —
/// shunda brendni bir joydan o'zgartirish mumkin bo'ladi.
class AppColors {
  AppColors._(); // Nusxa olishning oldini olamiz (faqat statik a'zolar).

  /// Asosiy brend rangi — "Blue Ceramik" nomidan kelib chiqib ko'k tan
  static const Color primary = Color(0xFF1565C0);
  static const Color primaryDark = Color(0xFF0D47A1);
  static const Color secondary = Color(0xFF26A69A);

  /// Holatlarni bildiruvchi ranglar
  static const Color success = Color(0xFF2E7D32);
  static const Color warning = Color(0xFFF9A825);
  static const Color error = Color(0xFFC62828);

  /// Neytral fon ranglari
  static const Color background = Color(0xFFF5F7FA);
  static const Color surface = Color(0xFFFFFFFF);
}
