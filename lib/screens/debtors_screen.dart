import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/sale_model.dart';
import '../models/user_model.dart';
import '../services/firestore_service.dart';
import '../utils/app_colors.dart';
import '../utils/formatters.dart';
import '../widgets/state_views.dart';

/// Qarzdorlar ekrani: kim qancha qarz — mijoz bo'yicha guruhlangan,
/// har bir chek uchun qarzni (qisman yoki to'liq) yopish imkoni bilan.
///
/// Ro'yxat `hasDebt == true` cheklardan real vaqtda yig'iladi; qarz
/// to'liq yopilganda chek ro'yxatdan o'zi tushib qoladi.
class DebtorsScreen extends StatelessWidget {
  /// To'lovni qabul qilayotgan xodim (tarixga yoziladi).
  final UserModel user;

  const DebtorsScreen({super.key, required this.user});

  /// Cheklarni mijoz bo'yicha guruhlaydi (nomi — ko'rsatish uchun kalit).
  Map<String, List<SaleModel>> _groupByDebtor(List<SaleModel> sales) {
    final groups = <String, List<SaleModel>>{};
    for (final sale in sales) {
      groups.putIfAbsent(sale.displayCustomer, () => []).add(sale);
    }
    return groups;
  }

  @override
  Widget build(BuildContext context) {
    final service = FirestoreService();
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Qarzdorlar')),
      body: StreamBuilder<List<SaleModel>>(
        stream: service.streamDebtSales(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return ErrorState(message: mapFirestoreError(snapshot.error!));
          }
          if (!snapshot.hasData) return const LoadingView();

          final sales = snapshot.data!;
          if (sales.isEmpty) {
            return const EmptyState(
              icon: Icons.task_alt,
              title: 'Ochiq qarzlar yo‘q',
              subtitle: 'Barcha qarzlar yopilgan yoki hali qarzga '
                  'sotuv qilinmagan.',
            );
          }

          final groups = _groupByDebtor(sales);
          // Eng katta qarzdor tepada tursin
          final debtors = groups.entries.toList()
            ..sort((a, b) {
              final aSum = a.value
                  .fold<double>(0, (acc, s) => acc + s.debtRemaining);
              final bSum = b.value
                  .fold<double>(0, (acc, s) => acc + s.debtRemaining);
              return bSum.compareTo(aSum);
            });

          final totalDebt =
              sales.fold<double>(0, (acc, s) => acc + s.debtRemaining);

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 700),
              child: ListView(
                padding: const EdgeInsets.all(12),
                children: [
                  // ----- Umumiy xulosa -----
                  Card(
                    color: theme.colorScheme.errorContainer,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _SummaryItem(
                            label: 'Qarzdorlar',
                            value: '${debtors.length} ta',
                          ),
                          _SummaryItem(
                            label: 'Jami ochiq qarz',
                            value: Formatters.price(totalDebt),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),

                  // ----- Qarzdorlar (guruhlangan) -----
                  for (final debtor in debtors)
                    _DebtorTile(
                      name: debtor.key,
                      sales: debtor.value,
                      user: user,
                      service: service,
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

/// Bitta qarzdor: nomi, jami qoldiq va cheklar ro'yxati.
class _DebtorTile extends StatelessWidget {
  final String name;
  final List<SaleModel> sales;
  final UserModel user;
  final FirestoreService service;

  const _DebtorTile({
    required this.name,
    required this.sales,
    required this.user,
    required this.service,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final totalRemaining =
        sales.fold<double>(0, (acc, s) => acc + s.debtRemaining);
    // Mijoz telefoni — cheklardagi birinchi to'ldirilgan nusxadan
    final phone = sales
        .map((s) => s.customerPhone)
        .firstWhere((p) => p.isNotEmpty, orElse: () => '');

    return Card(
      child: ExpansionTile(
        shape: const Border(),
        leading: CircleAvatar(
          backgroundColor: theme.colorScheme.errorContainer,
          child: const Icon(Icons.person_outline, color: AppColors.error),
        ),
        title: Text(
          name,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: Text(
          phone.isNotEmpty
              ? '${Formatters.phone(phone)} • ${sales.length} ta chek'
              : '${sales.length} ta chek',
        ),
        trailing: Text(
          Formatters.price(totalRemaining),
          style: const TextStyle(
            color: AppColors.error,
            fontWeight: FontWeight.bold,
            fontSize: 15,
          ),
        ),
        children: [
          for (final sale in sales)
            ListTile(
              dense: true,
              title: Text(
                sale.createdAt != null
                    ? 'Chek: ${Formatters.dateTime(sale.createdAt!)}'
                    : 'Chek',
              ),
              subtitle: Text(
                'Qarz: ${Formatters.number(sale.debtAmount)}'
                '${sale.debtPaid > 0 ? ' • To‘langan: ${Formatters.number(sale.debtPaid)}' : ''}',
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    Formatters.price(sale.debtRemaining),
                    style: const TextStyle(
                      color: AppColors.error,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.tonal(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 36),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                    ),
                    onPressed: () => showDialog<void>(
                      context: context,
                      builder: (_) => _PayDebtDialog(
                        sale: sale,
                        user: user,
                        service: service,
                      ),
                    ),
                    child: const Text('To‘lash'),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Qarz to'lovini qabul qilish dialogi: summa kiritish (qoldiqdan
/// oshmaydi), oldingi to'lovlar tarixi va tasdiqlash.
class _PayDebtDialog extends StatefulWidget {
  final SaleModel sale;
  final UserModel user;
  final FirestoreService service;

  const _PayDebtDialog({
    required this.sale,
    required this.user,
    required this.service,
  });

  @override
  State<_PayDebtDialog> createState() => _PayDebtDialogState();
}

class _PayDebtDialogState extends State<_PayDebtDialog> {
  late final TextEditingController _amountCtrl;
  String? _errorText;
  bool _isSaving = false;

  double get _remaining => widget.sale.debtRemaining;

  @override
  void initState() {
    super.initState();
    // Qulaylik: odatda qarz to'liq yopiladi — qoldiq oldindan to'ldirilgan
    _amountCtrl = TextEditingController(text: _remaining.round().toString());
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    super.dispose();
  }

  Future<void> _pay() async {
    final amount =
        double.tryParse(_amountCtrl.text.replaceAll(' ', '')) ?? 0;

    // Mijoz tomonidagi tezkor tekshiruv (server tranzaksiyasi ham bor)
    if (amount <= 0) {
      setState(() => _errorText = 'Summa kiriting');
      return;
    }
    if (amount > _remaining + 0.01) {
      setState(
        () => _errorText =
            'Qoldiq ${Formatters.number(_remaining)} so‘m — oshib ketdi',
      );
      return;
    }

    setState(() {
      _isSaving = true;
      _errorText = null;
    });

    try {
      await widget.service.payDebt(
        saleId: widget.sale.id,
        amount: amount,
        receiver: widget.user,
      );
      if (!mounted) return;
      final fullyPaid = amount >= _remaining - 0.01;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            fullyPaid
                ? 'Qarz to‘liq yopildi ✓'
                : 'Qabul qilindi: ${Formatters.price(amount)}',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _errorText =
            e is DataException ? e.message : mapFirestoreError(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final sale = widget.sale;

    return AlertDialog(
      title: const Text('Qarz to‘lovi'),
      content: SizedBox(
        width: 380,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              sale.customerPhone.isNotEmpty
                  ? '${sale.displayCustomer} • ${Formatters.phone(sale.customerPhone)}'
                  : sale.displayCustomer,
              style: theme.textTheme.titleSmall,
            ),
            const SizedBox(height: 4),
            Text(
              'Qoldiq: ${Formatters.price(_remaining)}',
              style: const TextStyle(
                color: AppColors.error,
                fontWeight: FontWeight.bold,
              ),
            ),

            // ----- Oldingi to'lovlar -----
            if (sale.debtPayments.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text('Oldingi to‘lovlar:', style: theme.textTheme.bodySmall),
              for (final p in sale.debtPayments)
                Text(
                  '• ${p.paidAt != null ? Formatters.dateTime(p.paidAt!) : '—'}'
                  ' — ${Formatters.price(p.amount)} (${p.receivedBy})',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
            ],
            const SizedBox(height: 14),

            // ----- Summa -----
            TextField(
              controller: _amountCtrl,
              enabled: !_isSaving,
              autofocus: true,
              keyboardType: TextInputType.number,
              // Faqat raqam: manfiy ham, harf ham kiritib bo'lmaydi
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: InputDecoration(
                labelText: 'To‘lov summasi (so‘m)',
                prefixIcon: const Icon(Icons.payments_outlined),
                errorText: _errorText,
              ),
              onSubmitted: (_) => _pay(),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed:
              _isSaving ? null : () => Navigator.of(context).pop(),
          child: const Text('Bekor qilish'),
        ),
        FilledButton(
          onPressed: _isSaving ? null : _pay,
          child: _isSaving
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Qabul qilish'),
        ),
      ],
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
            color: theme.colorScheme.onErrorContainer,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onErrorContainer,
          ),
        ),
      ],
    );
  }
}
