import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../features/products/screens/product_list_screen.dart';
import '../../features/products/screens/add_edit_product_screen.dart';
import '../../features/shopping_list/screens/shopping_list_screen.dart';
import '../../features/settings/screens/settings_screen.dart';
import '../../features/settings/screens/manage_categories_screen.dart';

final appRouter = GoRouter(
  initialLocation: '/',
  routes: [
    ShellRoute(
      builder: (context, _, child) => AppShell(child: child),
      routes: [
        GoRoute(path: '/', builder: (_, _) => const ProductListScreen()),
        GoRoute(path: '/shopping-list', builder: (_, _) => const ShoppingListScreen()),
        GoRoute(path: '/settings', builder: (_, _) => const SettingsScreen()),
      ],
    ),
    GoRoute(path: '/product/add', builder: (_, _) => const AddEditProductScreen()),
    GoRoute(
      path: '/product/:id/edit',
      builder: (_, state) => AddEditProductScreen(
        productId: int.parse(state.pathParameters['id']!),
      ),
    ),
    GoRoute(path: '/settings/categories', builder: (_, _) => const ManageCategoriesScreen()),
  ],
);

class AppShell extends StatelessWidget {
  final Widget child;
  const AppShell({super.key, required this.child});

  static const _tabs = ['/', '/shopping-list', '/settings'];

  @override
  Widget build(BuildContext context) {
    final location = GoRouterState.of(context).uri.toString();
    final currentIndex = _tabs.indexWhere((t) => location == t).clamp(0, 2);

    return Scaffold(
      body: child,
      bottomNavigationBar: NavigationBar(
        selectedIndex: currentIndex,
        onDestinationSelected: (i) => context.go(_tabs[i]),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.inventory_2), label: 'Inventory'),
          NavigationDestination(icon: Icon(Icons.shopping_cart), label: 'Shopping List'),
          NavigationDestination(icon: Icon(Icons.settings), label: 'Settings'),
        ],
      ),
    );
  }
}
