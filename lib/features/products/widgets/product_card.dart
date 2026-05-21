import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/database/app_database.dart';
import '../../../core/theme/app_theme.dart';
import 'quantity_control.dart';

class ProductCard extends StatelessWidget {
  final Product product;
  final String categoryName;

  const ProductCard({
    super.key,
    required this.product,
    required this.categoryName,
  });

  bool get _isLowStock => product.quantity <= product.threshold;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Card(
      color: _isLowStock ? (isDark ? kLowStockBgDark : kLowStockBg) : null,
      shape: _isLowStock
          ? RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: const BorderSide(color: kLowStockBorder, width: 1.5),
            )
          : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          children: [
            if (_isLowStock)
              const Padding(
                padding: EdgeInsets.only(right: 8),
                child: Icon(Icons.warning_amber, color: kLowStockBorder, size: 20),
              ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name,
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Chip(
                        label: Text(categoryName),
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        labelStyle: Theme.of(context).textTheme.labelSmall,
                        padding: EdgeInsets.zero,
                        visualDensity: VisualDensity.compact,
                      ),
                      const SizedBox(width: 6),
                      Text(product.unit,
                          style: Theme.of(context).textTheme.bodySmall),
                      if (_isLowStock) ...[
                        const SizedBox(width: 6),
                        Text(
                          'Low (min ${product.threshold})',
                          style:
                              Theme.of(context).textTheme.labelSmall?.copyWith(
                                    color: kLowStockBorder,
                                    fontWeight: FontWeight.bold,
                                  ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            QuantityControl(product: product),
            const SizedBox(width: 4),
            IconButton(
              icon: const Icon(Icons.edit_outlined),
              tooltip: 'Edit',
              onPressed: () => context.push('/product/${product.id}/edit'),
            ),
          ],
        ),
      ),
    );
  }
}
