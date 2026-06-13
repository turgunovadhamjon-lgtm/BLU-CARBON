import 'package:flutter/material.dart';

import '../models/category_model.dart';
import '../models/product_model.dart';
import '../services/firestore_service.dart';
import '../utils/formatters.dart';
import '../widgets/product_card.dart';
import '../widgets/state_views.dart';
import 'add_edit_product_screen.dart';

/// Mahsulotlar ekrani: real vaqtdagi ro'yxat (grid), qidiruv (nom yoki
/// shtrix-kod bo'yicha), kategoriya filtri va ombor xulosasi.
class ProductsScreen extends StatefulWidget {
  const ProductsScreen({super.key});

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  final _service = FirestoreService();
  final _searchCtrl = TextEditingController();

  /// Tanlangan kategoriya id'si (`null` = hammasi).
  String? _categoryFilter;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  /// Qidiruv va kategoriya filtrini qo'llaydi (mijoz tomonida —
  /// zavod assortimenti uchun bu yetarli darajada tez).
  List<ProductModel> _applyFilters(List<ProductModel> products) {
    final query = _searchCtrl.text.trim().toLowerCase();
    return products.where((p) {
      final matchesQuery = query.isEmpty ||
          p.name.toLowerCase().contains(query) ||
          p.barcode.toLowerCase().contains(query);
      final matchesCategory =
          _categoryFilter == null || p.categoryId == _categoryFilter;
      return matchesQuery && matchesCategory;
    }).toList();
  }

  void _openEditor({ProductModel? product}) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AddEditProductScreen(product: product),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mahsulotlar')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openEditor(),
        icon: const Icon(Icons.add),
        label: const Text('Mahsulot'),
      ),
      // Tashqi stream — kategoriyalar (filtr chiplari va kategoriya
      // nomlarini ko'rsatish uchun), ichki stream — mahsulotlar.
      body: StreamBuilder<List<CategoryModel>>(
        stream: _service.streamCategories(),
        builder: (context, catSnapshot) {
          final categories = catSnapshot.data ?? const <CategoryModel>[];
          // id → nom (mahsulot kartasida ko'rsatish uchun)
          final categoryNames = {for (final c in categories) c.id: c.name};

          return StreamBuilder<List<ProductModel>>(
            stream: _service.streamProducts(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return ErrorState(
                  message: mapFirestoreError(snapshot.error!),
                );
              }
              if (!snapshot.hasData) return const LoadingView();

              final allProducts = snapshot.data!;
              final products = _applyFilters(allProducts);

              return Column(
                children: [
                  // ----- Qidiruv -----
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
                    child: TextField(
                      controller: _searchCtrl,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        hintText: 'Nomi yoki shtrix-kod bo‘yicha qidirish',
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

                  // ----- Kategoriya filtri (chiplar) -----
                  if (categories.isNotEmpty)
                    SizedBox(
                      height: 52,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        children: [
                          FilterChip(
                            label: const Text('Hammasi'),
                            selected: _categoryFilter == null,
                            onSelected: (_) =>
                                setState(() => _categoryFilter = null),
                          ),
                          for (final c in categories) ...[
                            const SizedBox(width: 8),
                            FilterChip(
                              label: Text(c.name),
                              selected: _categoryFilter == c.id,
                              onSelected: (sel) => setState(
                                () => _categoryFilter = sel ? c.id : null,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),

                  // ----- Xulosa: soni va ombor qiymati -----
                  if (allProducts.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        children: [
                          Text(
                            'Jami: ${products.length} ta',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          const Spacer(),
                          Text(
                            'Ombor qiymati: ${Formatters.price(
                              products.fold<double>(
                                0,
                                (sum, p) => sum + p.salePrice * p.quantity,
                              ),
                            )}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),

                  // ----- Ro'yxat / bo'sh holat -----
                  Expanded(
                    child: allProducts.isEmpty
                        ? EmptyState(
                            icon: Icons.inventory_2_outlined,
                            title: 'Mahsulotlar yo‘q',
                            subtitle:
                                'Omborni yuritish uchun birinchi mahsulotni qo‘shing.',
                            action: FilledButton.icon(
                              onPressed: () => _openEditor(),
                              icon: const Icon(Icons.add),
                              label: const Text('Mahsulot qo‘shish'),
                            ),
                          )
                        : products.isEmpty
                            ? const EmptyState(
                                icon: Icons.search_off,
                                title: 'Hech narsa topilmadi',
                                subtitle:
                                    'Qidiruv yoki filtr shartlarini o‘zgartirib ko‘ring.',
                              )
                            : GridView.builder(
                                padding:
                                    const EdgeInsets.fromLTRB(12, 4, 12, 88),
                                // Responsive: telefon — 1 ustun, web/planshet —
                                // kenglikka qarab 2-3 ustun.
                                gridDelegate:
                                    const SliverGridDelegateWithMaxCrossAxisExtent(
                                  maxCrossAxisExtent: 460,
                                  mainAxisExtent: 104,
                                  crossAxisSpacing: 8,
                                  mainAxisSpacing: 4,
                                ),
                                itemCount: products.length,
                                itemBuilder: (context, index) {
                                  final product = products[index];
                                  return ProductCard(
                                    product: product,
                                    categoryName:
                                        categoryNames[product.categoryId] ??
                                            '',
                                    onTap: () =>
                                        _openEditor(product: product),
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
