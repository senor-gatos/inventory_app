import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/notifications/notification_service.dart';

class QuantityControl extends ConsumerWidget {
  final Product product;

  const QuantityControl({super.key, required this.product});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton.filled(
          icon: const Icon(Icons.remove),
          iconSize: 18,
          onPressed: product.quantity > 0
              ? () => _adjust(ref, product.quantity - 1)
              : null,
          style: IconButton.styleFrom(
            minimumSize: const Size(32, 32),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${product.quantity}',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              Text(
                product.unit,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: Theme.of(context).colorScheme.outline,
                    ),
              ),
            ],
          ),
        ),
        IconButton.filled(
          icon: const Icon(Icons.add),
          iconSize: 18,
          onPressed: () => _adjust(ref, product.quantity + 1),
          style: IconButton.styleFrom(
            minimumSize: const Size(32, 32),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
        ),
      ],
    );
  }

  Future<void> _adjust(WidgetRef ref, int newQty) async {
    final db = ref.read(appDatabaseProvider);
    await db.productsDao.updateQuantity(product.id, newQty);
    if (newQty <= product.threshold) {
      await NotificationService.showLowStockAlert(
        product.copyWith(quantity: newQty),
      );
    }
  }
}
