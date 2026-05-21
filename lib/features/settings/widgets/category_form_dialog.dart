import 'package:flutter/material.dart';
import '../../../core/database/app_database.dart';

const _palette = [
  Color(0xFF2E7D32), Color(0xFF1565C0), Color(0xFFAD1457),
  Color(0xFFE65100), Color(0xFF4527A0), Color(0xFF00838F),
  Color(0xFF558B2F), Color(0xFF6D4C41), Color(0xFF37474F),
  Color(0xFFF9A825),
];

const _icons = [
  Icons.fastfood, Icons.cleaning_services, Icons.face,
  Icons.devices, Icons.work, Icons.category,
  Icons.local_grocery_store, Icons.home, Icons.favorite,
  Icons.star,
];

class CategoryFormDialog extends StatefulWidget {
  final Category? existing;
  const CategoryFormDialog({super.key, this.existing});

  @override
  State<CategoryFormDialog> createState() => _CategoryFormDialogState();
}

class _CategoryFormDialogState extends State<CategoryFormDialog> {
  final _nameCtrl = TextEditingController();
  late Color _color;
  late IconData _icon;

  @override
  void initState() {
    super.initState();
    _nameCtrl.text = widget.existing?.name ?? '';
    _color = widget.existing != null
        ? Color(widget.existing!.colorValue)
        : _palette.first;
    _icon = widget.existing != null
        ? IconData(widget.existing!.iconCode, fontFamily: 'MaterialIcons')
        : _icons.first;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.existing == null ? 'Add Category' : 'Edit Category'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _nameCtrl,
              decoration: const InputDecoration(labelText: 'Category name'),
              textCapitalization: TextCapitalization.words,
            ),
            const SizedBox(height: 16),
            const Text('Color', style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final c in _palette)
                  GestureDetector(
                    onTap: () => setState(() => _color = c),
                    child: CircleAvatar(
                      radius: 16,
                      backgroundColor: c,
                      child: _color == c
                          ? const Icon(Icons.check, color: Colors.white, size: 16)
                          : null,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            const Text('Icon', style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final ic in _icons)
                  GestureDetector(
                    onTap: () => setState(() => _icon = ic),
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: _icon == ic ? _color : Colors.grey.shade200,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(ic,
                          color: _icon == ic ? Colors.white : Colors.grey.shade700),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            final name = _nameCtrl.text.trim();
            if (name.isEmpty) return;
            Navigator.of(context).pop({
              'name': name,
              'colorValue': _color.toARGB32(),
              'iconCode': _icon.codePoint,
            });
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}
