import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/customer_model.dart';
import '../models/sale_model.dart';
import '../services/firestore_service.dart';
import '../utils/app_colors.dart';
import '../utils/formatters.dart';
import '../widgets/confirm_dialog.dart';
import '../widgets/state_views.dart';

/// Mijozlar ekrani (admin/director): ro'yxat (nom, telefon, ochiq qarz),
/// qo'shish/tahrirlash/o'chirish va qidiruv.
///
/// Ochiq qarz alohida saqlanmaydi — `sales` cheklaridan real vaqtda
/// hisoblanadi (customerId bo'yicha yig'ib).
class CustomersScreen extends StatefulWidget {
  const CustomersScreen({super.key});

  @override
  State<CustomersScreen> createState() => _CustomersScreenState();
}

class _CustomersScreenState extends State<CustomersScreen> {
  final _service = FirestoreService();
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<CustomerModel> _filter(List<CustomerModel> customers) {
    final q = _searchCtrl.text.trim().toLowerCase();
    if (q.isEmpty) return customers;
    final qDigits = q.replaceAll(RegExp(r'\D'), '');
    return customers.where((c) {
      final byName = c.name.toLowerCase().contains(q);
      final byPhone = qDigits.isNotEmpty &&
          c.phone.replaceAll(RegExp(r'\D'), '').contains(qDigits);
      return byName || byPhone;
    }).toList();
  }

