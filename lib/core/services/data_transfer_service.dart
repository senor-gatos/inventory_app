import 'dart:io';
import 'package:csv/csv.dart';
import 'package:drift/drift.dart' show Value;
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:path/path.dart' as p;
import '../database/app_database.dart';

class ImportResult {
  final int added;
  final int skipped;

  const ImportResult({required this.added, required this.skipped});
}

class DataTransferService {
  final AppDatabase db;

  DataTransferService(this.db);

  /// Builds the CSV string from [products] + [catMap]. Exposed for testing.
  static String buildCsv(List<Product> products, Map<int, String> catMap) {
    final rows = <List<dynamic>>[
      ['name', 'barcode', 'category', 'quantity', 'threshold', 'unit'],
      for (final p in products)
        [
          p.name,
          p.barcode ?? '',
          catMap[p.categoryId] ?? '',
          p.quantity,
          p.threshold,
          p.unit,
        ],
    ];
    return const ListToCsvConverter().convert(rows);
  }

  Future<void> exportCsv() async {
    final products = await db.productsDao.getAll();
    final categories = await db.categoriesDao.getAll();
    final catMap = {for (final c in categories) c.id: c.name};

    final csv = buildCsv(products, catMap);
    final dir = await getApplicationDocumentsDirectory();
    final now = DateTime.now();
    final filename =
        'inventory_${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}.csv';
    final file = File(p.join(dir.path, filename));
    await file.writeAsString(csv);
    await Share.shareXFiles([XFile(file.path)]);
  }

  Future<void> exportDatabase() async {
    final dbDir = await getApplicationDocumentsDirectory();
    final dbFile = File(p.join(dbDir.path, 'inventory.db'));
    if (!dbFile.existsSync()) return;
    await Share.shareXFiles([XFile(dbFile.path)]);
  }

  /// Pass [testFilePath] to bypass the file picker in unit tests.
  Future<ImportResult> importCsv({String? testFilePath}) async {
    String? path = testFilePath;
    if (path == null) {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['csv'],
      );
      if (result == null || result.files.single.path == null) {
        return const ImportResult(added: 0, skipped: 0);
      }
      path = result.files.single.path!;
    }

    final file = File(path);
    final content = await file.readAsString();
    final rows = const CsvToListConverter().convert(content, eol: '\n');
    if (rows.length <= 1) return const ImportResult(added: 0, skipped: 0);

    final categories = await db.categoriesDao.getAll();
    final catByName = {
      for (final c in categories) c.name.toLowerCase(): c.id,
    };
    final defaultCatId = categories.isNotEmpty ? categories.first.id : 1;

    int added = 0;
    int skipped = 0;

    for (final row in rows.skip(1)) {
      if (row.length < 6) continue;
      final name = row[0].toString().trim();
      final barcode = row[1].toString().trim();
      final catName = row[2].toString().trim();
      final quantity = int.tryParse(row[3].toString()) ?? 0;
      final threshold = int.tryParse(row[4].toString()) ?? 5;
      final unit = row[5].toString().trim().ifEmpty('units');

      if (name.isEmpty) continue;

      // Deduplicate by barcode, then by name
      if (barcode.isNotEmpty) {
        final existing = await db.productsDao.getByBarcode(barcode);
        if (existing != null) {
          skipped++;
          continue;
        }
      } else {
        final existing = await db.productsDao.getByName(name);
        if (existing != null) {
          skipped++;
          continue;
        }
      }

      final catId = catByName[catName.toLowerCase()] ?? defaultCatId;
      await db.productsDao.insertProduct(
        ProductsCompanion(
          name: Value(name),
          barcode: barcode.isNotEmpty ? Value(barcode) : const Value.absent(),
          categoryId: Value(catId),
          quantity: Value(quantity),
          threshold: Value(threshold),
          unit: Value(unit),
          createdAt: Value(DateTime.now()),
          updatedAt: Value(DateTime.now()),
        ),
      );
      added++;
    }

    return ImportResult(added: added, skipped: skipped);
  }

  Future<bool> restoreDatabase() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.any,
    );
    if (result == null || result.files.single.path == null) return false;

    final source = File(result.files.single.path!);
    final dbDir = await getApplicationDocumentsDirectory();
    final dest = File(p.join(dbDir.path, 'inventory.db'));

    await db.close();
    await source.copy(dest.path);
    return true;
  }
}

extension on String {
  String ifEmpty(String fallback) => isEmpty ? fallback : this;
}
