import 'package:flutter/material.dart';

import '../models/product_model.dart';
import '../utils/app_colors.dart';
import '../utils/formatters.dart';

/// Mahsulot kartasi — ro'yxat/grid'da bitta mahsulotni ko'rsatadi.
///
/// Chapda rasm (bo'lmasa belgi), o'rtada nom + kategoriya + narx,
/// o'ngda ombor qoldig'i. Qoldiq kam bo'lsa qizil ogohlantirish chiqadi.
class ProductCard extends StatelessWidget {
  final ProductModel product;

  /// Kategoriya nomi (id'dan tashqarida hal qilinadi — karta faqat ko'rsatadi).
  final String categoryName;
  final VoidCallback onTap;

  const ProductCard({
    super.key,
    required this.product,
    required this.categoryName,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              _ProductImage(imageUrl: product.imageUrl),
              const SizedBox(width: 12),

              // Nom, kategoriya, narx
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      product.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      [
                        if (categoryName.isNotEmpty) categoryName,
                        if (product.size.isNotEmpty) product.size,
                      ].join(' • '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      Formatters.price(product.salePrice),
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),

              // Ombor qoldig'i
              _StockBadge(
                quantity: product.quantity,
                isLow: product.isLowStock,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Mahsulot rasmi — URL bo'lmasa yoki yuklanmasa o'rinbosar belgi.
class _ProductImage extends StatelessWidget {
  final String imageUrl;
  const _ProductImage({required this.imageUrl});

  @override
  Widget build(BuildContext context) {
    final placeholder = Container(
      width: 64,
      height: 64,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(
        Icons.image_outlined,
        color: Theme.of(context).colorScheme.outline,
      ),
    );

    if (imageUrl.isEmpty) return placeholder;

    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Image.network(
        imageUrl,
        width: 64,
        height: 64,
        fit: BoxFit.cover,
        // Rasm yuklanmasa ham karta buzilmasin
        errorBuilder: (_, __, ___) => placeholder,
      ),
    );
  }
}

/// Ombor qoldig'i belgisi: kam bo'lsa qizil, aks holda neytral.
class _StockBadge extends StatelessWidget {
  final int quantity;
  final bool isLow;
  const _StockBadge({required this.quantity, required this.isLow});

  @override
  Widget build(BuildContext context) {
    final color = isLow ? AppColors.error : AppColors.success;

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Column(
            children: [
              Text(
                Formatters.number(quantity),
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              Text('dona', style: TextStyle(color: color, fontSize: 11)),
            ],
          ),
        ),
        if (isLow)
          const Padding(
            padding: EdgeInsets.only(top: 4),
            child: Text(
              'Kam qoldi!',
              style: TextStyle(
                color: AppColors.error,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
      ],
    );
  }
}
