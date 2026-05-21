import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/database/app_database.dart';
import '../../../core/services/expiry_service.dart';
import '../../../core/theme/app_theme.dart';
import 'quantity_control.dart';

class ProductCard extends ConsumerWidget {
  final Product product;
  final String categoryName;

  const ProductCard({
    super.key,
    required this.product,
    required this.categoryName,
  });

  bool get _isLowStock => product.quantity <= product.threshold;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final alertDays = ref.watch(expiryAlertDaysProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final exp = product.expirationDate;
    final daysLeft = exp != null ? ExpiryService.daysUntil(exp) : null;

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
                  Wrap(
                    spacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Chip(
                        label: Text(categoryName),
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        labelStyle: Theme.of(context).textTheme.labelSmall,
                        padding: EdgeInsets.zero,
                        visualDensity: VisualDensity.compact,
                      ),
                      Text(product.unit,
                          style: Theme.of(context).textTheme.bodySmall),
                      if (_isLowStock)
                        Text(
                          'Low (min ${product.threshold})',
                          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                color: kLowStockBorder,
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                          if (daysLeft != null)
                        _ExpiryBadge(daysLeft: daysLeft, alertDays: alertDays),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Added ${_fmtShort(product.createdAt)}, ${product.createdAt.year}',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: Theme.of(context).colorScheme.outline,
                        ),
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

String _fmtShort(DateTime d) {
  const m = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
  return '${m[d.month - 1]} ${d.day}';
}

class _ExpiryBadge extends StatelessWidget {
  final int daysLeft;
  final int alertDays;

  const _ExpiryBadge({required this.daysLeft, required this.alertDays});

  @override
  Widget build(BuildContext context) {
    final Color color;
    final String label;

    if (daysLeft < 0) {
      color = Colors.red;
      label = 'Expired ${-daysLeft}d ago';
    } else if (daysLeft == 0) {
      color = Colors.red;
      label = 'Expires today';
    } else if (daysLeft <= alertDays) {
      color = Colors.orange.shade700;
      label = 'Expires in ${daysLeft}d';
    } else {
      color = Theme.of(context).colorScheme.outline;
      final d = DateTime.now().add(Duration(days: daysLeft));
      const months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
      label = 'Exp ${months[d.month - 1]} ${d.year}';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(color: color),
      ),
    );
  }

}
