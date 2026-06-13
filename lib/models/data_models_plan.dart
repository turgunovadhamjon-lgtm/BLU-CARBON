// ============================================================================
//  FIRESTORE MA'LUMOTLAR MODELI — REJA (DATA MODEL PLAN)
// ============================================================================
//
// Bu fayl KOD emas — bu modellar uchun REJA / hujjat.
//
// Holat:
//   [x] users      → user_model.dart
//   [x] categories → category_model.dart
//   [x] products   → product_model.dart (origin/size/barcode bilan kengaytirildi)
//   [x] sales      → sale_model.dart (rejaga qo'shimcha: har qatorda unitCost —
//                    tannarx nusxasi; aralash to'lov; qarz; mijoz nusxasi)
//   [x] customers  → customer_model.dart (mijoz/tashkilot; qarz cheklardan
//                    hisoblanadi, alohida saqlanmaydi)
//
// ----------------------------------------------------------------------------
//  1) categories  (kategoriyalar)
// ----------------------------------------------------------------------------
//  Mahsulotlarni guruhlash uchun (masalan: "Kafel", "Granit", "Santexnika").
//
//  categories/{categoryId} {
//    id:        string    // hujjat id
//    name:      string    // kategoriya nomi
//    imageUrl:  string?    // Firebase Storage'dagi rasm (ixtiyoriy)
//    createdAt: timestamp
//  }
//
// ----------------------------------------------------------------------------
//  2) products  (mahsulotlar / ombor)
// ----------------------------------------------------------------------------
//  Sotuvga qo'yiladigan tovarlar va ularning ombordagi qoldig'i.
//
//  products/{productId} {
//    id:          string    // hujjat id
//    name:        string    // mahsulot nomi
//    categoryId:  string    // categories hujjatiga havola (FK)
//    sku:         string?    // artikul / shtrix-kod (ixtiyoriy)
//    price:       number     // sotish narxi
//    costPrice:   number?    // tannarx (foydani hisoblash uchun)
//    unit:        string     // o'lchov birligi: 'dona' | 'm2' | 'quti'
//    stockQty:    number     // ombordagi joriy qoldiq
//    imageUrl:    string?    // Firebase Storage rasm havolasi
//    isActive:    bool       // sotuvda ko'rsatilsinmi
//    createdAt:   timestamp
//    updatedAt:   timestamp
//  }
//
// ----------------------------------------------------------------------------
//  3) sales  (sotuvlar / kassa cheklari)
// ----------------------------------------------------------------------------
//  Har bir sotuv operatsiyasi (bitta chek) bitta hujjat.
//  Chekdagi tovarlar `items` massivida ichki obyekt sifatida saqlanadi
//  (denormalizatsiya — hisobotni tez o'qish uchun).
//
//  sales/{saleId} {
//    id:          string    // hujjat id
//    sellerId:    string    // sotuvni qilgan foydalanuvchi (users FK)
//    sellerName:  string    // tezkor ko'rsatish uchun nusxa
//    items: [               // chekdagi qatorlar
//      {
//        productId:  string
//        productName: string  // nusxa (mahsulot keyin o'zgarsa ham chek o'zgarmaydi)
//        unitPrice:  number
//        quantity:   number
//        lineTotal:  number   // unitPrice * quantity
//      },
//      ...
//    ],
//    totalAmount:  number    // chek umumiy summasi
//    paymentType:  string    // 'naqd' | 'plastik' | 'qarz'
//    createdAt:    timestamp  // sotuv vaqti (hisobotlar shu bo'yicha)
//  }
//
//  Eslatma: sotuv yozilganda mos `products.stockQty` kamaytiriladi
//  (keyinchalik tranzaksiya yoki Cloud Function orqali atomik qilamiz).
// ============================================================================
