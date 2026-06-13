import 'package:flutter/material.dart';

import '../models/sale_model.dart';
import '../models/user_model.dart';
import '../services/firestore_service.dart';
import '../utils/app_colors.dart';
import '../utils/app_constants.dart';
import '../utils/formatters.dart';
import '../widgets/state_views.dart';

/// Sotuvlar tarixi: cheklar ro'yxati (real vaqtda) va bugungi xulosa.
///
/// Rolga qarab: sotuvchi faqat O'ZINING sotuvlarini ko'radi,
/// admin/direktor — hammasini.
class SalesHistoryScreen extends StatelessWidget {
  final UserModel user;

  const SalesHistoryScreen({super.key, required this.user});

  bool _isToday(DateTime? d) {
    if (d == null) return false;
    final now = DateTime.now();
    return d.year == now.year && d.month == now.month && d.day == now.day;
  }

  /// To'lov taqsimoti matni: "Naqd 300 000 + Karta 200 000".
  /// Faqat noldan katta usullar ko'rsatiladi.
  String _paymentSummary(SaleModel sale) {
    final parts = sale.payments.entries
        .where((e) => e.value > 0)
        .map((e) => '${e.key.shortLabel} ${Formatters.number(e.value)}')
        .toList();
    return parts.isEmpty ? '—' : parts.join(' + ');
  }

  @override
  Widget build(BuildContext context) {
    final service = FirestoreService();
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Sotuvlar tarixi')),
      body: StreamBuilder<List<SaleModel>>(
        stream: service.streamSales(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return ErrorState(message: mapFirestoreError(snapshot.error!));
          }
          if (!snapshot.hasData) return const LoadingView();

          // Sotuvchi faqat o'z cheklari bilan ishlaydi
          final sales = user.role == UserRole.seller
              ? snapshot.data!.where((s) => s.sellerId == user.uid).toList()
              : snapshot.data!;

          if (sales.isEmpty) {
            return const EmptyState(
              icon: Icons.receipt_long_outlined,
              title: 'Sotuvlar yo‘q',
              subtitle: 'Birinchi sotuv qilinganda shu yerda ko‘rinadi.',
            );
          }

          // Bugungi xulosa
          final todaySales = sales.where((s) => _isToday(s.createdAt));
          final todayTotal =
              todaySales.fold<double>(0, (sum, s) => sum + s.totalAmount);

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 700),
              child: ListView(
                padding: const EdgeInsets.all(12),
                children: [
                  // ----- Bugungi xulosa kartasi -----
                  Card(
                    color: theme.colorScheme.primaryContainer,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _SummaryItem(
                            label: 'Bugun cheklar',
                            value: '${todaySales.length} ta',
                          ),
                          _SummaryItem(
                            label: 'Bugungi tushum',
                            value: Formatters.price(todayTotal),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),

                  // ----- Cheklar -----
                  for (final sale in sales)
                    Card(
                      child: ExpansionTile(
                        shape: const Border(), // ochilganda chegara chiqmasin
                        leading: CircleAvatar(
                          backgroundColor: theme.colorScheme.primaryContainer,
                          child: const Icon(Icons.receipt_outlined),
                        ),
                        title: Text(
                          Formatters.price(sale.totalAmount),
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        subtitle: Text(
                          [
                            sale.createdAt != null
                                ? Formatters.dateTime(sale.createdAt!)
                                : '—',
                            // Mijoz tanlangan bo'lsa ko'rsatamiz (umumiy emas)
                            if (sale.customerName.trim().isNotEmpty)
                              sale.customerName,
                            _paymentSummary(sale),
                            // O'z cheklarida sotuvchi nomi ortiqcha
                            if (user.role != UserRole.seller) sale.sellerName,
                          ].join(' • '),
                        ),
                        children: [
                          for (final item in sale.items)
                            ListTile(
                              dense: true,
                              title: Text(item.productName),
                              trailing: Text(
                                '${item.quantity} × '
                                '${Formatters.number(item.unitPrice)} = '
                                '${Formatters.price(item.lineTotal)}',
                              ),
                            ),
                          // Qarz qismi bo'lsa — qarzdor va qarz holati
                          if (sale.hasDebt)
                            ListTile(
                              dense: true,
                              leading: Icon(
                                sale.hasOpenDebt
                                    ? Icons.person_outline
                                    : Icons.task_alt,
                                color: sale.hasOpenDebt
                                    ? AppColors.error
                                    : AppColors.success,
                              ),
                              title: Text(
                                'Qarzdor: ${sale.displayCustomer}'
                                '${sale.customerPhone.isNotEmpty ? ' (${Formatters.phone(sale.customerPhone)})' : ''}',
                              ),
                              trailing: Text(
                                sale.hasOpenDebt
                                    ? 'Qoldiq: ${Formatters.price(sale.debtRemaining)}'
                                    : 'To‘langan ✓',
                                style: TextStyle(
                                  color: sale.hasOpenDebt
                                      ? AppColors.error
                                      : AppColors.success,
                                  fontWeight: FontWeight.bold,
                                ),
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
    );
  }
}

/// Xulosa kartasidagi bitta ko'rsatkich.
class _SummaryItem extends StatelessWidget {
  final String label;
  final String value;

  const _SummaryItem({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Text(
          value,
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
            color: theme.colorScheme.onPrimaryContainer,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onPrimaryContainer,
          ),
        ),
      ],
    );
  }
}
