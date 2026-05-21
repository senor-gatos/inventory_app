import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/app_database.dart';
import '../providers/filter_providers.dart';

class CategoryFilterBar extends ConsumerWidget {
  final List<Category> categories;

  const CategoryFilterBar({super.key, required this.categories});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(selectedCategoryProvider);

    return SizedBox(
      height: 40,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        children: [
          _Chip(label: 'All', selected: selected == null, onTap: () {
            ref.read(selectedCategoryProvider.notifier).select(null);
          }),
          for (final cat in categories)
            _Chip(
              label: cat.name,
              selected: selected == cat.id,
              color: Color(cat.colorValue),
              onTap: () =>
                  ref.read(selectedCategoryProvider.notifier).select(cat.id),
            ),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final String label;
  final bool selected;
  final Color? color;
  final VoidCallback onTap;

  const _Chip({
    required this.label,
    required this.selected,
    this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onTap(),
        selectedColor: color ?? scheme.primaryContainer,
        checkmarkColor: scheme.onPrimaryContainer,
      ),
    );
  }
}
