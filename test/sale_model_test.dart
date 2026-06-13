// Aralash to'lov (SaleModel.payments) logikasi testlari.

import 'package:flutter_test/flutter_test.dart';

import 'package:blue_ceramik/models/sale_model.dart';

void main() {
  group('Aralash to‘lov', () {
    test('stsenariy: 200 000 karta + 300 000 naqd = 500 000 jami', () {
      final payments = {
        PaymentType.naqd: 300000.0,
        PaymentType.plastik: 200000.0,
        PaymentType.qarz: 0.0,
      };

      expect(SaleModel.paymentsTotal(payments), 500000);
      // Yig'indi chek jamiga teng — sotuvni yakunlash mumkin
      expect((SaleModel.paymentsTotal(payments) - 500000).abs() < 0.01, true);
    });

    test('yetishmasa yoki ortiqcha bo‘lsa — teng emas', () {
      final less = {PaymentType.naqd: 400000.0};
      final more = {PaymentType.naqd: 600000.0};

      expect(SaleModel.paymentsTotal(less) < 500000, true);
      expect(SaleModel.paymentsTotal(more) > 500000, true);
    });

    test('qarz qismi hasDebt va debtAmount’da ko‘rinadi', () {
      final sale = SaleModel(
        id: 's1',
        sellerId: 'u1',
        sellerName: 'Sotuvchi',
        items: const [],
        totalAmount: 500000,
        payments: const {
          PaymentType.naqd: 300000,
          PaymentType.plastik: 0,
          PaymentType.qarz: 200000,
        },
        customerName: 'Karim aka',
        customerPhone: '998901234567',
      );

      expect(sale.hasDebt, true);
      expect(sale.debtAmount, 200000);

      // Firestore'ga to'g'ri shaklda yoziladi
      final map = sale.toMap();
      expect(map['payments'], {'naqd': 300000, 'plastik': 0, 'qarz': 200000});
      expect(map['hasDebt'], true);
      expect(map['customerName'], 'Karim aka');
      expect(map['customerPhone'], '998901234567');
    });

    test('parsePayments: yangi formatdagi xaritani o‘qiydi', () {
      final payments = SaleModel.parsePayments(
        {'naqd': 100000, 'plastik': 200000, 'qarz': 200000},
      );

      expect(payments[PaymentType.naqd], 100000);
      expect(payments[PaymentType.plastik], 200000);
      expect(payments[PaymentType.qarz], 200000);
    });

    test('qarz qoldig‘i: qisman to‘lov va to‘liq yopilish', () {
      SaleModel sale(double paid) => SaleModel(
            id: 's1',
            sellerId: 'u1',
            sellerName: 'Sotuvchi',
            items: const [],
            totalAmount: 500000,
            payments: const {
              PaymentType.naqd: 300000,
              PaymentType.plastik: 0,
              PaymentType.qarz: 200000,
            },
            customerName: 'Karim aka',
            debtPaid: paid,
          );

      // Hali to'lanmagan: hammasi ochiq
      expect(sale(0).debtRemaining, 200000);
      expect(sale(0).hasOpenDebt, true);

      // Qisman to'langan
      expect(sale(150000).debtRemaining, 50000);
      expect(sale(150000).hasOpenDebt, true);

      // To'liq yopilgan: ro'yxatdan tushadi, lekin chekda qarz tarixi qoladi
      final closed = sale(200000);
      expect(closed.debtRemaining, 0);
      expect(closed.hasOpenDebt, false);
      expect(closed.hasDebt, true); // chekning qarz qismi bor edi
      expect(closed.toMap()['hasDebt'], false); // Firestore flagi o'chadi
    });

    test('DebtPayment toMap/fromMap aylanishi', () {
      final now = DateTime(2026, 6, 12, 14, 30);
      final payment = DebtPayment(
        amount: 50000,
        paidAt: now,
        receivedBy: 'Sotuvchi Ali',
      );

      final restored = DebtPayment.fromMap(payment.toMap());
      expect(restored.amount, 50000);
      expect(restored.paidAt, now);
      expect(restored.receivedBy, 'Sotuvchi Ali');
    });

    test('parsePayments: ESKI hujjat (bitta paymentType) ham o‘qiladi', () {
      // payments maydoni yo'q — butun summa eski usulga yoziladi
      final payments = SaleModel.parsePayments(
        null,
        legacyType: 'plastik',
        legacyTotal: 750000,
      );

      expect(payments[PaymentType.plastik], 750000);
      expect(payments[PaymentType.naqd], 0);
      expect(payments[PaymentType.qarz], 0);
    });
  });
}
