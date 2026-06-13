import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/cart_item.dart';
import '../models/category_model.dart';
import '../models/customer_model.dart';
import '../models/product_model.dart';
import '../models/sale_model.dart';
import '../models/user_model.dart';
import '../utils/app_constants.dart';

/// Cloud Firestore bilan ishlovchi xizmat.
///
/// users, categories va products kolleksiyalari uchun o'qish/yozish
/// metodlari shu yerda jamlangan. Barcha yozuv amallari [_guard] orqali
/// o'tadi — Firebase xatolari foydalanuvchiga tushunarli o'zbekcha
/// [DataException]ga aylantiriladi.
class FirestoreService {
  // Lazy: Firebase'ga faqat metod chaqirilganda murojaat qilamiz.
  FirebaseFirestore get _db => FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _users =>
      _db.collection(AppConstants.usersCollection);
  CollectionReference<Map<String, dynamic>> get _categories =>
      _db.collection(AppConstants.categoriesCollection);
  CollectionReference<Map<String, dynamic>> get _products =>
      _db.collection(AppConstants.productsCollection);
  CollectionReference<Map<String, dynamic>> get _sales =>
      _db.collection(AppConstants.salesCollection);
  CollectionReference<Map<String, dynamic>> get _customers =>
      _db.collection(AppConstants.customersCollection);

  // ==========================================================================
  //  USERS
  // ==========================================================================

  /// UID bo'yicha foydalanuvchi hujjatini o'qiydi.
  /// Hujjat topilmasa `null` qaytadi (rolini aniqlab bo'lmaydi).
  Future<UserModel?> getUser(String uid) async {
    final doc = await _users.doc(uid).get();
    if (!doc.exists) return null;
    return UserModel.fromFirestore(doc);
  }

  /// Foydalanuvchi hujjatini real vaqtda kuzatadi.
  ///
  /// Registratsiyada Auth akkaunt avval, Firestore hujjati keyin yaratiladi —
  /// stream tufayli hujjat yozilishi bilan UI avtomatik yangilanadi (race
  /// condition'ga chidamli). Hujjat (hali) bo'lmasa `null` keladi.
  Stream<UserModel?> streamUser(String uid) {
    return _users
        .doc(uid)
        .snapshots()
        .map((doc) => doc.exists ? UserModel.fromFirestore(doc) : null);
  }

  /// Yangi foydalanuvchi hujjatini yaratadi yoki yangilaydi.
  Future<void> upsertUser(UserModel user) {
    return _guard(
      () => _users.doc(user.uid).set(user.toMap(), SetOptions(merge: true)),
    );
  }

  // ==========================================================================
  //  CATEGORIES
  // ==========================================================================

  /// Kategoriyalar ro'yxati — real vaqtda (nom bo'yicha tartiblangan).
  Stream<List<CategoryModel>> streamCategories() {
    return _categories
        .orderBy('name')
        .snapshots()
        .map((snap) => snap.docs.map(CategoryModel.fromFirestore).toList());
  }

  /// Yangi kategoriya qo'shadi.
  Future<void> addCategory(String name) {
    return _guard(
      () => _categories.add(CategoryModel(id: '', name: name.trim()).toMap()),
    );
  }

  /// Kategoriya nomini yangilaydi.
  Future<void> updateCategory(CategoryModel category) {
    return _guard(
      () => _categories.doc(category.id).update({'name': category.name.trim()}),
    );
  }

  /// Kategoriyani o'chiradi.
  ///
  /// Himoya: ichida mahsulot bo'lgan kategoriyani o'chirib bo'lmaydi —
  /// aks holda o'sha mahsulotlar "egasiz" qolib ketadi.
  Future<void> deleteCategory(String categoryId) {
    return _guard(() async {
      final used = await _products
          .where('categoryId', isEqualTo: categoryId)
          .limit(1)
          .get();
      if (used.docs.isNotEmpty) {
        throw DataException(
          'Bu kategoriyada mahsulotlar bor. Avval ularni boshqa '
          'kategoriyaga o‘tkazing yoki o‘chiring.',
        );
      }
      await _categories.doc(categoryId).delete();
    });
  }

  // ==========================================================================
  //  PRODUCTS
  // ==========================================================================

