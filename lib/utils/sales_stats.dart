import '../models/sale_model.dart';

/// Eng ko'p sotilgan mahsulot (agregat).
class TopProduct {
  final String productId;
  final String name;
  final int quantity;
  final double revenue;

  const TopProduct({
    required this.productId,
    required this.name,
    required this.quantity,
    required this.revenue,
  });
}

/// Sotuvlar ro'yxatidan hisoblangan statistika (Dashboard uchun).
///
/// Sof Dart — Firestore'ga bog'liq emas, shuning uchun unit-test bilan
/// tekshiriladi. Barcha summalar so'mda.
class SalesStats {
  /// Cheklar soni.
  final int saleCount;

  /// Umumiy tushum (cheklar jami summasi).
  final double revenue;

  /// Umumiy foyda: Σ (sotuv narxi − tannarx) × miqdor.
  ///
  /// Eslatma: qarzga sotilgan qism ham foydaga kiradi (hisob-kitob
  /// "sotuv paytida" usulida) — qarz alohida [openDebt]da ko'rinadi.
  final double profit;

  /// To'lov usullari bo'yicha taqsimot.
  final Map<PaymentType, double> paymentTotals;

  /// Shu cheklardagi hali qaytarilmagan qarz.
  final double openDebt;

  /// Eng ko'p sotilganlar (dona bo'yicha, kamayish tartibida).
  final List<TopProduct> topProducts;

  /// Sotuvchi nomi → tushum (kamayish tartibida saralangan emas — UI saralaydi).
  final Map<String, double> sellerRevenue;

  const SalesStats({
    required this.saleCount,
    required this.revenue,
    required this.profit,
    required this.paymentTotals,
    required this.openDebt,
    required this.topProducts,
    required this.sellerRevenue,
  });

  /// O'rtacha chek summasi.
  double get avgCheck => saleCount == 0 ? 0 : revenue / saleCount;

  /// Sotuvlar ro'yxatidan statistikani hisoblaydi.
  factory SalesStats.fromSales(List<SaleModel> sales, {int topLimit = 5}) {
    var revenue = 0.0;
    var profit = 0.0;
    var openDebt = 0.0;
    final paymentTotals = {for (final t in PaymentType.values) t: 0.0};
    final sellerRevenue = <String, double>{};

    // Mahsulot bo'yicha agregat (id → soni/tushumi)
    final productQty = <String, int>{};
    final productRevenue = <String, double>{};
    final productName = <String, String>{};

    for (final sale in sales) {
      revenue += sale.totalAmount;
      openDebt += sale.debtRemaining;
      sellerRevenue[sale.sellerName] =
          (sellerRevenue[sale.sellerName] ?? 0) + sale.totalAmount;

      for (final type in PaymentType.values) {
        paymentTotals[type] =
            paymentTotals[type]! + (sale.payments[type] ?? 0);
      }

      for (final item in sale.items) {
        profit += (item.unitPrice - item.unitCost) * item.quantity;
        productQty[item.productId] =
            (productQty[item.productId] ?? 0) + item.quantity;
        productRevenue[item.productId] =
            (productRevenue[item.productId] ?? 0) + item.lineTotal;
        productName[item.productId] = item.productName;
      }
    }

    final topProducts = productQty.keys
        .map(
          (id) => TopProduct(
            productId: id,
            name: productName[id] ?? '',
            quantity: productQty[id]!,
            revenue: productRevenue[id] ?? 0,
          ),
        )
        .toList()
      ..sort((a, b) => b.quantity.compareTo(a.quantity));

    return SalesStats(
      saleCount: sales.length,
      revenue: revenue,
      profit: profit,
      paymentTotals: paymentTotals,
      openDebt: openDebt,
      topProducts: topProducts.take(topLimit).toList(),
      sellerRevenue: sellerRevenue,
    );
  }

  /// Oxirgi [days] kun uchun kunlik tushum (grafik uchun).
  ///
  /// Natija aynan [days] ta yozuv: eng eskisi birinchi, sotuvsiz kunlar
  /// 0 bilan to'ldirilgan. [now] testlarda vaqtni qotirish uchun.
  static List<({DateTime day, double revenue})> dailyRevenue(
    List<SaleModel> sales, {
    required int days,
    DateTime? now,
  }) {
    final today = now ?? DateTime.now();
    final start = DateTime(today.year, today.month, today.day)
        .subtract(Duration(days: days - 1));

    // kun (yil-oy-kun) → tushum
    final byDay = <DateTime, double>{};
    for (final sale in sales) {
      final created = sale.createdAt;
      if (created == null) continue;
      final day = DateTime(created.year, created.month, created.day);
      byDay[day] = (byDay[day] ?? 0) + sale.totalAmount;
    }

    return [
      for (var i = 0; i < days; i++)
        () {
          final day = start.add(Duration(days: i));
          return (day: day, revenue: byDay[day] ?? 0.0);
        }(),
    ];
  }
}
