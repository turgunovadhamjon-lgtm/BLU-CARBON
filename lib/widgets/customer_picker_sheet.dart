import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/customer_model.dart';
import '../services/firestore_service.dart';
import '../utils/formatters.dart';
import 'state_views.dart';

/// Mijoz tanlash/qo'shish oynasi (bottom sheet).
///
/// Mavjud mijozni ro'yxatdan (nom yoki telefon bo'yicha qidiruv bilan)
/// tanlash YOKI yangi mijoz qo'shish mumkin. Tanlangan/yaratilgan mijozni
/// `Navigator.pop` orqali qaytaradi (bekor qilinса `null`).
class CustomerPickerSheet extends StatefulWidget {
  final FirestoreService service;

  const CustomerPickerSheet({super.key, required this.service});

  @override
  State<CustomerPickerSheet> createState() => _CustomerPickerSheetState();
}

class _CustomerPickerSheetState extends State<CustomerPickerSheet> {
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

  /// Yangi mijoz qo'shish formasini ochadi; qo'shilsa — uni qaytaradi.
  Future<void> _addNew() async {
    final created = await showModalBottomSheet<CustomerModel>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _NewCustomerForm(service: widget.service),
    );
    if (created != null && mounted) Navigator.of(context).pop(created);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.7,
        child: Column(
          children: [
            const SizedBox(height: 12),
            Text('Mijoz tanlash', style: theme.textTheme.titleLarge),
            Padding(
              padding: const EdgeInsets.all(12),
              child: TextField(
                controller: _searchCtrl,
                autofocus: true,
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

            // "Yangi mijoz" tugmasi
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: FilledButton.tonalIcon(
                onPressed: _addNew,
                icon: const Icon(Icons.person_add_alt_1),
                label: const Text('Yangi mijoz qo‘shish'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                ),
              ),
            ),
            const Divider(height: 16),

            // Mavjud mijozlar ro'yxati
            Expanded(
              child: StreamBuilder<List<CustomerModel>>(
                stream: widget.service.streamCustomers(),
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return ErrorState(
                      message: mapFirestoreError(snapshot.error!),
                    );
                  }
                  if (!snapshot.hasData) return const LoadingView();

                  final customers = _filter(snapshot.data!);
                  if (customers.isEmpty) {
                    return EmptyState(
                      icon: Icons.people_outline,
                      title: snapshot.data!.isEmpty
                          ? 'Mijozlar yo‘q'
                          : 'Topilmadi',
                      subtitle: snapshot.data!.isEmpty
                          ? 'Yuqoridagi tugma orqali birinchi mijozni qo‘shing.'
                          : 'Boshqa nom yoki telefon bilan qidiring.',
                    );
                  }

                  return ListView.builder(
                    itemCount: customers.length,
                    itemBuilder: (context, index) {
                      final c = customers[index];
                      return ListTile(
                        leading: CircleAvatar(
                          backgroundColor:
                              theme.colorScheme.secondaryContainer,
                          child: Text(
                            c.name.isNotEmpty ? c.name[0].toUpperCase() : '?',
                          ),
                        ),
                        title: Text(c.name),
                        subtitle: c.phone.isNotEmpty
                            ? Text(Formatters.phone(c.phone))
                            : null,
                        onTap: () => Navigator.of(context).pop(c),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Yangi mijoz qo'shish formasi (ichki bottom sheet).
class _NewCustomerForm extends StatefulWidget {
  final FirestoreService service;

  const _NewCustomerForm({required this.service});

  @override
  State<_NewCustomerForm> createState() => _NewCustomerFormState();
}

class _NewCustomerFormState extends State<_NewCustomerForm> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  bool _isSaving = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _addressCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    try {
      final created = await widget.service.addCustomer(
        CustomerModel(
          id: '',
          name: _nameCtrl.text.trim(),
          // Telefonni yagona ko'rinishda saqlaymiz (faqat raqamlar, +998)
          phone: Formatters.normalizePhone(_phoneCtrl.text),
          address: _addressCtrl.text.trim(),
        ),
      );
      if (!mounted) return;
      Navigator.of(context).pop(created);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e is DataException ? e.message : mapFirestoreError(e)),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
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
              'Yangi mijoz',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _nameCtrl,
              autofocus: true,
              enabled: !_isSaving,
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
              enabled: !_isSaving,
              keyboardType: TextInputType.phone,
              inputFormatters: [
                // Raqam, bo'shliq, +, -, qavslarga ruxsat
                FilteringTextInputFormatter.allow(RegExp(r'[0-9+\-() ]')),
              ],
              decoration: const InputDecoration(
                labelText: 'Telefon',
                hintText: '90 123 45 67',
                prefixIcon: Icon(Icons.phone_outlined),
              ),
              validator: (v) {
                final digits = (v ?? '').replaceAll(RegExp(r'\D'), '');
                // Ixtiyoriy maydon, lekin yozilsa to'g'ri bo'lsin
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
              enabled: !_isSaving,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Manzil / izoh',
                prefixIcon: Icon(Icons.location_on_outlined),
              ),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: _isSaving ? null : _save,
              icon: _isSaving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.check),
              label: const Text('Qo‘shish va tanlash'),
            ),
          ],
        ),
      ),
    );
  }
}
