import 'package:cloud_firestore/cloud_firestore.dart';

import '../utils/app_constants.dart';

/// To'lov turi.
enum PaymentType {
  naqd('Naqd', 'Naqd'),
  plastik('Plastik karta', 'Karta'),
  qarz('Qarz', 'Qarz');

  const PaymentType(this.label, this.shortLabel);

  /// To'liq o'zbekcha nom (forma maydonlari uchun).
  final String label;

  /// Qisqa nom (chek tarixidagi "Naqd 300 000 + Karta 200 000" uchun).
  final String shortLabel;

  /// Firestore'da saqlanadigan kalit ('naqd' | 'plastik' | 'qarz').
  String get key => name;

  static PaymentType fromKey(String? value) {
    return PaymentType.values.firstWhere(
      (t) => t.key == value,
      orElse: () => PaymentType.naqd,
    );
  }
}

/// Qarzning bitta to'lovi (qarzdor pul olib kelganda yoziladi).
///
/// Eslatma: massiv (arrayUnion) ichida serverTimestamp ishlatib
/// bo'lmaydi, shuning uchun [paidAt] mijoz vaqti bilan yoziladi.
class DebtPayment {
  final double amount;
  final DateTime? paidAt;

  /// To'lovni qabul qilgan xodim nomi.
  final String receivedBy;

  const DebtPayment({
    required this.amount,
    required this.paidAt,
    required this.receivedBy,
  });

  factory DebtPayment.fromMap(Map<String, dynamic> map) {
    return DebtPayment(
      amount: (map['amount'] as num?)?.toDouble() ?? 0,
      paidAt: (map['paidAt'] as Timestamp?)?.toDate(),
      receivedBy: map['receivedBy'] as String? ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'amount': amount,
      'paidAt': Timestamp.fromDate(paidAt ?? DateTime.now()),
      'receivedBy': receivedBy,
    };
  }
}

/// Chekdagi bitta qator (sotilgan mahsulot).
///
/// Mahsulot nomi/narxi NUSXA sifatida saqlanadi — mahsulot keyin
/// o'zgartirilsa yoki o'chirilsa ham eski cheklar buzilmaydi.
class SaleItem {
  final String productId;
  final String productName;

  /// Sotuv narxi (chek paytidagi).
  final double unitPrice;

  /// Tannarx nusxasi — keyinchalik direktor hisobotida foydani
  /// (unitPrice - unitCost) hisoblash uchun.
  final double unitCost;
  final int quantity;
  final double lineTotal;

  const SaleItem({
    required this.productId,
    required this.productName,
    required this.unitPrice,
    required this.unitCost,
    required this.quantity,
    required this.lineTotal,
  });

  factory SaleItem.fromMap(Map<String, dynamic> map) {
    return SaleItem(
      productId: map['productId'] as String? ?? '',
      productName: map['productName'] as String? ?? '',
      unitPrice: (map['unitPrice'] as num?)?.toDouble() ?? 0,
      unitCost: (map['unitCost'] as num?)?.toDouble() ?? 0,
      quantity: (map['quantity'] as num?)?.toInt() ?? 0,
      lineTotal: (map['lineTotal'] as num?)?.toDouble() ?? 0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'productId': productId,
      'productName': productName,
      'unitPrice': unitPrice,
      'unitCost': unitCost,
      'quantity': quantity,
      'lineTotal': lineTotal,
    };
  }
}

/// `sales` kolleksiyasidagi bitta sotuv (chek) hujjati.
///
/// Firestore tuzilishi:
/// ```
/// sales/{saleId} {
///   sellerId:    string     // sotuvchi UID (users FK)
///   sellerName:  string     // tezkor ko'rsatish uchun nusxa
///   items:       array      // SaleItem ro'yxati (nusxalar)
///   totalAmount: number     // chek umumiy summasi
///   payments:    map        // ARALASH TO'LOV: usul → summa, masalan
///                           // { naqd: 300000, plastik: 200000, qarz: 0 }
///   hasDebt:     bool       // qarz qismi bormi (qarzdorlar hisobotini
///                           // tez topish uchun alohida belgi)
///   customerId:   string    // mijoz hujjati id (bo'sh = umumiy "Mijoz")
///   customerName: string    // mijoz nomi NUSXASI (mijoz o'chsa ham qoladi)
///   customerPhone: string   // mijoz telefoni nusxasi (chekда ko'rsatish uchun)
///   createdAt:   timestamp  // sotuv vaqti
/// }
/// ```
/// Eski hujjatlar ham o'qiladi: `payments`siz cheklar [parsePayments] orqali,
/// `customerName`siz (lekin `debtorInfo`li) qarz cheklari esa mijoz nomi
/// sifatida `debtorInfo`dan o'qiladi.
class SaleModel {
  final String id;
  final String sellerId;
  final String sellerName;
  final List<SaleItem> items;
  final double totalAmount;

  /// Har bir to'lov usuliga to'g'ri kelgan summa (0 bo'lishi mumkin).
  final Map<PaymentType, double> payments;

  /// Mijoz hujjati id'si (bo'sh = umumiy "Mijoz").
  final String customerId;

  /// Mijoz nomi NUSXASI — mijoz keyin o'chsa/o'zgarsa ham chek o'zgarmaydi.
  final String customerName;

  /// Mijoz telefoni nusxasi (chekда ko'rsatish uchun).
  final String customerPhone;

  /// Qarzdan hozirgacha QAYTARILGAN summa.
  final double debtPaid;

