import 'package:flutter/foundation.dart';
import '../core/network/api_client.dart';
import '../models/product.dart';
import '../services/wishlist_service.dart';

class WishlistProvider extends ChangeNotifier {
  WishlistProvider({WishlistService? service})
      : _service = service ?? WishlistService();

  final WishlistService _service;

  List<Product> _items = [];
  bool _loading = false;

  List<Product> get items => _items;
  bool get loading => _loading;

  bool isSaved(int productId) => _items.any((p) => p.id == productId);

  Future<void> fetchWishlist() async {
    if (!ApiClient.instance.hasToken) {
      _items = [];
      notifyListeners();
      return;
    }
    _loading = true;
    notifyListeners();
    try {
      _items = await _service.fetchWishlist();
    } catch (_) {
      // keep existing items on transient failure
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  void clearLocal() {
    _items = [];
    notifyListeners();
  }

  /// Toggles wishlist membership. Returns `null` on success, or an error/prompt string.
  Future<String?> toggle(Product product) async {
    if (!ApiClient.instance.hasToken) {
      return 'AUTH_REQUIRED';
    }
    final currentlySaved = isSaved(product.id);
    // Optimistic update
    if (currentlySaved) {
      _items = _items.where((p) => p.id != product.id).toList();
    } else {
      _items = [product, ..._items];
    }
    notifyListeners();

    try {
      if (currentlySaved) {
        await _service.remove(product.id);
      } else {
        await _service.add(product.id);
      }
      return null;
    } catch (e) {
      // Revert on failure
      await fetchWishlist();
      return e.toString();
    }
  }
}
