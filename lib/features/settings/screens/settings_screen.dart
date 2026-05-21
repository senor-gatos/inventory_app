import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/services/data_transfer_service.dart';
import '../../../core/services/expiry_service.dart';
import '../../../core/theme/theme_provider.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final db = ref.read(appDatabaseProvider);
    final transfer = DataTransferService(db);
    final isDark = ref.watch(themeModeProvider) == ThemeMode.dark;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          _SectionHeader('Appearance'),
          SwitchListTile(
            secondary: const Icon(Icons.dark_mode_outlined),
            title: const Text('Dark mode'),
            value: isDark,
            onChanged: (_) => ref.read(themeModeProvider.notifier).toggle(),
          ),
          const Divider(),
          _SectionHeader('Notifications'),
          ListTile(
            leading: const Icon(Icons.event_busy_outlined),
            title: const Text('Expiry alert'),
            subtitle: Text(
                'Notify ${ref.watch(expiryAlertDaysProvider)} days before expiration'),
            trailing: DropdownButton<int>(
              value: ref.watch(expiryAlertDaysProvider),
              underline: const SizedBox.shrink(),
              items: const [
                DropdownMenuItem(value: 3,  child: Text('3 days')),
                DropdownMenuItem(value: 7,  child: Text('7 days')),
                DropdownMenuItem(value: 14, child: Text('14 days')),
                DropdownMenuItem(value: 30, child: Text('30 days')),
              ],
              onChanged: (v) {
                if (v != null) ref.read(expiryAlertDaysProvider.notifier).set(v);
              },
            ),
          ),
          const Divider(),
          _SectionHeader('Categories'),
          ListTile(
            leading: const Icon(Icons.label_outline),
            title: const Text('Manage Categories'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/settings/categories'),
          ),
          const Divider(),
          _SectionHeader('Data & Backup'),
          ListTile(
            leading: const Icon(Icons.upload_file),
            title: const Text('Export as CSV'),
            subtitle: const Text('Share a spreadsheet of your inventory'),
            onTap: () => _run(context, transfer.exportCsv),
          ),
          ListTile(
            leading: const Icon(Icons.save_alt),
            title: const Text('Backup database'),
            subtitle: const Text('Share the raw .db file for a full backup'),
            onTap: () => _run(context, transfer.exportDatabase),
          ),
          ListTile(
            leading: const Icon(Icons.download),
            title: const Text('Import CSV'),
            subtitle: const Text('Add products from a spreadsheet (deduplicates)'),
            onTap: () => _import(context, transfer),
          ),
          ListTile(
            leading: const Icon(Icons.restore),
            title: const Text('Restore from backup'),
            subtitle: const Text('Replace the database with a .db backup file'),
            onTap: () => _restore(context, transfer),
          ),
        ],
      ),
    );
  }

  Future<void> _run(BuildContext context, Future<void> Function() action) async {
    try {
      await action();
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  Future<void> _import(BuildContext context, DataTransferService transfer) async {
    try {
      final result = await transfer.importCsv();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${result.added} product(s) added, ${result.skipped} skipped as duplicates',
            ),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Import failed: $e')),
        );
      }
    }
  }

  Future<void> _restore(
      BuildContext context, DataTransferService transfer) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Restore database?'),
        content: const Text(
            'This will replace ALL your current inventory data with the backup. This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Restore'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await transfer.restoreDatabase();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Database restored — please restart the app')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Restore failed: $e')),
        );
      }
    }
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader(this.title);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Text(
        title,
        style: Theme.of(context)
            .textTheme
            .labelMedium
            ?.copyWith(color: Theme.of(context).colorScheme.primary),
      ),
    );
  }
}