  /// Qarz to'lovlari tarixi (qachon, qancha, kim qabul qilgan).
  final List<DebtPayment> debtPayments;
  final DateTime? createdAt;

  const SaleModel({
    required this.id,
    required this.sellerId,
    required this.sellerName,
    required this.items,
    required this.totalAmount,
    required this.payments,
    this.customerId = '',
    this.customerName = '',
    this.customerPhone = '',
    this.debtPaid = 0,
    this.debtPayments = const [],
    this.createdAt,
  });

  /// Ko'rsatish uchun mijoz nomi: bo'sh bo'lsa umumiy "Mijoz".
  String get displayCustomer =>
      customerName.trim().isEmpty ? AppConstants.walkInCustomer : customerName;

  /// Chekning qarz qismi — dastlabki qarz summasi (so'mda).
  double get debtAmount => payments[PaymentType.qarz] ?? 0;

  /// Chekda qarz qismi bormi (to'langan bo'lsa ham — chek tarixi uchun).
  bool get hasDebt => debtAmount > 0;

  /// Qarzning hali QAYTARILMAGAN qismi.
  double get debtRemaining {
    final remaining = debtAmount - debtPaid;
    return remaining < 0 ? 0 : remaining;
  }

  /// Ochiq (yopilmagan) qarz bormi — qarzdorlar ro'yxati shu bo'yicha.
  /// Firestore'dagi `hasDebt` maydoni aynan shu qiymatni saqlaydi va
  /// qarz to'liq yopilganda `false` ga tushadi.
  bool get hasOpenDebt => debtRemaining > 0.01;

  /// To'lovlar yig'indisi (chek jamiga teng bo'lishi shart).
  static double paymentsTotal(Map<PaymentType, double> payments) {
    return payments.values.fold(0, (acc, v) => acc + v);
  }

  /// Firestore'dagi `payments` xaritasini o'qiydi.
  ///
  /// Eski hujjatlarda `payments` yo'q, faqat `paymentType` bor — bunday
  /// holatda butun summa o'sha bitta usulga yoziladi (orqaga moslik).
  static Map<PaymentType, double> parsePayments(
    Map<String, dynamic>? raw, {
    String? legacyType,
    double legacyTotal = 0,
  }) {
    if (raw != null && raw.isNotEmpty) {
      return {
        for (final type in PaymentType.values)
          type: (raw[type.key] as num?)?.toDouble() ?? 0,
      };
    }
    final legacy = PaymentType.fromKey(legacyType);
    return {
      for (final type in PaymentType.values)
        type: type == legacy ? legacyTotal : 0,
    };
  }

  factory SaleModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? <String, dynamic>{};
    final total = (data['totalAmount'] as num?)?.toDouble() ?? 0;
    // Web'da Firestore xaritani Map<dynamic, dynamic> qilib berishi mumkin
    final rawPayments = data['payments'];
    return SaleModel(
      id: doc.id,
      sellerId: data['sellerId'] as String? ?? '',
      sellerName: data['sellerName'] as String? ?? '',
      items: (data['items'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(SaleItem.fromMap)
          .toList(),
      totalAmount: total,
      payments: parsePayments(
        rawPayments is Map ? Map<String, dynamic>.from(rawPayments) : null,
        legacyType: data['paymentType'] as String?,
        legacyTotal: total,
      ),
      // Orqaga moslik: eski qarz cheklarida mijoz `debtorInfo`da edi.
      customerId: data['customerId'] as String? ?? '',
      customerName: data['customerName'] as String? ??
          data['debtorInfo'] as String? ??
          '',
      customerPhone: data['customerPhone'] as String? ?? '',
      debtPaid: (data['debtPaid'] as num?)?.toDouble() ?? 0,
      debtPayments: (data['debtPayments'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(DebtPayment.fromMap)
          .toList(),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'sellerId': sellerId,
      'sellerName': sellerName,
      'items': items.map((i) => i.toMap()).toList(),
      'totalAmount': totalAmount,
      'payments': {
        for (final entry in payments.entries) entry.key.key: entry.value,
      },
      // Diqqat: Firestore'dagi hasDebt — OCHIQ qarz belgisi (qaytarilmagan
      // qismi bor-yo'qligi); qarz to'liq yopilganda false bo'ladi va chek
      // qarzdorlar ro'yxatidan tushadi.
      'hasDebt': hasOpenDebt,
      'customerId': customerId,
      'customerName': customerName,
      'customerPhone': customerPhone,
      'debtPaid': debtPaid,
      'debtPayments': debtPayments.map((p) => p.toMap()).toList(),
      'createdAt': createdAt != null
          ? Timestamp.fromDate(createdAt!)
          : FieldValue.serverTimestamp(),
    };
  }

  SaleModel copyWith({
    String? id,
    String? sellerId,
    String? sellerName,
    List<SaleItem>? items,
    double? totalAmount,
    Map<PaymentType, double>? payments,
    String? customerId,
    String? customerName,
    String? customerPhone,
    double? debtPaid,
    List<DebtPayment>? debtPayments,
    DateTime? createdAt,
  }) {
    return SaleModel(
      id: id ?? this.id,
      sellerId: sellerId ?? this.sellerId,
      sellerName: sellerName ?? this.sellerName,
      items: items ?? this.items,
      totalAmount: totalAmount ?? this.totalAmount,
      payments: payments ?? this.payments,
      customerId: customerId ?? this.customerId,
      customerName: customerName ?? this.customerName,
      customerPhone: customerPhone ?? this.customerPhone,
      debtPaid: debtPaid ?? this.debtPaid,
      debtPayments: debtPayments ?? this.debtPayments,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
