// Dashboard statistikasi (SalesStats) testlari — sof Dart, Firestore'siz.

import 'package:flutter_test/flutter_test.dart';

import 'package:blue_ceramik/models/sale_model.dart';
import 'package:blue_ceramik/utils/sales_stats.dart';

/// Test uchun chek yasovchi yordamchi.
SaleModel _sale({
  required double total,
  required Map<PaymentType, double> payments,
  List<SaleItem> items = const [],
  String seller = 'Ali',
  double debtPaid = 0,
  DateTime? createdAt,
}) {
  return SaleModel(
    id: 's',
    sellerId: 'u',
    sellerName: seller,
    items: items,
    totalAmount: total,
    payments: payments,
    debtPaid: debtPaid,
    createdAt: createdAt,
  );
}

SaleItem _item(String id, {double price = 1000, double cost = 600, int qty = 1}) {
  return SaleItem(
    productId: id,
    productName: 'Mahsulot $id',
    unitPrice: price,
    unitCost: cost,
    quantity: qty,
    lineTotal: price * qty,
  );
}

void main() {
  group('SalesStats.fromSales', () {
    test('tushum, foyda va o‘rtacha chek', () {
      final stats = SalesStats.fromSales([
        // 2 dona × (1000-600) = 800 foyda
        _sale(
          total: 2000,
          payments: const {PaymentType.naqd: 2000},
          items: [_item('a', qty: 2)],
        ),
        // 1 dona × (5000-3000) = 2000 foyda
        _sale(
          total: 5000,
          payments: const {PaymentType.plastik: 5000},
          items: [_item('b', price: 5000, cost: 3000)],
        ),
      ]);

      expect(stats.saleCount, 2);
      expect(stats.revenue, 7000);
      expect(stats.profit, 800 + 2000);
      expect(stats.avgCheck, 3500);
    });

    test('to‘lov taqsimoti va ochiq qarz', () {
      final stats = SalesStats.fromSales([
        _sale(
          total: 500000,
          payments: const {
            PaymentType.naqd: 300000,
            PaymentType.qarz: 200000,
          },
          debtPaid: 50000, // 150 000 hali ochiq
        ),
      ]);

      expect(stats.paymentTotals[PaymentType.naqd], 300000);
      expect(stats.paymentTotals[PaymentType.qarz], 200000);
      expect(stats.paymentTotals[PaymentType.plastik], 0);
      expect(stats.openDebt, 150000);
    });

    test('eng ko‘p sotilganlar dona bo‘yicha saralanadi', () {
      final stats = SalesStats.fromSales([
        _sale(
          total: 0,
          payments: const {},
          items: [_item('a', qty: 1), _item('b', qty: 5)],
        ),
        _sale(
          total: 0,
          payments: const {},
          items: [_item('b', qty: 2), _item('c', qty: 4)],
        ),
      ]);

      expect(stats.topProducts.first.productId, 'b'); // 7 dona
      expect(stats.topProducts.first.quantity, 7);
      expect(stats.topProducts[1].productId, 'c'); // 4 dona
    });

    test('sotuvchilar bo‘yicha tushum', () {
      final stats = SalesStats.fromSales([
        _sale(total: 1000, payments: const {}, seller: 'Ali'),
        _sale(total: 2000, payments: const {}, seller: 'Vali'),
        _sale(total: 500, payments: const {}, seller: 'Ali'),
      ]);

      expect(stats.sellerRevenue['Ali'], 1500);
      expect(stats.sellerRevenue['Vali'], 2000);
    });
  });

  test('dailyRevenue: kunlarga taqsim, bo‘sh kunlar 0', () {
    final now = DateTime(2026, 6, 12);
    final daily = SalesStats.dailyRevenue(
      [
        _sale(total: 100, payments: const {}, createdAt: DateTime(2026, 6, 12, 10)),
        _sale(total: 200, payments: const {}, createdAt: DateTime(2026, 6, 12, 18)),
        _sale(total: 50, payments: const {}, createdAt: DateTime(2026, 6, 10)),
        // Davrdan tashqarida — hisobga kirmaydi
        _sale(total: 999, payments: const {}, createdAt: DateTime(2026, 6, 1)),
      ],
      days: 7,
      now: now,
    );

    expect(daily.length, 7);
    expect(daily.first.day, DateTime(2026, 6, 6)); // eng eskisi birinchi
    expect(daily.last.day, DateTime(2026, 6, 12));
    expect(daily.last.revenue, 300); // bugun: 100 + 200
    expect(daily[4].revenue, 50); // 10-iyun
    expect(daily[1].revenue, 0); // sotuvsiz kun
  });
}