  /// Mahsulotlar ro'yxati — real vaqtda (yangi qo'shilganlar oldinda).
  Stream<List<ProductModel>> streamProducts() {
    return _products
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map(ProductModel.fromFirestore).toList());
  }

  /// Yangi mahsulot qo'shadi.
  Future<void> addProduct(ProductModel product) {
    return _guard(() => _products.add(product.toMap()));
  }

  /// Mavjud mahsulotni yangilaydi.
  Future<void> updateProduct(ProductModel product) {
    return _guard(() => _products.doc(product.id).update(product.toMap()));
  }

  /// Mahsulotni o'chiradi.
  ///
  /// Eslatma: kelajakdagi `sales` hujjatlari mahsulot nomi/narxining
  /// NUSXASINI saqlaydi (denormalizatsiya), shuning uchun o'chirish eski
  /// cheklar tarixini buzmaydi. Shunga qaramay UI tasdiq so'raydi.
  Future<void> deleteProduct(String productId) {
    return _guard(() => _products.doc(productId).delete());
  }

  // ==========================================================================
  //  CUSTOMERS (mijozlar)
  // ==========================================================================

  /// Mijozlar ro'yxati — real vaqtda (nom bo'yicha tartiblangan).
  Stream<List<CustomerModel>> streamCustomers() {
    return _customers
        .orderBy('name')
        .snapshots()
        .map((snap) => snap.docs.map(CustomerModel.fromFirestore).toList());
  }

  /// Yangi mijoz qo'shadi va YARATILGAN mijozni (id bilan) qaytaradi —
  /// sotuvchi kassada yangi mijoz qo'shib, darhol o'sha sotuvga bog'lashi
  /// uchun id kerak bo'ladi.
  Future<CustomerModel> addCustomer(CustomerModel customer) {
    return _guard(() async {
      final ref = await _customers.add(customer.toMap());
      return customer.copyWith(id: ref.id);
    });
  }

  /// Mijoz ma'lumotlarini yangilaydi.
  Future<void> updateCustomer(CustomerModel customer) {
    return _guard(
      () => _customers.doc(customer.id).update({
        'name': customer.name.trim(),
        'phone': customer.phone.trim(),
        'address': customer.address.trim(),
      }),
    );
  }

  /// Mijozni o'chiradi.
  ///
  /// Himoya: ochiq qarzi bor mijozni o'chirib bo'lmaydi — aks holda qarz
  /// "egasiz" qolib ketadi. Eski cheklar mijoz nomi nusxasini saqlaydi,
  /// shuning uchun o'chirish sotuv tarixini buzmaydi.
  Future<void> deleteCustomer(String customerId) {
    return _guard(() async {
      final openDebt = await _sales
          .where('customerId', isEqualTo: customerId)
          .where('hasDebt', isEqualTo: true)
          .limit(1)
          .get();
      if (openDebt.docs.isNotEmpty) {
        throw DataException(
          'Bu mijozda ochiq qarz bor. Avval qarzni yoping.',
        );
      }
      await _customers.doc(customerId).delete();
    });
  }

  // ==========================================================================
  //  SALES (sotuvlar / kassa)
  // ==========================================================================

  /// Sotuvlar ro'yxati — real vaqtda (eng yangilari oldinda).
  Stream<List<SaleModel>> streamSales({int limit = 100}) {
    return _sales
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots()
        .map((snap) => snap.docs.map(SaleModel.fromFirestore).toList());
  }

  /// Sotuvni yakunlaydi — TRANZAKSIYA ichida:
  ///   1) har bir mahsulotning joriy qoldig'ini o'qiydi va yetarliligini
  ///      tekshiradi (boshqa kassir bir vaqtda sotgan bo'lishi mumkin);
  ///   2) qoldiqlarni kamaytiradi;
  ///   3) chek (sale) hujjatini yozadi.
  /// Bittasi xato bo'lsa — hammasi bekor (atomik): qoldiq ham, chek ham
  /// yarim holatda qolmaydi.
  ///
  /// [payments] — ARALASH TO'LOV: usul → summa (masalan 300 000 naqd +
  /// 200 000 karta). Yig'indi chek jamiga teng bo'lishi shart.
  /// [customer] — sotuv kimga? `null` bo'lsa umumiy "Mijoz". Qarz bo'lsa
  /// mijoz tanlangan bo'lishi shart (qarzni kimga bog'lashni bilish uchun).
  Future<void> createSale({
    required UserModel seller,
    required List<CartItem> items,
    required Map<PaymentType, double> payments,
    CustomerModel? customer,
  }) {
    return _guard(() async {
      if (items.isEmpty) throw DataException('Savat bo‘sh.');

      // ----- To'lov validatsiyasi (UI ham tekshiradi, bu — himoya qatlami) -----
      if (payments.values.any((v) => v < 0)) {
        throw DataException('To‘lov summasi manfiy bo‘lishi mumkin emas.');
      }
      final total = items.fold(0.0, (acc, c) => acc + c.lineTotal);
      final paid = SaleModel.paymentsTotal(payments);
      if ((paid - total).abs() > 0.01) {
        throw DataException(
          'To‘lovlar yig‘indisi chek jamiga teng emas '
          '(kiritildi: ${paid.round()}, kerak: ${total.round()}).',
        );
      }
      final debt = payments[PaymentType.qarz] ?? 0;
      if (debt > 0 && customer == null) {
        throw DataException('Qarz uchun mijozni tanlang yoki qo‘shing.');
      }

      final saleRef = _sales.doc();

      await _db.runTransaction((tx) async {
        // 1) Avval BARCHA o'qishlar (Firestore tranzaksiya talabi:
        //    o'qishlar yozuvlardan oldin bo'lishi shart).
        final newQuantities = <DocumentReference<Map<String, dynamic>>, int>{};
        for (final item in items) {
          final ref = _products.doc(item.product.id);
          final snap = await tx.get(ref);
          if (!snap.exists) {
            throw DataException(
              '"${item.product.name}" omborda topilmadi '
              '(o‘chirilgan bo‘lishi mumkin).',
            );
          }
          final available = (snap.data()!['quantity'] as num?)?.toInt() ?? 0;
          if (available < item.quantity) {
            throw DataException(
              '"${item.product.name}"dan omborda faqat $available dona bor.',
            );
          }
          newQuantities[ref] = available - item.quantity;
        }

        // 2) Qoldiqlarni kamaytirish
        newQuantities.forEach((ref, qty) {
          tx.update(ref, {
            'quantity': qty,
            'updatedAt': FieldValue.serverTimestamp(),
          });
        });

        // 3) Chekni yozish (nom/narx/tannarx nusxalari bilan)
        final sale = SaleModel(
          id: saleRef.id,
          sellerId: seller.uid,
          sellerName:
              seller.fullName.isNotEmpty ? seller.fullName : seller.email,
          items: items
              .map(
                (c) => SaleItem(
                  productId: c.product.id,
                  productName: c.product.name,
                  unitPrice: c.product.salePrice,
                  unitCost: c.product.costPrice,
                  quantity: c.quantity,
                  lineTotal: c.lineTotal,
                ),
              )
              .toList(),
          totalAmount: total,
          payments: payments,
          customerId: customer?.id ?? '',
          customerName: customer?.name ?? '',
          customerPhone: customer?.phone ?? '',
        );
        tx.set(saleRef, sale.toMap());
      });
    });
  }

  /// Berilgan sanadan keyingi sotuvlar — real vaqtda (Dashboard uchun).
  ///
  /// [since] `null` bo'lsa — hamma sotuvlar. Diapazon va tartiblash bitta
  /// maydon (createdAt) bo'yicha — qo'shimcha indeks kerak emas.
  Stream<List<SaleModel>> streamSalesSince(DateTime? since) {
    Query<Map<String, dynamic>> query =
        _sales.orderBy('createdAt', descending: true);
    if (since != null) {
      query = query.where(
        'createdAt',
        isGreaterThanOrEqualTo: Timestamp.fromDate(since),
      );
    }
    return query
        .snapshots()
        .map((snap) => snap.docs.map(SaleModel.fromFirestore).toList());
  }

  // ==========================================================================
  //  DEBTS (qarzdorlar)
  // ==========================================================================

  /// Ochiq qarzli cheklar — real vaqtda.
  ///
  /// `hasDebt` maydoni bo'yicha so'rov (bitta maydon — qo'shimcha indeks
  /// kerak emas); qarz to'liq yopilganda flag `false` bo'lib, chek
  /// ro'yxatdan o'zi tushib qoladi. Tartiblash mijoz tomonida.
  Stream<List<SaleModel>> streamDebtSales() {
    return _sales.where('hasDebt', isEqualTo: true).snapshots().map((snap) {
      final list = snap.docs.map(SaleModel.fromFirestore).toList();
      list.sort(
        (a, b) => (b.createdAt ?? DateTime(0))
            .compareTo(a.createdAt ?? DateTime(0)),
      );
      return list;
    });
  }

  /// Qarz to'lovini qabul qiladi — TRANZAKSIYA ichida:
  /// chekning joriy qoldig'i qayta o'qiladi (ikki kassir bir vaqtda
  /// qabul qilsa ham ortiqcha to'lov o'tmaydi), to'lov tarixga yoziladi,
  /// qarz to'liq yopilsa `hasDebt` flagi o'chadi.
  Future<void> payDebt({
    required String saleId,
    required double amount,
    required UserModel receiver,
  }) {
    return _guard(() async {
      if (amount <= 0) {
        throw DataException('To‘lov summasi musbat bo‘lishi kerak.');
      }

      final ref = _sales.doc(saleId);
      await _db.runTransaction((tx) async {
        final snap = await tx.get(ref);
        if (!snap.exists) throw DataException('Chek topilmadi.');

        final sale = SaleModel.fromFirestore(snap);
        final remaining = sale.debtRemaining;
        if (remaining <= 0) {
          throw DataException('Bu chekda ochiq qarz qolmagan.');
        }
        if (amount > remaining + 0.01) {
          throw DataException(
            'Qarz qoldig‘i ${remaining.round()} so‘m — '
            'undan ko‘p to‘lab bo‘lmaydi.',
          );
        }

        final newPaid = sale.debtPaid + amount;
        final payment = DebtPayment(
          amount: amount,
          paidAt: DateTime.now(),
          receivedBy: receiver.fullName.isNotEmpty
              ? receiver.fullName
              : receiver.email,
        );

        tx.update(ref, {
          'debtPaid': newPaid,
          'debtPayments': FieldValue.arrayUnion([payment.toMap()]),
          // Qoldiq tugasa flag o'chadi — qarzdorlar ro'yxatidan tushadi
          'hasDebt': (sale.debtAmount - newPaid) > 0.01,
        });
      });
    });
  }

  // ==========================================================================
  //  Yordamchi
  // ==========================================================================

  /// Yozuv amalini o'rab, Firebase xatolarini [DataException]ga aylantiradi.
  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on DataException {
      rethrow; // o'zimiz tashlagan xato — matni allaqachon tayyor
    } on FirebaseException catch (e) {
      throw DataException(mapFirestoreError(e));
    } catch (_) {
      throw DataException('Kutilmagan xatolik yuz berdi. Qayta urinib ko‘ring.');
    }
  }
}

/// Firestore xato kodini foydalanuvchiga tushunarli matnga aylantiradi.
/// (Stream'lardagi xatolar uchun ekranlar ham shu funksiyani ishlatadi.)
String mapFirestoreError(Object error) {
  if (error is FirebaseException) {
    switch (error.code) {
      case 'permission-denied':
        return 'Bu amal uchun sizda ruxsat yo‘q.';
      case 'unavailable':
        return 'Server bilan aloqa yo‘q. Internetni tekshiring.';
      case 'not-found':
        return 'Ma’lumot topilmadi (o‘chirilgan bo‘lishi mumkin).';
      case 'deadline-exceeded':
        return 'So‘rov vaqti tugadi. Qayta urinib ko‘ring.';
    }
  }
  if (error is DataException) return error.message;
  return 'Ma’lumotlar bilan ishlashda xatolik yuz berdi.';
}

/// Ma'lumotlar qatlami xatosi — UI'da to'g'ridan-to'g'ri ko'rsatiladigan
/// o'zbekcha matn bilan.
class DataException implements Exception {
  final String message;
  DataException(this.message);

  @override
  String toString() => message;
}
