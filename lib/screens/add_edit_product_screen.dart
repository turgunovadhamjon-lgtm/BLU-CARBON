import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/category_model.dart';
import '../models/product_model.dart';
import '../services/firestore_service.dart';
import '../widgets/confirm_dialog.dart';

/// Mahsulot qo'shish / tahrirlash ekrani.
///
/// [product] berilsa — tahrirlash rejimi (maydonlar to'ldirilgan keladi),
/// `null` bo'lsa — yangi mahsulot qo'shish.
class AddEditProductScreen extends StatefulWidget {
  final ProductModel? product;

  const AddEditProductScreen({super.key, this.product});

  @override
  State<AddEditProductScreen> createState() => _AddEditProductScreenState();
}

class _AddEditProductScreenState extends State<AddEditProductScreen> {
  final _service = FirestoreService();
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameCtrl;
  late final TextEditingController _sizeCtrl;
  late final TextEditingController _quantityCtrl;
  late final TextEditingController _costPriceCtrl;
  late final TextEditingController _salePriceCtrl;
  late final TextEditingController _descriptionCtrl;
  late final TextEditingController _imageUrlCtrl;
  late final TextEditingController _barcodeCtrl;

  String? _categoryId;
  ProductOrigin _origin = ProductOrigin.zavod;
  bool _isSaving = false;

  bool get _isEdit => widget.product != null;

  @override
  void initState() {
    super.initState();
    final p = widget.product;
    _nameCtrl = TextEditingController(text: p?.name ?? '');
    _sizeCtrl = TextEditingController(text: p?.size ?? '');
    _quantityCtrl = TextEditingController(text: p?.quantity.toString() ?? '');
    _costPriceCtrl = TextEditingController(
      text: p != null ? _trimZero(p.costPrice) : '',
    );
    _salePriceCtrl = TextEditingController(
      text: p != null ? _trimZero(p.salePrice) : '',
    );
    _descriptionCtrl = TextEditingController(text: p?.description ?? '');
    _imageUrlCtrl = TextEditingController(text: p?.imageUrl ?? '');
    _barcodeCtrl = TextEditingController(text: p?.barcode ?? '');
    _categoryId = p?.categoryId;
    _origin = p?.origin ?? ProductOrigin.zavod;

    // Rasm URL o'zgarganda oldindan ko'rishni yangilash uchun
    _imageUrlCtrl.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _sizeCtrl.dispose();
    _quantityCtrl.dispose();
    _costPriceCtrl.dispose();
    _salePriceCtrl.dispose();
    _descriptionCtrl.dispose();
    _imageUrlCtrl.dispose();
    _barcodeCtrl.dispose();
    super.dispose();
  }

  /// 150000.0 → "150000" (forma maydonida ortiqcha ".0" chiqmasin)
  static String _trimZero(double v) =>
      v == v.roundToDouble() ? v.round().toString() : v.toString();

  /// "150 000" yoki "150,5" kabi kiritishni songa aylantiradi.
  static double? _parseNum(String s) =>
      double.tryParse(s.replaceAll(' ', '').replaceAll(',', '.'));

