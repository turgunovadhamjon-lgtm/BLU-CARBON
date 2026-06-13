/// Sonlarni va narxlarni ko'rsatish uchun formatlovchilar.
///
/// Tashqi paket (intl) ishlatmaymiz — so'm uchun oddiy
/// "minglik ajratish" yetarli: 1500000 → "1 500 000 so‘m".
class Formatters {
  Formatters._();

  /// Sonni minglik guruhlar bilan formatlaydi: 1500000 → "1 500 000".
  /// Kasr qismi yaxlitlanadi (so'mda tiyin ishlatilmaydi).
  static String number(num value) {
    final isNegative = value < 0;
    final digits = value.abs().round().toString();

    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      buffer.write(digits[i]);
      final remaining = digits.length - i - 1; // o'ngda qolgan raqamlar
      if (remaining > 0 && remaining % 3 == 0) buffer.write(' ');
    }
    return '${isNegative ? '-' : ''}$buffer';
  }

  /// Narxni so'mda formatlaydi: 150000 → "150 000 so‘m".
  static String price(num value) => '${number(value)} so‘m';

  /// Sana-vaqtni "12.06.2026 09:05" ko'rinishida formatlaydi.
  static String dateTime(DateTime d) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(d.day)}.${two(d.month)}.${d.year} ${two(d.hour)}:${two(d.minute)}';
  }

  /// Telefon raqamini O'zbekiston formatida ko'rsatadi:
  /// "998901234567" → "+998 90 123 45 67". 12 xonali +998 raqami uchun
  /// guruhlash, boshqa uzunliklarda raqam o'z holicha qaytadi.
  static String phone(String raw) {
    final digits = raw.replaceAll(RegExp(r'\D'), '');
    if (digits.length == 12 && digits.startsWith('998')) {
      final d = digits;
      return '+998 ${d.substring(3, 5)} ${d.substring(5, 8)}'
          ' ${d.substring(8, 10)} ${d.substring(10)}';
    }
    if (digits.length == 9) {
      // Operator kodi bilan: "901234567" → "+998 90 123 45 67"
      return '+998 ${digits.substring(0, 2)} ${digits.substring(2, 5)}'
          ' ${digits.substring(5, 7)} ${digits.substring(7)}';
    }
    return raw.trim();
  }

  /// Telefonni saqlash uchun normallashtiradi: faqat raqamlar, +998 prefiks
  /// bilan. Bo'sh bo'lsa bo'sh qaytaradi. 9 xonali kiritilsa 998 qo'shiladi.
  static String normalizePhone(String raw) {
    var digits = raw.replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) return '';
    if (digits.length == 9) digits = '998$digits';
    return digits;
  }
}