  void _showError(Object e) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(e is DataException ? e.message : mapFirestoreError(e)),
        backgroundColor: Theme.of(context).colorScheme.error,
      ),
    );
  }

  /// Qo'shish/tahrirlash formasini ochadi.
  Future<void> _openEditor({CustomerModel? customer}) async {
    final result = await showModalBottomSheet<CustomerModel>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _CustomerForm(customer: customer),
    );
    if (result == null) return;
    try {
      if (customer == null) {
        await _service.addCustomer(result);
      } else {
        await _service.updateCustomer(result.copyWith(id: customer.id));
      }
    } catch (e) {
      _showError(e);
    }
  }

  Future<void> _delete(CustomerModel customer) async {
    final ok = await showConfirmDialog(
      context,
      title: 'Mijozni o‘chirish',
      message: '"${customer.name}" o‘chirilsinmi?',
    );
    if (!ok) return;
    try {
      await _service.deleteCustomer(customer.id);
    } catch (e) {
      _showError(e);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mijozlar')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openEditor(),
        icon: const Icon(Icons.person_add_alt_1),
        label: const Text('Mijoz'),
      ),
      body: StreamBuilder<List<CustomerModel>>(
        stream: _service.streamCustomers(),
        builder: (context, custSnap) {
          if (custSnap.hasError) {
            return ErrorState(message: mapFirestoreError(custSnap.error!));
          }
          if (!custSnap.hasData) return const LoadingView();

          final all = custSnap.data!;
          if (all.isEmpty) {
            return EmptyState(
              icon: Icons.people_outline,
              title: 'Mijozlar yo‘q',
              subtitle: 'Birinchi mijozni qo‘shing yoki kassada sotuv '
                  'paytida qo‘shing.',
              action: FilledButton.icon(
                onPressed: () => _openEditor(),
                icon: const Icon(Icons.add),
                label: const Text('Mijoz qo‘shish'),
              ),
            );
          }

          // Ochiq qarzni cheklardan real vaqtda yig'amiz (customerId → qarz)
          return StreamBuilder<List<SaleModel>>(
            stream: _service.streamDebtSales(),
            builder: (context, debtSnap) {
              final debtByCustomer = <String, double>{};
              for (final sale in debtSnap.data ?? const <SaleModel>[]) {
                if (sale.customerId.isEmpty) continue;
                debtByCustomer[sale.customerId] =
                    (debtByCustomer[sale.customerId] ?? 0) +
                        sale.debtRemaining;
              }

              final customers = _filter(all);

              return Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
                    child: TextField(
                      controller: _searchCtrl,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        hintText: 'Nom yoki telefon bo‘yicha qidirish',
                        prefixIcon: const Icon(Icons.search),
                        suffixIcon: _searchCtrl.text.isEmpty
                            ? null
                            : IconButton(
                                icon: const Icon(Icons.clear),
                                onPressed: () {
                                  _searchCtrl.clear();
                                  setState(() {});
                                },
                              ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: customers.isEmpty
                        ? const EmptyState(
                            icon: Icons.search_off,
                            title: 'Topilmadi',
                            subtitle: 'Boshqa nom yoki telefon bilan qidiring.',
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.fromLTRB(12, 4, 12, 88),
                            itemCount: customers.length,
                            itemBuilder: (context, index) {
                              final c = customers[index];
                              final debt = debtByCustomer[c.id] ?? 0;
                              return Card(
                                child: ListTile(
                                  leading: CircleAvatar(
                                    backgroundColor: Theme.of(context)
                                        .colorScheme
                                        .secondaryContainer,
                                    child: Text(
                                      c.name.isNotEmpty
                                          ? c.name[0].toUpperCase()
                                          : '?',
                                    ),
                                  ),
                                  title: Text(c.name),
                                  subtitle: Text(
                                    [
                                      if (c.phone.isNotEmpty)
                                        Formatters.phone(c.phone),
                                      if (c.address.isNotEmpty) c.address,
                                    ].join(' • '),
                                  ),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      if (debt > 0)
                                        Padding(
                                          padding: const EdgeInsets.only(
                                            right: 4,
                                          ),
                                          child: Text(
                                            Formatters.price(debt),
                                            style: const TextStyle(
                                              color: AppColors.error,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                      IconButton(
                                        tooltip: 'O‘chirish',
                                        icon: Icon(
                                          Icons.delete_outline,
                                          color: Theme.of(context)
                                              .colorScheme
                                              .error,
                                        ),
                                        onPressed: () => _delete(c),
                                      ),
                                    ],
                                  ),
                                  onTap: () => _openEditor(customer: c),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

/// Mijoz qo'shish/tahrirlash formasi (bottom sheet). To'ldirilgan
/// [CustomerModel]ni qaytaradi (bekor qilinса `null`).
class _CustomerForm extends StatefulWidget {
  final CustomerModel? customer;

  const _CustomerForm({this.customer});

  @override
  State<_CustomerForm> createState() => _CustomerFormState();
}

class _CustomerFormState extends State<_CustomerForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _addressCtrl;

  bool get _isEdit => widget.customer != null;

  @override
  void initState() {
    super.initState();
    final c = widget.customer;
    _nameCtrl = TextEditingController(text: c?.name ?? '');
    // Tahrirlashda telefonni o'qiladigan formatда ko'rsatamiz
    _phoneCtrl = TextEditingController(
      text: c != null && c.phone.isNotEmpty ? Formatters.phone(c.phone) : '',
    );
    _addressCtrl = TextEditingController(text: c?.address ?? '');
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _addressCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context).pop(
      CustomerModel(
        id: widget.customer?.id ?? '',
        name: _nameCtrl.text.trim(),
        phone: Formatters.normalizePhone(_phoneCtrl.text),
        address: _addressCtrl.text.trim(),
        createdAt: widget.customer?.createdAt,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              _isEdit ? 'Mijozni tahrirlash' : 'Yangi mijoz',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _nameCtrl,
              autofocus: true,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Ism / tashkilot nomi *',
                prefixIcon: Icon(Icons.person_outline),
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Nom kiriting' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _phoneCtrl,
              keyboardType: TextInputType.phone,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9+\-() ]')),
              ],
              decoration: const InputDecoration(
                labelText: 'Telefon',
                hintText: '90 123 45 67',
                prefixIcon: Icon(Icons.phone_outlined),
              ),
              validator: (v) {
                final digits = (v ?? '').replaceAll(RegExp(r'\D'), '');
                if (digits.isEmpty) return null;
                if (digits.length != 9 && digits.length != 12) {
                  return 'Telefon noto‘g‘ri (9 yoki 12 raqam)';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _addressCtrl,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Manzil / izoh',
                prefixIcon: Icon(Icons.location_on_outlined),
              ),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: _submit,
              icon: const Icon(Icons.save_outlined),
              label: Text(_isEdit ? 'Saqlash' : 'Qo‘shish'),
            ),
          ],
        ),
      ),
    );
  }
}
