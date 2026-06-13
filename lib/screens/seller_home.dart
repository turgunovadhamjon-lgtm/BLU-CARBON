import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/category_model.dart';
import '../models/customer_model.dart';
import '../models/product_model.dart';
import '../models/sale_model.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../services/cart_controller.dart';
import '../services/firestore_service.dart';
import '../utils/app_colors.dart';
import '../utils/formatters.dart';
import '../widgets/customer_picker_sheet.dart';
import '../widgets/product_card.dart';
import '../widgets/state_views.dart';
import 'debtors_screen.dart';
import 'sales_history_screen.dart';

/// Sotuvchi (kassir) bosh ekrani — KASSA (POS).
///
/// Ish tartibi: mahsulotga bosilsa savatga 1 dona qo'shiladi (kartada
/// sanagich chiqadi); pastdagi panel orqali savat ochiladi — u yerda
/// miqdorni o'zgartirish, ARALASH TO'LOV (naqd/karta/qarz summalarini
/// bo'lib kiritish) va sotuvni yakunlash bor. Sotuv Firestore
/// tranzaksiyasida saqlanadi (ombor qoldig'i atomik kamayadi).
class SellerHome extends StatefulWidget {
  /// Kirgan sotuvchi (chekda sellerId/sellerName sifatida yoziladi).
  final UserModel user;

  const SellerHome({super.key, required this.user});

  @override
  State<SellerHome> createState() => _SellerHomeState();
}

class _SellerHomeState extends State<SellerHome> {
  final _service = FirestoreService();
  final _cart = CartController();
  final _searchCtrl = TextEditingController();

  /// Tanlangan kategoriya (`null` = hammasi).
  String? _categoryFilter;

