import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/services/product_lookup_service.dart';
import '../providers/categories_provider.dart';

const _units = ['units', 'pcs', 'kg', 'g', 'L', 'mL', 'bottles', 'boxes', 'bags'];

String _fmtDate(DateTime d) {
  const m = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
  return '${m[d.month - 1]} ${d.day}, ${d.year}';
}

class AddEditProductScreen extends ConsumerStatefulWidget {
  final int? productId;
  const AddEditProductScreen({super.key, this.productId});

  @override
  ConsumerState<AddEditProductScreen> createState() => _AddEditProductScreenState();
}

class _AddEditProductScreenState extends ConsumerState<AddEditProductScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _barcodeCtrl = TextEditingController();
  final _quantityCtrl = TextEditingController(text: '0');
  final _thresholdCtrl = TextEditingController(text: '5');

  int? _selectedCategoryId;
  String _selectedUnit = 'units';
  DateTime? _expirationDate;
  bool _loading = false;
  bool _lookingUp = false;
  Product? _original;

  bool get _isEdit => widget.productId != null;

  @override
  void initState() {
    super.initState();
    if (_isEdit) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _loadProduct());
    }
  }

  Future<void> _loadProduct() async {
    final db = ref.read(appDatabaseProvider);
    final all = await db.productsDao.getAll();
    final product = all.where((p) => p.id == widget.productId).firstOrNull;
    if (product == null) return;
    setState(() {
      _original = product;
      _nameCtrl.text = product.name;
      _barcodeCtrl.text = product.barcode ?? '';
      _quantityCtrl.text = product.quantity.toString();
      _thresholdCtrl.text = product.threshold.toString();
      _selectedCategoryId = product.categoryId;
      _selectedUnit = product.unit;
      _expirationDate = product.expirationDate;
    });
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _barcodeCtrl.dispose();
    _quantityCtrl.dispose();
    _thresholdCtrl.dispose();
    super.dispose();
  }

  Future<void> _scanBarcode() async {
    final result = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => const _BarcodeScannerPage()),
    );
    if (result == null) return;
    _barcodeCtrl.text = result;
    await _lookupBarcode(result);
  }

  Future<void> _lookupBarcode(String barcode) async {
    if (barcode.isEmpty) return;
    setState(() => _lookingUp = true);
    final draft = await ProductLookupService.lookup(barcode);
    setState(() => _lookingUp = false);

    if (draft == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Product not found — enter details manually')),
        );
      }
      return;
    }

    _nameCtrl.text = draft.name;
    if (draft.suggestedCategory != null) {
      final cats = ref.read(categoriesProvider).valueOrNull ?? [];
      final match = cats.where((c) => c.name == draft.suggestedCategory).firstOrNull;
      if (match != null) setState(() => _selectedCategoryId = match.id);
    }
  }

  Future<void> _pickExpirationDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _expirationDate ?? DateTime.now().add(const Duration(days: 30)),
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 365 * 10)),
    );
    if (picked != null) setState(() => _expirationDate = picked);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedCategoryId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a category')),
      );
      return;
    }

    setState(() => _loading = true);
    final db = ref.read(appDatabaseProvider);
    final barcode = _barcodeCtrl.text.trim().nullIfEmpty;
    final quantity = int.tryParse(_quantityCtrl.text) ?? 0;
    final threshold = int.tryParse(_thresholdCtrl.text) ?? 5;

    if (_isEdit && _original != null) {
      await db.productsDao.updateProduct(
        ProductsCompanion(
          id: Value(_original!.id),
          name: Value(_nameCtrl.text.trim()),
          barcode: Value(barcode),
          categoryId: Value(_selectedCategoryId!),
          quantity: Value(quantity),
          threshold: Value(threshold),
          unit: Value(_selectedUnit),
          expirationDate: Value(_expirationDate),
          updatedAt: Value(DateTime.now()),
        ),
      );
    } else {
      await db.productsDao.insertProduct(
        ProductsCompanion(
          name: Value(_nameCtrl.text.trim()),
          barcode: Value(barcode),
          categoryId: Value(_selectedCategoryId!),
          quantity: Value(quantity),
          threshold: Value(threshold),
          unit: Value(_selectedUnit),
          expirationDate: Value(_expirationDate),
          createdAt: Value(DateTime.now()),
          updatedAt: Value(DateTime.now()),
        ),
      );
    }

    setState(() => _loading = false);
    if (mounted) context.pop();
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete product?'),
        content: Text('Remove "${_original?.name}" from inventory?'),
        actions: [
          TextButton(onPressed: () => ctx.pop(false), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => ctx.pop(true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    final db = ref.read(appDatabaseProvider);
    await db.productsDao.deleteById(_original!.id);
    if (mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final categoriesAsync = ref.watch(categoriesProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? 'Edit Product' : 'Add Product'),
        actions: [
          if (_isEdit)
            IconButton(
              icon: const Icon(Icons.delete_outline),
              tooltip: 'Delete',
              onPressed: _delete,
            ),
        ],
      ),
      body: categoriesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (categories) => _buildForm(categories),
      ),
    );
  }

  Widget _buildForm(List<Category> categories) {
    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Barcode
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: _barcodeCtrl,
                  decoration: const InputDecoration(labelText: 'Barcode (optional)'),
                  keyboardType: TextInputType.number,
                  onChanged: (v) { if (v.length > 7) _lookupBarcode(v); },
                ),
              ),
              const SizedBox(width: 8),
              if (_lookingUp)
                const Padding(
                  padding: EdgeInsets.all(12),
                  child: SizedBox(width: 24, height: 24,
                      child: CircularProgressIndicator(strokeWidth: 2)),
                )
              else
                IconButton.filled(
                  icon: const Icon(Icons.qr_code_scanner),
                  tooltip: 'Scan barcode',
                  onPressed: _scanBarcode,
                ),
            ],
          ),
          const SizedBox(height: 14),

          // Name
          TextFormField(
            controller: _nameCtrl,
            decoration: const InputDecoration(labelText: 'Product name *'),
            textCapitalization: TextCapitalization.words,
            validator: (v) =>
                (v == null || v.trim().isEmpty) ? 'Name is required' : null,
          ),
          const SizedBox(height: 14),

          // Category
          DropdownButtonFormField<int>(
            key: ValueKey(_selectedCategoryId),
            initialValue: _selectedCategoryId,
            decoration: const InputDecoration(labelText: 'Category *'),
            items: [
              for (final c in categories)
                DropdownMenuItem(value: c.id, child: Text(c.name)),
            ],
            onChanged: (v) => setState(() => _selectedCategoryId = v),
            validator: (v) => v == null ? 'Select a category' : null,
          ),
          const SizedBox(height: 14),

          // Quantity + unit
          Row(
            children: [
              Expanded(
                flex: 2,
                child: TextFormField(
                  controller: _quantityCtrl,
                  decoration: const InputDecoration(labelText: 'Quantity'),
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 3,
                child: DropdownButtonFormField<String>(
                  key: ValueKey(_selectedUnit),
                  initialValue: _selectedUnit,
                  decoration: const InputDecoration(labelText: 'Unit'),
                  items: [
                    for (final u in _units)
                      DropdownMenuItem(value: u, child: Text(u)),
                  ],
                  onChanged: (v) => setState(() => _selectedUnit = v!),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Threshold
          TextFormField(
            controller: _thresholdCtrl,
            decoration: const InputDecoration(
              labelText: 'Low-stock threshold',
              helperText: 'Alert when quantity falls to or below this number',
            ),
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          ),
          const SizedBox(height: 14),

          // Expiration date
          InputDecorator(
            decoration: const InputDecoration(labelText: 'Expiration date (optional)'),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    _expirationDate != null ? _fmtDate(_expirationDate!) : 'Not set',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: _expirationDate == null
                              ? Theme.of(context).colorScheme.outline
                              : null,
                        ),
                  ),
                ),
                if (_expirationDate != null)
                  IconButton(
                    icon: const Icon(Icons.clear, size: 18),
                    tooltip: 'Clear',
                    onPressed: () => setState(() => _expirationDate = null),
                  ),
                TextButton(
                  onPressed: _pickExpirationDate,
                  child: Text(_expirationDate == null ? 'Set date' : 'Change'),
                ),
              ],
            ),
          ),

          // Date info (edit mode only)
          if (_isEdit && _original != null) ...[
            const SizedBox(height: 12),
            Text(
              'Added: ${_fmtDate(_original!.createdAt)}'
              '${_original!.purchasedAt != null ? '   ·   Last purchased: ${_fmtDate(_original!.purchasedAt!)}' : ''}',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.outline,
                  ),
            ),
          ],

          const SizedBox(height: 28),

          FilledButton(
            onPressed: _loading ? null : _save,
            child: _loading
                ? const SizedBox(
                    height: 20, width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : Text(_isEdit ? 'Save changes' : 'Add product'),
          ),
        ],
      ),
    );
  }
}

class _BarcodeScannerPage extends StatefulWidget {
  const _BarcodeScannerPage();

  @override
  State<_BarcodeScannerPage> createState() => _BarcodeScannerPageState();
}

class _BarcodeScannerPageState extends State<_BarcodeScannerPage> {
  bool _scanned = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Scan Barcode')),
      body: MobileScanner(
        onDetect: (capture) {
          if (_scanned) return;
          final barcode = capture.barcodes.firstOrNull?.rawValue;
          if (barcode != null) {
            setState(() => _scanned = true);
            Navigator.of(context).pop(barcode);
          }
        },
      ),
    );
  }
}

extension on String {
  String? get nullIfEmpty => trim().isEmpty ? null : trim();
}
