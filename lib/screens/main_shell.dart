import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme/app_theme.dart';
import '../providers/cart_provider.dart';
import '../providers/catalog_provider.dart';
import 'cart_screen.dart';
import 'catalog_screen.dart';
import 'home_screen.dart';
import 'profile_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _tabIndex = 0;
  int _searchFocusTrigger = 0;

  void _openCatalog({
    String? brandSlug,
    String? categorySlug,
    String? initialSearch,
    bool onSaleOnly = false,
    bool focusSearch = false,
  }) {
    final catalog = context.read<CatalogProvider>();
    final hasSpecificFilter = brandSlug != null ||
        categorySlug != null ||
        initialSearch != null ||
        onSaleOnly;

    if (hasSpecificFilter) {
      catalog.applyFilter(
        CatalogFilter(
          brandSlug: brandSlug,
          categorySlug: categorySlug,
          search: initialSearch ?? '',
          onSale: onSaleOnly,
        ),
      );
    } else if (catalog.products.isEmpty) {
      catalog.loadCatalog(reset: true);
    }

    setState(() {
      _tabIndex = 1;
      if (focusSearch) _searchFocusTrigger++;
    });
  }

  @override
  Widget build(BuildContext context) {
    final cartCount = context.watch<CartProvider>().itemCount;

    return Scaffold(
      body: IndexedStack(
        index: _tabIndex,
        children: [
          HomeScreen(onOpenCatalog: _openCatalog),
          CatalogScreen(focusTrigger: _searchFocusTrigger),
          CartScreen(
            onBrowseCatalog: () => setState(() => _tabIndex = 1),
          ),
          const ProfileScreen(),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: NavigationBar(
          selectedIndex: _tabIndex,
          onDestinationSelected: (idx) => setState(() => _tabIndex = idx),
          destinations: [
            const NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home_rounded),
              label: 'Home',
            ),
            const NavigationDestination(
              icon: Icon(Icons.grid_view_outlined),
              selectedIcon: Icon(Icons.grid_view_rounded),
              label: 'Catalog',
            ),
            NavigationDestination(
              icon: Badge(
                isLabelVisible: cartCount > 0,
                label: Text('$cartCount'),
                child: const Icon(Icons.shopping_bag_outlined),
              ),
              selectedIcon: Badge(
                isLabelVisible: cartCount > 0,
                label: Text('$cartCount'),
                child: const Icon(Icons.shopping_bag_rounded),
              ),
              label: 'Cart',
            ),
            const NavigationDestination(
              icon: Icon(Icons.person_outline_rounded),
              selectedIcon: Icon(Icons.person_rounded),
              label: 'Account',
            ),
          ],
        ),
      ),
    );
  }
}