  @override
  void dispose() {
    _cart.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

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

  /// Mahsulotga bosilganda savatga qo'shish.
  void _onProductTap(ProductModel product) {
    if (product.quantity <= 0) {
      _showSnack('"${product.name}" omborda tugagan.', isError: true);
      return;
    }
    final added = _cart.add(product);
    if (!added) {
      _showSnack(
        '"${product.name}"dan omborda bor-yo‘g‘i ${product.quantity} dona.',
        isError: true,
      );
    }
  }

  void _showSnack(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor:
              isError ? Theme.of(context).colorScheme.error : null,
          duration: const Duration(seconds: 2),
        ),
      );
  }

  /// Savat oynasini (bottom sheet) ochadi.
  Future<void> _openCart() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _CartSheet(
        cart: _cart,
        seller: widget.user,
        service: _service,
        onSold: (total) =>
            _showSnack('Sotuv saqlandi: ${Formatters.price(total)} ✓'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Kassa'),
        actions: [
          IconButton(
            tooltip: 'Qarzdorlar',
            icon: const Icon(Icons.account_balance_wallet_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => DebtorsScreen(user: widget.user),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Sotuvlar tarixi',
            icon: const Icon(Icons.receipt_long_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => SalesHistoryScreen(user: widget.user),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Chiqish',
            icon: const Icon(Icons.logout),
            onPressed: () => AuthService().signOut(),
          ),
        ],
      ),

      // Pastdagi savat paneli — savat bo'sh bo'lsa ko'rinmaydi.
      bottomNavigationBar: ListenableBuilder(
        listenable: _cart,
        builder: (context, _) {
          if (_cart.isEmpty) return const SizedBox.shrink();
          return _CartBar(
            count: _cart.totalCount,
            total: _cart.totalAmount,
            onOpen: _openCart,
          );
        },
      ),

      body: StreamBuilder<List<CategoryModel>>(
        stream: _service.streamCategories(),
        builder: (context, catSnapshot) {
          final categories = catSnapshot.data ?? const <CategoryModel>[];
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
              if (allProducts.isEmpty) {
                return const EmptyState(
                  icon: Icons.inventory_2_outlined,
                  title: 'Mahsulotlar yo‘q',
                  subtitle:
                      'Sotish uchun avval admin mahsulot qo‘shishi kerak.',
                );
              }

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

                  // ----- Kategoriya filtri -----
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

                  // ----- Mahsulotlar -----
                  Expanded(
                    child: products.isEmpty
                        ? const EmptyState(
                            icon: Icons.search_off,
                            title: 'Hech narsa topilmadi',
                            subtitle:
                                'Qidiruv yoki filtr shartlarini o‘zgartirib ko‘ring.',
                          )
                        : ListenableBuilder(
                            listenable: _cart,
                            builder: (context, _) => GridView.builder(
                              padding:
                                  const EdgeInsets.fromLTRB(12, 4, 12, 12),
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
                                final inCart = _cart.quantityOf(product.id);
                                final soldOut = product.quantity <= 0;

                                return Stack(
                                  children: [
                                    // Tugagan mahsulot xira ko'rinadi
                                    Opacity(
                                      opacity: soldOut ? 0.45 : 1,
                                      child: ProductCard(
                                        product: product,
                                        categoryName: categoryNames[
                                                product.categoryId] ??
                                            '',
                                        onTap: () => _onProductTap(product),
                                      ),
                                    ),
                                    // Savatdagi miqdor belgisi
                                    if (inCart > 0)
                                      Positioned(
                                        top: 8,
                                        left: 6,
                                        child: CircleAvatar(
                                          radius: 13,
                                          backgroundColor: Theme.of(context)
                                              .colorScheme
                                              .primary,
                                          child: Text(
                                            '$inCart',
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.bold,
                                              color: Theme.of(context)
                                                  .colorScheme
                                                  .onPrimary,
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                );
                              },
                            ),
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

/// Pastdagi savat paneli: jami dona/summa va "Savat" tugmasi.
class _CartBar extends StatelessWidget {
  final int count;
  final double total;
  final VoidCallback onOpen;

  const _CartBar({
    required this.count,
    required this.total,
    required this.onOpen,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      elevation: 8,
      color: theme.colorScheme.surface,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '$count dona mahsulot',
                      style: theme.textTheme.bodySmall,
                    ),
                    Text(
                      Formatters.price(total),
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ],
                ),
              ),
              FilledButton.icon(
                onPressed: onOpen,
                icon: const Icon(Icons.shopping_cart_outlined),
                label: const Text('Savat'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size(140, 48),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Avto-balans: karta va qarz kiritilgandan keyin NAQD'ga qoladigan summa.
///
/// Manfiy chiqsa 0 qaytadi — bunda karta+qarz jamidan oshgan bo'ladi va
/// balans indikatori qizil "ortiqcha" ogohlantirishini ko'rsatadi.
/// (Sof funksiya — unit-testda tekshiriladi.)
double autoCashAmount({
  required double total,
  required double card,
  required double debt,
}) {
  final rest = total - card - debt;
  return rest > 0 ? rest : 0;
}

/// Savat oynasi (bottom sheet): qatorlar, miqdor o'zgartirish, ARALASH
/// TO'LOV (naqd/karta/qarz summalari) va sotuvni yakunlash.
///
/// Qulaylik: Karta/Qarz kiritilganda Naqd maydoni avtomatik "qolgan
/// summa"ni oladi — ko'p hollarda qo'lda hisoblash kerak emas.
class _CartSheet extends StatefulWidget {
  final CartController cart;
  final UserModel seller;
  final FirestoreService service;

  /// Sotuv muvaffaqiyatli saqlanganda chaqiriladi (summa bilan).
  final ValueChanged<double> onSold;

  const _CartSheet({
    required this.cart,
    required this.seller,
    required this.service,
    required this.onSold,
  });

  @override
  State<_CartSheet> createState() => _CartSheetState();
}

class _CartSheetState extends State<_CartSheet> {
  // Har bir to'lov usuli uchun alohida summa maydoni
  final _naqdCtrl = TextEditingController();
  final _kartaCtrl = TextEditingController();
  final _qarzCtrl = TextEditingController();

  /// Tanlangan mijoz (`null` = umumiy "Mijoz").
  CustomerModel? _customer;

  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    // AVTO-BALANS: Karta yoki Qarz o'zgarganda Naqd qolgan summani
    // avtomatik oladi. Savat (jami) o'zgarganda ham qayta hisoblanadi.
    // Naqd'ni qo'lda ham tahrirlash mumkin — lekin keyingi Karta/Qarz
    // o'zgarishida yana avto-hisob ustun keladi.
    _kartaCtrl.addListener(_rebalance);
    _qarzCtrl.addListener(_rebalance);
    _naqdCtrl.addListener(_onAmountsChanged);
    widget.cart.addListener(_rebalance);

    // Boshlang'ich holat: hammasi naqd (eng keng tarqalgan sotuv) —
    // hech narsa kiritmasdan darhol yakunlash mumkin.
    _rebalance();
  }

  void _onAmountsChanged() {
    if (mounted) setState(() {});
  }

  /// Naqd maydonini "qolgan summa" bilan yangilaydi.
  void _rebalance() {
    if (!mounted) return;
    final auto = autoCashAmount(
      total: widget.cart.totalAmount,
      card: _amount(_kartaCtrl),
      debt: _amount(_qarzCtrl),
    );
    final text = auto.round().toString();
    if (_naqdCtrl.text != text) {
      // Matn o'zgarishi naqd listener'ini chaqiradi → setState bo'ladi
      _naqdCtrl.text = text;
    } else {
      setState(() {});
    }
  }

  @override
  void dispose() {
    widget.cart.removeListener(_rebalance);
    _naqdCtrl.dispose();
    _kartaCtrl.dispose();
    _qarzCtrl.dispose();
    super.dispose();
  }

  /// Mijoz tanlash/qo'shish oynasini ochadi.
  Future<void> _pickCustomer() async {
    final selected = await showModalBottomSheet<CustomerModel>(
      context: context,
      isScrollControlled: true,
      builder: (_) => CustomerPickerSheet(service: widget.service),
    );
    // null — oyna bekor qilindi (tanlovni o'zgartirmaymiz)
    if (selected != null && mounted) setState(() => _customer = selected);
  }

  /// Maydon matnini songa aylantiradi (bo'sh = 0).
  double _amount(TextEditingController ctrl) =>
      double.tryParse(ctrl.text.replaceAll(' ', '')) ?? 0;

  /// Kiritilgan to'lovlar xaritasi.
  Map<PaymentType, double> get _payments => {
        PaymentType.naqd: _amount(_naqdCtrl),
        PaymentType.plastik: _amount(_kartaCtrl),
        PaymentType.qarz: _amount(_qarzCtrl),
      };

  /// Kiritilgan to'lovlar yig'indisi.
  double get _paid => SaleModel.paymentsTotal(_payments);

  // ----- "Hammasi ..." tez tugmalari -----
  // Karta/Qarz'ni o'rnatish kifoya: Naqd avto-balans orqali o'zi
  // to'g'ri qiymatni (0 yoki jami) oladi.

  /// Hammasi naqd: karta va qarz tozalanadi → naqd avto = jami.
  void _allCash() {
    _kartaCtrl.clear();
    _qarzCtrl.clear();
  }

  /// Hammasi karta: karta = jami → naqd avto = 0.
  void _allCard() {
    _kartaCtrl.text = widget.cart.totalAmount.round().toString();
    _qarzCtrl.clear();
  }

  /// Hammasi qarz: qarz = jami → naqd avto = 0 (qarzdor maydoni ochiladi).
  void _allDebt() {
    _qarzCtrl.text = widget.cart.totalAmount.round().toString();
    _kartaCtrl.clear();
  }

  /// Sotuvni tranzaksiyada yakunlaydi.
  Future<void> _checkout() async {
    // Qarz bo'lsa, mijozsiz yakunlab bo'lmaydi (qarz kimga ekani aniq bo'lsin)
    if (_amount(_qarzCtrl) > 0 && _customer == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Qarz uchun avval mijozni tanlang yoki qo‘shing.'),
        ),
      );
      return;
    }

    setState(() => _isSaving = true);
    final total = widget.cart.totalAmount;

    try {
      await widget.service.createSale(
        seller: widget.seller,
        items: widget.cart.items,
        payments: _payments,
        customer: _customer,
      );
      if (!mounted) return;
      widget.cart.clear();
      Navigator.of(context).pop();
      widget.onSold(total);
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

  /// Bitta to'lov usuli uchun summa maydoni.
  Widget _amountField(TextEditingController ctrl, String label) {
    return TextField(
      controller: ctrl,
      enabled: !_isSaving,
      keyboardType: TextInputType.number,
      // Faqat raqam: manfiy ham, harf ham kiritib bo'lmaydi
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      decoration: InputDecoration(
        labelText: label,
        isDense: true,
        hintText: '0',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: ListenableBuilder(
        listenable: widget.cart,
        builder: (context, _) {
          final items = widget.cart.items;
          final total = widget.cart.totalAmount;
          final diff = _paid - total; // − kam, + ortiqcha
          final balanced = items.isNotEmpty && diff.abs() < 0.01;
          final hasDebtInput = _amount(_qarzCtrl) > 0;

          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Savat',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleLarge,
                ),
                const SizedBox(height: 12),

                if (items.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'Savat bo‘sh',
                      textAlign: TextAlign.center,
                    ),
                  )
                else ...[
                  // ----- Savat qatorlari -----
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 240),
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: items.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final item = items[index];
                        final atLimit =
                            item.quantity >= item.product.quantity;

                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Row(
                            children: [
                              // Nomi va narxi
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item.product.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.bodyLarge,
                                    ),
                                    Text(
                                      '${Formatters.price(item.product.salePrice)}'
                                      ' × ${item.quantity} = '
                                      '${Formatters.price(item.lineTotal)}',
                                      style: theme.textTheme.bodySmall,
                                    ),
                                  ],
                                ),
                              ),

                              // Miqdor: − [n] +
                              IconButton(
                                icon: const Icon(
                                  Icons.remove_circle_outline,
                                ),
                                onPressed: _isSaving
                                    ? null
                                    : () => widget.cart
                                        .decrement(item.product.id),
                              ),
                              Text(
                                '${item.quantity}',
                                style: theme.textTheme.titleMedium,
                              ),
                              IconButton(
                                icon: const Icon(Icons.add_circle_outline),
                                // Ombordagidan ko'p qo'shib bo'lmaydi
                                onPressed: _isSaving || atLimit
                                    ? null
                                    : () => widget.cart.add(item.product),
                              ),
                              IconButton(
                                tooltip: 'Olib tashlash',
                                icon: Icon(
                                  Icons.delete_outline,
                                  color: theme.colorScheme.error,
                                ),
                                onPressed: _isSaving
                                    ? null
                                    : () => widget.cart
                                        .remove(item.product.id),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                  const Divider(),

                  // ----- Mijoz tanlash -----
                  _CustomerSelector(
                    customer: _customer,
                    enabled: !_isSaving,
                    onPick: _pickCustomer,
                    onClear: () => setState(() => _customer = null),
                  ),
                  const SizedBox(height: 12),

                  // ----- Aralash to'lov: usul bo'yicha summalar -----
                  Text('To‘lov (so‘mda)', style: theme.textTheme.titleSmall),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(child: _amountField(_naqdCtrl, 'Naqd')),
                      const SizedBox(width: 8),
                      Expanded(child: _amountField(_kartaCtrl, 'Karta')),
                      const SizedBox(width: 8),
                      Expanded(child: _amountField(_qarzCtrl, 'Qarz')),
                    ],
                  ),
                  const SizedBox(height: 8),

                  // Tez tugmalar: bir bosishda butun summa bitta usulga
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      ActionChip(
                        avatar: const Icon(Icons.payments_outlined, size: 18),
                        label: const Text('Hammasi naqd'),
                        onPressed: _isSaving ? null : _allCash,
                      ),
                      ActionChip(
                        avatar: const Icon(Icons.credit_card, size: 18),
                        label: const Text('Hammasi karta'),
                        onPressed: _isSaving ? null : _allCard,
                      ),
                      ActionChip(
                        avatar: const Icon(Icons.schedule, size: 18),
                        label: const Text('Hammasi qarz'),
                        onPressed: _isSaving ? null : _allDebt,
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),

                  // ----- Jonli balans indikatori -----
                  _BalanceIndicator(diff: diff, balanced: balanced),

                  // ----- Qarz uchun mijoz majburiyligi haqida eslatma -----
                  if (hasDebtInput && _customer == null) ...[
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        const Icon(
                          Icons.info_outline,
                          size: 18,
                          color: AppColors.warning,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Qarz uchun yuqoridan mijozni tanlang.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: AppColors.warning,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 14),

                  // ----- Jami va yakunlash -----
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Jami:', style: theme.textTheme.titleMedium),
                      Text(
                        Formatters.price(total),
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    // Tugma yopiq: to'lov teng emas YOKI qarz bor-u mijoz yo'q
                    onPressed: _isSaving ||
                            !balanced ||
                            (hasDebtInput && _customer == null)
                        ? null
                        : _checkout,
                    icon: _isSaving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child:
                                CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.point_of_sale),
                    label: const Text('Sotuvni yakunlash'),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Savatdagi mijoz tanlash qatori: tanlanmagan bo'lsa "Mijoz tanlang"
/// tugmasi, tanlangan bo'lsa nomi/telefoni + tozalash tugmasi.
class _CustomerSelector extends StatelessWidget {
  final CustomerModel? customer;
  final bool enabled;
  final VoidCallback onPick;
  final VoidCallback onClear;

  const _CustomerSelector({
    required this.customer,
    required this.enabled,
    required this.onPick,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = customer;

    if (c == null) {
      // Tanlanmagan — sotuvga to'sqinlik qilmaydi (umumiy "Mijoz")
      return OutlinedButton.icon(
        onPressed: enabled ? onPick : null,
        icon: const Icon(Icons.person_add_alt),
        label: const Text('Mijoz tanlang yoki qo‘shing (ixtiyoriy)'),
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(48),
          alignment: Alignment.centerLeft,
        ),
      );
    }

    return Material(
      color: theme.colorScheme.secondaryContainer,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: enabled ? onPick : null,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: theme.colorScheme.secondary,
                child: Icon(
                  Icons.person,
                  size: 20,
                  color: theme.colorScheme.onSecondary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      c.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (c.phone.isNotEmpty)
                      Text(
                        Formatters.phone(c.phone),
                        style: theme.textTheme.bodySmall,
                      ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Mijozni olib tashlash',
                icon: const Icon(Icons.close),
                onPressed: enabled ? onClear : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// To'lov balansi indikatori: kiritilgan summalar chek jamiga tengmi.
class _BalanceIndicator extends StatelessWidget {
  /// Farq: kiritilgan − jami (manfiy = yetishmaydi, musbat = ortiqcha).
  final double diff;
  final bool balanced;

  const _BalanceIndicator({required this.diff, required this.balanced});

  @override
  Widget build(BuildContext context) {
    final color = balanced ? AppColors.success : AppColors.error;
    final String text;
    final IconData icon;

    if (balanced) {
      text = 'To‘lov to‘liq';
      icon = Icons.check_circle_outline;
    } else if (diff < 0) {
      text = 'Yana ${Formatters.price(-diff)} kerak';
      icon = Icons.error_outline;
    } else {
      text = '${Formatters.price(diff)} ortiqcha';
      icon = Icons.error_outline;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 8),
          Text(
            text,
            style: TextStyle(color: color, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}
