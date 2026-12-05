import 'package:flutter/foundation.dart' hide Category;
import '../models/brand.dart';
import '../models/product.dart';
import '../services/catalog_service.dart';

class CatalogFilter {
  const CatalogFilter({
    this.search = '',
    this.brandSlug,
    this.categorySlug,
    this.minPrice,
    this.maxPrice,
    this.ram,
    this.storage,
    this.inStock = false,
    this.onSale = false,
    this.featuredOnly = false,
    this.sort = 'featured',
  });

  final String search;
  final String? brandSlug;
  final String? categorySlug;
  final double? minPrice;
  final double? maxPrice;
  final String? ram;
  final String? storage;
  final bool inStock;
  final bool onSale;
  final bool featuredOnly;
  final String sort;

  bool get hasActiveFilters =>
      search.trim().isNotEmpty ||
      (brandSlug != null && brandSlug!.isNotEmpty) ||
      (categorySlug != null && categorySlug!.isNotEmpty) ||
      minPrice != null ||
      maxPrice != null ||
      (ram != null && ram!.isNotEmpty) ||
      (storage != null && storage!.isNotEmpty) ||
      inStock ||
      onSale ||
      featuredOnly;

  CatalogFilter copyWith({
    String? search,
    String? brandSlug,
    bool clearBrand = false,
    String? categorySlug,
    bool clearCategory = false,
    double? minPrice,
    bool clearMinPrice = false,
    double? maxPrice,
    bool clearMaxPrice = false,
    String? ram,
    bool clearRam = false,
    String? storage,
    bool clearStorage = false,
    bool? inStock,
    bool? onSale,
    bool? featuredOnly,
    String? sort,
  }) {
    return CatalogFilter(
      search: search ?? this.search,
      brandSlug: clearBrand ? null : (brandSlug ?? this.brandSlug),
      categorySlug: clearCategory ? null : (categorySlug ?? this.categorySlug),
      minPrice: clearMinPrice ? null : (minPrice ?? this.minPrice),
      maxPrice: clearMaxPrice ? null : (maxPrice ?? this.maxPrice),
      ram: clearRam ? null : (ram ?? this.ram),
      storage: clearStorage ? null : (storage ?? this.storage),
      inStock: inStock ?? this.inStock,
      onSale: onSale ?? this.onSale,
      featuredOnly: featuredOnly ?? this.featuredOnly,
      sort: sort ?? this.sort,
    );
  }
}

class CatalogProvider extends ChangeNotifier {
  CatalogProvider({CatalogService? service})
      : _service = service ?? CatalogService();

  final CatalogService _service;

  // Home data
  List<Product> _featured = [];
  List<Product> _bestsellers = [];
  List<Product> _deals = [];
  List<Brand> _brands = [];
  List<Category> _categories = [];
  bool _loadingHome = false;
  String? _homeError;

  // Catalog listing data
  List<Product> _products = [];
  PaginationMeta _meta = const PaginationMeta(
    currentPage: 1,
    lastPage: 1,
    perPage: 12,
    total: 0,
  );
  CatalogFilter _filter = const CatalogFilter();
  bool _loadingCatalog = false;
  bool _loadingMore = false;
  String? _catalogError;

  List<Product> get featured => _featured;
  List<Product> get bestsellers => _bestsellers;
  List<Product> get deals => _deals;
  List<Brand> get brands => _brands;
  List<Category> get categories => _categories;
  bool get loadingHome => _loadingHome;
  String? get homeError => _homeError;

  List<Product> get products => _products;
  PaginationMeta get meta => _meta;
  CatalogFilter get filter => _filter;
  bool get loadingCatalog => _loadingCatalog;
  bool get loadingMore => _loadingMore;
  String? get catalogError => _catalogError;
  bool get hasMore => _meta.hasMore;

  Future<void> loadHome() async {
    _loadingHome = true;
    _homeError = null;
    notifyListeners();
    try {
      final results = await Future.wait([
        _service.fetchProducts(featured: true, perPage: 6),
        _service.fetchProducts(sort: 'best_selling', perPage: 8),
        _service.fetchProducts(onSale: true, perPage: 6, sort: 'featured'),
        _service.fetchBrands(),
        _service.fetchCategories(),
      ]);
      _featured = (results[0] as ProductsPageResult).items;
      _bestsellers = (results[1] as ProductsPageResult).items;
      _deals = (results[2] as ProductsPageResult).items;
      _brands = results[3] as List<Brand>;
      _categories = results[4] as List<Category>;
    } catch (e) {
      _homeError = e.toString();
    } finally {
      _loadingHome = false;
      notifyListeners();
    }
  }

  Future<void> applyFilter(CatalogFilter newFilter) async {
    _filter = newFilter;
    await loadCatalog(reset: true);
  }

  Future<void> resetFilters() async {
    _filter = const CatalogFilter();
    await loadCatalog(reset: true);
  }

  Future<void> loadCatalog({bool reset = true}) async {
    if (reset) {
      _loadingCatalog = true;
      _catalogError = null;
      notifyListeners();
    } else {
      if (_loadingMore || !_meta.hasMore) return;
      _loadingMore = true;
      notifyListeners();
    }

    final targetPage = reset ? 1 : _meta.currentPage + 1;
    try {
      final res = await _service.fetchProducts(
        page: targetPage,
        perPage: 12,
        search: _filter.search,
        brand: _filter.brandSlug,
        category: _filter.categorySlug,
        minPrice: _filter.minPrice,
        maxPrice: _filter.maxPrice,
        ram: _filter.ram,
        storage: _filter.storage,
        inStock: _filter.inStock,
        onSale: _filter.onSale,
        featured: _filter.featuredOnly,
        sort: _filter.sort,
      );
      if (reset) {
        _products = res.items;
      } else {
        _products = [..._products, ...res.items];
      }
      _meta = res.meta;
    } catch (e) {
      _catalogError = e.toString();
    } finally {
      _loadingCatalog = false;
      _loadingMore = false;
      notifyListeners();
    }
  }
}
