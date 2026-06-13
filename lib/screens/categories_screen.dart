import 'package:flutter/material.dart';

import '../models/category_model.dart';
import '../services/firestore_service.dart';
import '../widgets/confirm_dialog.dart';
import '../widgets/state_views.dart';

/// Kategoriyalar ekrani: real vaqtda ro'yxat, qo'shish, nomini
/// o'zgartirish va o'chirish (tasdiq bilan).
class CategoriesScreen extends StatefulWidget {
  const CategoriesScreen({super.key});

  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  final _service = FirestoreService();

  /// Xatolikni pastdan chiqadigan xabarda ko'rsatadi.
  void _showError(Object e) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(e is DataException ? e.message : mapFirestoreError(e)),
        backgroundColor: Theme.of(context).colorScheme.error,
      ),
    );
  }

  /// Qo'shish/tahrirlash uchun bottom sheet ochadi.
  /// [category] berilsa — tahrirlash, bo'lmasa — yangi qo'shish.
  Future<void> _openEditor({CategoryModel? category}) async {
    final controller = TextEditingController(text: category?.name ?? '');
    final formKey = GlobalKey<FormState>();

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true, // klaviatura ochilganda ko'tarilsin
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          top: 16,
          bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 16,
        ),
        child: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                category == null
                    ? 'Yangi kategoriya'
                    : 'Kategoriyani tahrirlash',
                style: Theme.of(sheetContext).textTheme.titleLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: controller,
                autofocus: true,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Kategoriya nomi',
                  prefixIcon: Icon(Icons.category_outlined),
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Nom kiriting' : null,
                onFieldSubmitted: (_) {
                  if (formKey.currentState!.validate()) {
                    Navigator.of(sheetContext).pop(true);
                  }
                },
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () {
                  if (formKey.currentState!.validate()) {
                    Navigator.of(sheetContext).pop(true);
                  }
                },
                child: Text(category == null ? 'Qo‘shish' : 'Saqlash'),
              ),
            ],
          ),
        ),
      ),
    );

    if (saved != true) return;
    try {
      if (category == null) {
        await _service.addCategory(controller.text);
      } else {
        await _service.updateCategory(
          category.copyWith(name: controller.text),
        );
      }
    } catch (e) {
      _showError(e);
    }
  }

  /// Tasdiq so'rab, kategoriyani o'chiradi.
  Future<void> _delete(CategoryModel category) async {
    final ok = await showConfirmDialog(
      context,
      title: 'Kategoriyani o‘chirish',
      message: '"${category.name}" kategoriyasi o‘chirilsinmi?',
    );
    if (!ok) return;
    try {
      await _service.deleteCategory(category.id);
    } catch (e) {
      _showError(e);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Kategoriyalar')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openEditor(),
        icon: const Icon(Icons.add),
        label: const Text('Qo‘shish'),
      ),
      body: StreamBuilder<List<CategoryModel>>(
        stream: _service.streamCategories(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return ErrorState(message: mapFirestoreError(snapshot.error!));
          }
          if (!snapshot.hasData) return const LoadingView();

          final categories = snapshot.data!;
          if (categories.isEmpty) {
            return EmptyState(
              icon: Icons.category_outlined,
              title: 'Kategoriyalar yo‘q',
              subtitle:
                  'Mahsulotlarni guruhlash uchun birinchi kategoriyani qo‘shing.',
              action: FilledButton.icon(
                onPressed: () => _openEditor(),
                icon: const Icon(Icons.add),
                label: const Text('Kategoriya qo‘shish'),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 88),
            itemCount: categories.length,
            itemBuilder: (context, index) {
              final category = categories[index];
              return Card(
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: Theme.of(context)
                        .colorScheme
                        .primaryContainer,
                    child: Text(
                      category.name.isNotEmpty
                          ? category.name[0].toUpperCase()
                          : '?',
                    ),
                  ),
                  title: Text(category.name),
                  onTap: () => _openEditor(category: category),
                  trailing: IconButton(
                    tooltip: 'O‘chirish',
                    icon: Icon(
                      Icons.delete_outline,
                      color: Theme.of(context).colorScheme.error,
                    ),
                    onPressed: () => _delete(category),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
