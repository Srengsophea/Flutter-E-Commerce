import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/product.dart';
import '../services/catalog_service.dart';

class CompareProvider extends ChangeNotifier {
  CompareProvider({CatalogService? catalogService})
      : _catalogService = catalogService ?? CatalogService();

  static const int maxItems = 4;
  static const String _prefSlugsKey = 'phonehub_compare_slugs';

  final CatalogService _catalogService;
  final List<Product> _items = [];
  bool _loadingDetails = false;

  List<Product> get items => List.unmodifiable(_items);
  int get count => _items.length;
  bool get loadingDetails => _loadingDetails;

  bool contains(int productId) => _items.any((p) => p.id == productId);

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_prefSlugsKey);
    if (raw == null || raw.isEmpty) return;
    try {
      final list = jsonDecode(raw);
      if (list is List) {
        for (final slug in list.whereType<String>().take(maxItems)) {
          try {
            final res = await _catalogService.fetchProductDetail(slug);
            if (!contains(res.product.id)) {
              _items.add(res.product);
            }
          } catch (_) {}
        }
        notifyListeners();
      }
    } catch (_) {}
  }

  /// Adds or removes a product. Returns a status message if limit reached or toggled.
  Future<String> toggle(Product product) async {
    if (contains(product.id)) {
      _items.removeWhere((p) => p.id == product.id);
      await _persist();
      notifyListeners();
      return 'Removed ${product.name} from compare';
    }
    if (_items.length >= maxItems) {
      return 'You can compare up to $maxItems phones at once.';
    }
    _items.add(product);
    await _persist();
    notifyListeners();

    // Hydrate full specifications if missing
    if (product.specifications.isEmpty && product.slug.isNotEmpty) {
      try {
        final detail = await _catalogService.fetchProductDetail(product.slug);
        final idx = _items.indexWhere((p) => p.id == product.id);
        if (idx != -1) {
          _items[idx] = detail.product;
          notifyListeners();
        }
      } catch (_) {}
    }
    return 'Added ${product.name} to compare';
  }

  Future<void> ensureFullSpecs() async {
    if (_items.every((p) => p.specifications.isNotEmpty)) return;
    _loadingDetails = true;
    notifyListeners();
    try {
      for (var i = 0; i < _items.length; i++) {
        if (_items[i].specifications.isEmpty && _items[i].slug.isNotEmpty) {
          try {
            final detail =
                await _catalogService.fetchProductDetail(_items[i].slug);
            _items[i] = detail.product;
          } catch (_) {}
        }
      }
    } finally {
      _loadingDetails = false;
      notifyListeners();
    }
  }

  Future<void> remove(int productId) async {
    _items.removeWhere((p) => p.id == productId);
    await _persist();
    notifyListeners();
  }

  Future<void> clear() async {
    _items.clear();
    await _persist();
    notifyListeners();
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    final slugs = _items.map((p) => p.slug).toList();
    await prefs.setString(_prefSlugsKey, jsonEncode(slugs));
  }
}