  /// Formani tekshirib, Firestore'ga saqlaydi.
  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);
    try {
      final product = ProductModel(
        id: widget.product?.id ?? '',
        name: _nameCtrl.text.trim(),
        categoryId: _categoryId!,
        origin: _origin,
        size: _sizeCtrl.text.trim(),
        quantity: int.parse(_quantityCtrl.text.trim()),
        costPrice: _parseNum(_costPriceCtrl.text)!,
        salePrice: _parseNum(_salePriceCtrl.text)!,
        description: _descriptionCtrl.text.trim(),
        imageUrl: _imageUrlCtrl.text.trim(),
        barcode: _barcodeCtrl.text.trim(),
        createdAt: widget.product?.createdAt,
      );

      if (_isEdit) {
        await _service.updateProduct(product);
      } else {
        await _service.addProduct(product);
      }

      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isEdit ? 'Mahsulot yangilandi' : 'Mahsulot qo‘shildi',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e is DataException ? e.message : mapFirestoreError(e)),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  /// Tahrirlash rejimida mahsulotni o'chirish (tasdiq bilan).
  Future<void> _delete() async {
    final ok = await showConfirmDialog(
      context,
      title: 'Mahsulotni o‘chirish',
      message: '"${widget.product!.name}" o‘chirilsinmi? '
          'Bu amalni qaytarib bo‘lmaydi.',
    );
    if (!ok || !mounted) return;

    setState(() => _isSaving = true);
    try {
      await _service.deleteProduct(widget.product!.id);
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Mahsulot o‘chirildi')),
      );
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
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? 'Mahsulotni tahrirlash' : 'Yangi mahsulot'),
        actions: [
          if (_isEdit)
            IconButton(
              tooltip: 'O‘chirish',
              icon: const Icon(Icons.delete_outline),
              onPressed: _isSaving ? null : _delete,
            ),
        ],
      ),
      body: Center(
        // Web'da forma juda kengayib ketmasin
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // ----- Nomi -----
                TextFormField(
                  controller: _nameCtrl,
                  enabled: !_isSaving,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Mahsulot nomi *',
                    prefixIcon: Icon(Icons.inventory_2_outlined),
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Nom kiriting' : null,
                ),
                const SizedBox(height: 14),

                // ----- Kategoriya (Firestore'dan real vaqtda) -----
                StreamBuilder<List<CategoryModel>>(
                  stream: _service.streamCategories(),
                  builder: (context, snapshot) {
                    final categories = snapshot.data ?? const <CategoryModel>[];
                    // Tanlangan id ro'yxatda bo'lmasa (o'chirilgan bo'lsa) —
                    // dropdown xato bermasligi uchun null qilamiz.
                    final validId =
                        categories.any((c) => c.id == _categoryId)
                            ? _categoryId
                            : null;
                    return DropdownButtonFormField<String>(
                      initialValue: validId,
                      decoration: const InputDecoration(
                        labelText: 'Kategoriya *',
                        prefixIcon: Icon(Icons.category_outlined),
                      ),
                      items: categories
                          .map(
                            (c) => DropdownMenuItem(
                              value: c.id,
                              child: Text(c.name),
                            ),
                          )
                          .toList(),
                      onChanged: _isSaving
                          ? null
                          : (v) => setState(() => _categoryId = v),
                      validator: (_) =>
                          _categoryId == null ? 'Kategoriya tanlang' : null,
                    );
                  },
                ),
                const SizedBox(height: 14),

                // ----- Manba (origin) -----
                DropdownButtonFormField<ProductOrigin>(
                  initialValue: _origin,
                  decoration: const InputDecoration(
                    labelText: 'Manba *',
                    prefixIcon: Icon(Icons.factory_outlined),
                  ),
                  items: ProductOrigin.values
                      .map(
                        (o) => DropdownMenuItem(
                          value: o,
                          child: Text(o.label),
                        ),
                      )
                      .toList(),
                  onChanged: _isSaving
                      ? null
                      : (v) => setState(() => _origin = v!),
                ),
                const SizedBox(height: 14),

                // ----- O'lcham va soni (yonma-yon) -----
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _sizeCtrl,
                        enabled: !_isSaving,
                        decoration: const InputDecoration(
                          labelText: 'O‘lcham',
                          hintText: '60x60',
                          prefixIcon: Icon(Icons.straighten),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _quantityCtrl,
                        enabled: !_isSaving,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        decoration: const InputDecoration(
                          labelText: 'Soni (dona) *',
                          prefixIcon: Icon(Icons.numbers),
                        ),
                        validator: (v) {
                          final n = int.tryParse(v?.trim() ?? '');
                          if (n == null) return 'Son kiriting';
                          if (n < 0) return 'Manfiy bo‘lmasin';
                          return null;
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // ----- Narxlar (yonma-yon) -----
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _costPriceCtrl,
                        enabled: !_isSaving,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Tannarx (so‘m) *',
                          prefixIcon: Icon(Icons.money_off_outlined),
                        ),
                        validator: (v) {
                          final n = _parseNum(v ?? '');
                          if (n == null) return 'Narx kiriting';
                          if (n < 0) return 'Manfiy bo‘lmasin';
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _salePriceCtrl,
                        enabled: !_isSaving,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Sotuv narxi (so‘m) *',
                          prefixIcon: Icon(Icons.sell_outlined),
                        ),
                        validator: (v) {
                          final n = _parseNum(v ?? '');
                          if (n == null) return 'Narx kiriting';
                          if (n <= 0) return 'Musbat son bo‘lsin';
                          return null;
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // ----- Barcode -----
                TextFormField(
                  controller: _barcodeCtrl,
                  enabled: !_isSaving,
                  decoration: const InputDecoration(
                    labelText: 'Shtrix-kod (barcode)',
                    prefixIcon: Icon(Icons.qr_code_2),
                  ),
                ),
                const SizedBox(height: 14),

                // ----- Rasm URL -----
                // Hozircha URL qo'lda kiritiladi. Firebase Storage ulanganda
                // shu maydon o'rniga "rasm tanlash" tugmasi qo'yiladi va
                // yuklangan faylning URL'i shu controller'ga yoziladi —
                // modelning qolgan qismi o'zgarmaydi.
                TextFormField(
                  controller: _imageUrlCtrl,
                  enabled: !_isSaving,
                  keyboardType: TextInputType.url,
                  decoration: const InputDecoration(
                    labelText: 'Rasm havolasi (URL)',
                    prefixIcon: Icon(Icons.image_outlined),
                  ),
                ),
                if (_imageUrlCtrl.text.trim().isNotEmpty) ...[
                  const SizedBox(height: 10),
                  // Oldindan ko'rish — URL noto'g'ri bo'lsa xabar chiqadi
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.network(
                      _imageUrlCtrl.text.trim(),
                      height: 140,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        height: 60,
                        alignment: Alignment.center,
                        color: Theme.of(context)
                            .colorScheme
                            .surfaceContainerHighest,
                        child: const Text('Rasm yuklanmadi (URL tekshiring)'),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 14),

                // ----- Tavsif -----
                TextFormField(
                  controller: _descriptionCtrl,
                  enabled: !_isSaving,
                  maxLines: 3,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Tavsif',
                    alignLabelWithHint: true,
                    prefixIcon: Icon(Icons.notes_outlined),
                  ),
                ),
                const SizedBox(height: 24),

                // ----- Saqlash tugmasi -----
                FilledButton.icon(
                  onPressed: _isSaving ? null : _save,
                  icon: _isSaving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.save_outlined),
                  label: Text(_isEdit ? 'Yangilash' : 'Saqlash'),
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
