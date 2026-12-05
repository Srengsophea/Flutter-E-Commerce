import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/formatters.dart';
import '../models/product.dart';
import '../providers/catalog_provider.dart';
import '../services/catalog_service.dart';
import '../widgets/network_phone_image.dart';
import '../widgets/product_card.dart';
import 'product_detail_screen.dart';

class CatalogScreen extends StatefulWidget {
  const CatalogScreen({
    super.key,
    this.focusTrigger = 0,
  });

  final int focusTrigger;

  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends State<CatalogScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  final FocusNode _searchFocus = FocusNode();
  final ScrollController _scrollCtrl = ScrollController();
  final CatalogService _catalogService = CatalogService();

  Timer? _debounce;
  List<Product> _suggestions = [];
  bool _showSuggestions = false;

  static const List<MapEntry<String, String>> _sortOptions = [
    MapEntry('featured', 'Featured'),
    MapEntry('best_selling', 'Best Selling'),
    MapEntry('newest', 'Newest'),
    MapEntry('price_asc', 'Price: Low to High'),
    MapEntry('price_desc', 'Price: High to Low'),
    MapEntry('highest_rated', 'Highest Rated'),
  ];

  @override
  void initState() {
    super.initState();
    _scrollCtrl.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final catalog = context.read<CatalogProvider>();
      _searchCtrl.text = catalog.filter.search;
      if (catalog.products.isEmpty && !catalog.loadingCatalog) {
        catalog.loadCatalog(reset: true);
      }
    });
  }

  @override
  void didUpdateWidget(covariant CatalogScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    final currentSearch = context.read<CatalogProvider>().filter.search;
    if (_searchCtrl.text != currentSearch) {
      _searchCtrl.text = currentSearch;
    }
    if (widget.focusTrigger != oldWidget.focusTrigger) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _searchFocus.requestFocus();
      });
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    _searchFocus.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollCtrl.position.pixels >=
        _scrollCtrl.position.maxScrollExtent - 280) {
      context.read<CatalogProvider>().loadCatalog(reset: false);
    }
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    if (value.trim().isEmpty) {
      setState(() {
        _suggestions = [];
        _showSuggestions = false;
      });
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 280), () async {
      final list = await _catalogService.fetchSuggestions(value);
      if (!mounted) return;
      setState(() {
        _suggestions = list;
        _showSuggestions = list.isNotEmpty && _searchFocus.hasFocus;
      });
    });
  }

  void _submitSearch(String value) {
    setState(() => _showSuggestions = false);
    _searchFocus.unfocus();
    final catalog = context.read<CatalogProvider>();
    catalog.applyFilter(catalog.filter.copyWith(search: value.trim()));
  }

  Future<void> _openFilterSheet() async {
    final catalog = context.read<CatalogProvider>();
    final updated = await showModalBottomSheet<CatalogFilter>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _FilterSheet(
        initial: catalog.filter,
        sortOptions: _sortOptions,
      ),
    );
    if (updated != null && mounted) {
      await catalog.applyFilter(updated);
    }
  }

  @override
  Widget build(BuildContext context) {
    final catalog = context.watch<CatalogProvider>();
    final filter = catalog.filter;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Catalog'),
        actions: [
          if (filter.hasActiveFilters)
            TextButton(
              onPressed: () {
                _searchCtrl.clear();
                catalog.resetFilters();
              },
              child: const Text('Reset'),
            ),
          IconButton(
            tooltip: 'Filter & Sort',
            onPressed: _openFilterSheet,
            icon: const Icon(Icons.tune_rounded),
          ),
        ],
      ),
      body: Column(
        children: [
          // Search Bar
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: Column(
              children: [
                TextField(
                  controller: _searchCtrl,
                  focusNode: _searchFocus,
                  onChanged: _onSearchChanged,
                  onSubmitted: _submitSearch,
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: 'Search model, brand, or SKU...',
                    prefixIcon: const Icon(Icons.search_rounded, size: 20),
                    suffixIcon: _searchCtrl.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.close_rounded, size: 18),
                            onPressed: () {
                              _searchCtrl.clear();
                              _submitSearch('');
                            },
                          )
                        : null,
                  ),
                ),
                if (_showSuggestions && _suggestions.isNotEmpty)
                  Container(
                    margin: const EdgeInsets.only(top: 6),
                    constraints: const BoxConstraints(maxHeight: 250),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.border),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.06),
                          blurRadius: 16,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: _suggestions.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (_, index) {
                        final item = _suggestions[index];
                        return ListTile(
                          dense: true,
                          leading: SizedBox(
                            width: 38,
                            height: 38,
                            child: NetworkPhoneImage(
                              url: item.displayImageUrl,
                              padding: const EdgeInsets.all(4),
                              borderRadius: 8,
                            ),
                          ),
                          title: Text(
                            item.name,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 13.5,
                            ),
                          ),
                          subtitle: Text(
                            item.brand?.name ?? '',
                            style: const TextStyle(fontSize: 11.5),
                          ),
                          trailing: Text(
                            Formatters.price(item.effectivePrice),
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                          onTap: () {
                            setState(() => _showSuggestions = false);
                            _searchFocus.unfocus();
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) =>
                                    ProductDetailScreen(slug: item.slug),
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),

          // Brand Filter Pills
          if (catalog.brands.isNotEmpty)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: _StudioFilterPill(
                      label: 'All Brands',
                      selected: filter.brandSlug == null,
                      onTap: () => catalog.applyFilter(
                        filter.copyWith(clearBrand: true),
                      ),
                    ),
                  ),
                  ...catalog.brands.map(
                    (b) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: _StudioFilterPill(
                        label: b.name,
                        selected: filter.brandSlug == b.slug,
                        onTap: () => catalog.applyFilter(
                          filter.brandSlug == b.slug
                              ? filter.copyWith(clearBrand: true)
                              : filter.copyWith(brandSlug: b.slug),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

          // Result count + Quick Sort / Sale toggles
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '${catalog.meta.total} smartphones',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.inkMuted,
                    ),
                  ),
                ),
                InkWell(
                  onTap: () => catalog.applyFilter(
                    filter.copyWith(onSale: !filter.onSale),
                  ),
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: filter.onSale
                          ? AppColors.dangerSoft
                          : AppColors.surfaceMuted,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: filter.onSale
                            ? AppColors.danger.withValues(alpha: 0.4)
                            : AppColors.border,
                      ),
                    ),
                    child: Text(
                      'On Sale',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: filter.onSale
                            ? AppColors.danger
                            : AppColors.inkSecondary,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                InkWell(
                  onTap: _openFilterSheet,
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceMuted,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.sort_rounded, size: 14),
                        const SizedBox(width: 4),
                        Text(
                          _sortOptions
                              .firstWhere(
                                (e) => e.key == filter.sort,
                                orElse: () => _sortOptions.first,
                              )
                              .value,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Product Grid
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => catalog.loadCatalog(reset: true),
              child: _buildBody(catalog),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(CatalogProvider catalog) {
    if (catalog.loadingCatalog && catalog.products.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (catalog.catalogError != null && catalog.products.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.cloud_off_rounded,
                size: 42,
                color: AppColors.inkMuted,
              ),
              const SizedBox(height: 12),
              Text(
                catalog.catalogError!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.inkSecondary),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => catalog.loadCatalog(reset: true),
                child: const Text('Try Again'),
              ),
            ],
          ),
        ),
      );
    }
    if (catalog.products.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.smartphone_rounded,
                size: 44,
                color: AppColors.inkSubtle,
              ),
              const SizedBox(height: 12),
              const Text(
                'No matching phones found',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              const Text(
                'Try clearing filters or searching for another model.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.inkMuted, fontSize: 13),
              ),
              const SizedBox(height: 16),
              OutlinedButton(
                onPressed: () {
                  _searchCtrl.clear();
                  catalog.resetFilters();
                },
                child: const Text('Clear Filters'),
              ),
            ],
          ),
        ),
      );
    }

    return CustomScrollView(
      controller: _scrollCtrl,
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
          sliver: SliverGrid(
            delegate: SliverChildBuilderDelegate(
              (context, index) {
                final product = catalog.products[index];
                return ProductCard(
                  product: product,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => ProductDetailScreen(slug: product.slug),
                    ),
                  ),
                );
              },
              childCount: catalog.products.length,
            ),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 0.68,
            ),
          ),
        ),
        if (catalog.loadingMore)
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(child: CircularProgressIndicator()),
            ),
          ),
      ],
    );
  }
}

