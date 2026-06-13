import 'package:flutter/material.dart';

import '../models/sale_model.dart';
import '../services/firestore_service.dart';
import '../utils/app_colors.dart';
import '../utils/formatters.dart';
import '../utils/sales_stats.dart';
import '../widgets/state_views.dart';

/// Hisobot davri.
enum _Period {
  today('Bugun', 1),
  week('7 kun', 7),
  month('30 kun', 30),
  all('Hammasi', null);

  const _Period(this.label, this.days);

  final String label;

  /// Davr uzunligi kunlarda (`null` = cheklanmagan).
  final int? days;

  /// Firestore so'rovi uchun boshlanish sanasi (yarim tundan).
  DateTime? get cutoff {
    final d = days;
    if (d == null) return null;
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day)
        .subtract(Duration(days: d - 1));
  }
}

/// Direktor Dashboard'i: tushum, foyda, to'lov taqsimoti, kunlik
/// grafik, eng ko'p sotilganlar va sotuvchilar reytingi.
///
/// Barcha ko'rsatkichlar tanlangan davr cheklaridan real vaqtda
/// hisoblanadi ([SalesStats] — sof Dart, testlangan).
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final _service = FirestoreService();
  _Period _period = _Period.week;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Dashboard')),
      body: Column(
        children: [
          // ----- Davr tanlash -----
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
            child: SegmentedButton<_Period>(
              segments: _Period.values
                  .map((p) => ButtonSegment(value: p, label: Text(p.label)))
                  .toList(),
              selected: {_period},
              onSelectionChanged: (sel) =>
                  setState(() => _period = sel.first),
            ),
          ),

          // ----- Statistika (davr o'zgarsa so'rov ham o'zgaradi) -----
          Expanded(
            child: StreamBuilder<List<SaleModel>>(
              stream: _service.streamSalesSince(_period.cutoff),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return ErrorState(
                    message: mapFirestoreError(snapshot.error!),
                  );
                }
                if (!snapshot.hasData) return const LoadingView();

                final sales = snapshot.data!;
                if (sales.isEmpty) {
                  return const EmptyState(
                    icon: Icons.insights_outlined,
                    title: 'Bu davrda sotuv yo‘q',
                    subtitle:
                        'Boshqa davrni tanlang yoki sotuvlarni kuting.',
                  );
                }

                final stats = SalesStats.fromSales(sales);

                return Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 800),
                    child: ListView(
                      padding: const EdgeInsets.all(12),
                      children: [
                        // ----- KPI kartalar -----
                        GridView(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          gridDelegate:
                              const SliverGridDelegateWithMaxCrossAxisExtent(
                            maxCrossAxisExtent: 220,
                            mainAxisExtent: 96,
                            crossAxisSpacing: 8,
                            mainAxisSpacing: 8,
                          ),
                          children: [
                            _KpiCard(
                              icon: Icons.payments_outlined,
                              label: 'Tushum',
                              value: Formatters.price(stats.revenue),
                              color: AppColors.primary,
                            ),
                            _KpiCard(
                              icon: Icons.trending_up,
                              label: 'Foyda',
                              value: Formatters.price(stats.profit),
                              color: AppColors.success,
                            ),
                            _KpiCard(
                              icon: Icons.receipt_long_outlined,
                              label: 'Cheklar',
                              value: '${stats.saleCount} ta',
                              color: AppColors.secondary,
                            ),
                            _KpiCard(
                              icon: Icons.calculate_outlined,
                              label: 'O‘rtacha chek',
                              value: Formatters.price(stats.avgCheck),
                              color: AppColors.warning,
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),

                        // ----- Kunlik tushum grafigi (davrli rejimlarda) -----
                        if (_period.days != null && _period.days! > 1)
                          _SectionCard(
                            title:
                                'Kunlik tushum (oxirgi ${_period.days} kun)',
                            child: _DailyBarChart(
                              data: SalesStats.dailyRevenue(
                                sales,
                                days: _period.days!,
                              ),
                            ),
                          ),

                        // ----- To'lov taqsimoti -----
                        _SectionCard(
                          title: 'To‘lov taqsimoti',
                          child: Column(
                            children: [
                              _PaymentRow(
                                label: 'Naqd',
                                amount:
                                    stats.paymentTotals[PaymentType.naqd]!,
                                total: stats.revenue,
                                color: AppColors.success,
                              ),
                              _PaymentRow(
                                label: 'Karta',
                                amount: stats
                                    .paymentTotals[PaymentType.plastik]!,
                                total: stats.revenue,
                                color: AppColors.primary,
                              ),
                              _PaymentRow(
                                label: 'Qarz',
                                amount:
                                    stats.paymentTotals[PaymentType.qarz]!,
                                total: stats.revenue,
                                color: AppColors.error,
                              ),
                              if (stats.openDebt > 0) ...[
                                const Divider(),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    const Text(
                                      'Shundan hali qaytarilmagan:',
                                    ),
                                    Text(
                                      Formatters.price(stats.openDebt),
                                      style: const TextStyle(
                                        color: AppColors.error,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),

                        // ----- Eng ko'p sotilganlar -----
                        if (stats.topProducts.isNotEmpty)
                          _SectionCard(
                            title: 'Eng ko‘p sotilganlar',
                            child: Column(
                              children: [
                                for (var i = 0;
                                    i < stats.topProducts.length;
                                    i++)
                                  _TopProductRow(
                                    rank: i + 1,
                                    product: stats.topProducts[i],
                                  ),
                              ],
                            ),
                          ),

                        // ----- Sotuvchilar reytingi (2+ bo'lsa) -----
                        if (stats.sellerRevenue.length > 1)
                          _SectionCard(
                            title: 'Sotuvchilar bo‘yicha tushum',
                            child: Column(
                              children: [
                                for (final entry in (stats
                                        .sellerRevenue.entries
                                        .toList()
                                      ..sort(
                                        (a, b) =>
                                            b.value.compareTo(a.value),
                                      )))
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 4,
                                    ),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Expanded(
                                          child: Text(
                                            entry.key,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        Text(
                                          Formatters.price(entry.value),
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Bitta KPI ko'rsatkich kartasi.
class _KpiCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _KpiCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              children: [
                Icon(icon, size: 18, color: color),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Sarlavhali bo'lim kartasi.
class _SectionCard extends StatelessWidget {
  final String title;
  final Widget child;

  const _SectionCard({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }
}

/// To'lov usuli qatori: nom, summa va ulush chizig'i.
class _PaymentRow extends StatelessWidget {
  final String label;
  final double amount;
  final double total;
  final Color color;

  const _PaymentRow({
    required this.label,
    required this.amount,
    required this.total,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final share = total <= 0 ? 0.0 : (amount / total).clamp(0.0, 1.0);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(label),
              Text(
                '${Formatters.price(amount)} '
                '(${(share * 100).toStringAsFixed(0)}%)',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ],
          ),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: share,
              minHeight: 6,
              color: color,
              backgroundColor: color.withValues(alpha: 0.12),
            ),
          ),
        ],
      ),
    );
  }
}

/// Eng ko'p sotilgan mahsulot qatori.
class _TopProductRow extends StatelessWidget {
  final int rank;
  final TopProduct product;

  const _TopProductRow({required this.rank, required this.product});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          CircleAvatar(
            radius: 12,
            backgroundColor: theme.colorScheme.primaryContainer,
            child: Text('$rank', style: const TextStyle(fontSize: 12)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(product.name, overflow: TextOverflow.ellipsis),
          ),
          Text(
            '${product.quantity} dona',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(width: 12),
          Text(
            Formatters.price(product.revenue),
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

/// Kunlik tushum ustunli grafigi (tashqi paketsiz, oddiy Container'lar).
class _DailyBarChart extends StatelessWidget {
  final List<({DateTime day, double revenue})> data;

  const _DailyBarChart({required this.data});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final maxRevenue = data.fold<double>(
      0,
      (max, e) => e.revenue > max ? e.revenue : max,
    );
    // 30 kunlik rejimda hamma yorliq sig'maydi — har 5-kunni ko'rsatamiz
    final labelStep = data.length > 10 ? 5 : 1;

    return SizedBox(
      height: 150,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < data.length; i++)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 1.5),
                child: Tooltip(
                  message:
                      '${Formatters.dateTime(data[i].day).split(' ').first}\n'
                      '${Formatters.price(data[i].revenue)}',
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Container(
                        height: maxRevenue <= 0
                            ? 2
                            : 2 + 110 * (data[i].revenue / maxRevenue),
                        decoration: BoxDecoration(
                          color: data[i].revenue > 0
                              ? theme.colorScheme.primary
                              : theme.colorScheme.surfaceContainerHighest,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(3),
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        i % labelStep == 0 ? '${data[i].day.day}' : '',
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