class _FilterSheet extends StatefulWidget {
  const _FilterSheet({
    required this.initial,
    required this.sortOptions,
  });

  final CatalogFilter initial;
  final List<MapEntry<String, String>> sortOptions;

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late String _sort;
  late bool _inStock;
  late bool _onSale;
  String? _storage;
  String? _ram;
  final TextEditingController _minCtrl = TextEditingController();
  final TextEditingController _maxCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _sort = widget.initial.sort;
    _inStock = widget.initial.inStock;
    _onSale = widget.initial.onSale;
    _storage = widget.initial.storage;
    _ram = widget.initial.ram;
    if (widget.initial.minPrice != null) {
      _minCtrl.text = widget.initial.minPrice!.toStringAsFixed(0);
    }
    if (widget.initial.maxPrice != null) {
      _maxCtrl.text = widget.initial.maxPrice!.toStringAsFixed(0);
    }
  }

  @override
  void dispose() {
    _minCtrl.dispose();
    _maxCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 14, 20, 20 + bottomInset),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.borderStrong,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Filter & Sort',
                    style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
                  ),
                ),
                TextButton(
                  onPressed: () =>
                      Navigator.of(context).pop(const CatalogFilter()),
                  child: const Text('Reset All'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Text(
              'Sort By',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: widget.sortOptions.map((opt) {
                return _StudioFilterPill(
                  label: opt.value,
                  selected: _sort == opt.key,
                  onTap: () => setState(() => _sort = opt.key),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
            const Text(
              'Price Range (USD)',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _minCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Min (\$)',
                      hintText: '0',
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _maxCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Max (\$)',
                      hintText: '2000',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Text(
              'Storage',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: ['128GB', '256GB', '512GB', '1TB'].map((cap) {
                return _StudioFilterPill(
                  label: cap,
                  selected: _storage == cap,
                  onTap: () => setState(
                    () => _storage = _storage == cap ? null : cap,
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
            const Text(
              'RAM',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: ['8GB', '12GB', '16GB'].map((r) {
                return _StudioFilterPill(
                  label: r,
                  selected: _ram == r,
                  onTap: () => setState(() => _ram = _ram == r ? null : r),
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('In Stock Only'),
              value: _inStock,
              onChanged: (v) => setState(() => _inStock = v),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('On Sale Only'),
              value: _onSale,
              onChanged: (v) => setState(() => _onSale = v),
            ),
            const SizedBox(height: 14),
            ElevatedButton(
              onPressed: () {
                final minP = double.tryParse(_minCtrl.text.trim());
                final maxP = double.tryParse(_maxCtrl.text.trim());
                Navigator.of(context).pop(
                  widget.initial.copyWith(
                    sort: _sort,
                    inStock: _inStock,
                    onSale: _onSale,
                    minPrice: minP,
                    clearMinPrice: minP == null,
                    maxPrice: maxP,
                    clearMaxPrice: maxP == null,
                    storage: _storage,
                    clearStorage: _storage == null,
                    ram: _ram,
                    clearRam: _ram == null,
                  ),
                );
              },
              child: const Text('Apply Filters'),
            ),
          ],
        ),
      ),
    );
  }
}

class _StudioFilterPill extends StatelessWidget {
  const _StudioFilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.brand50 : AppColors.background,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: selected ? AppColors.brand600 : AppColors.border,
          width: selected ? 1.5 : 1,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
              color: selected ? AppColors.brand700 : AppColors.inkPrimary,
            ),
          ),
        ),
      ),
    );
  }
}
