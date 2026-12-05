import 'package:flutter/foundation.dart';
import '../models/cart.dart';
import '../services/cart_service.dart';

class CartProvider extends ChangeNotifier {
  CartProvider({CartService? service}) : _service = service ?? CartService();

  final CartService _service;

  Cart _cart = Cart.empty;
  bool _loading = false;
  bool _mutating = false;
  String? _error;

  Cart get cart => _cart;
  bool get loading => _loading;
  bool get mutating => _mutating;
  String? get error => _error;
  int get itemCount => _cart.totalCount;
  bool get isEmpty => _cart.items.isEmpty;

  Future<void> fetchCart() async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      _cart = await _service.getCart();
    } catch (e) {
      _error = e.toString();
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<String?> addItem({
    required int productId,
    int? variantId,
    int quantity = 1,
  }) async {
    _mutating = true;
    _error = null;
    notifyListeners();
    try {
      _cart = await _service.addItem(
        productId: productId,
        variantId: variantId,
        quantity: quantity,
      );
      return null;
    } catch (e) {
      _error = e.toString();
      return _error;
    } finally {
      _mutating = false;
      notifyListeners();
    }
  }

  Future<String?> updateQuantity(int cartItemId, int quantity) async {
    _mutating = true;
    notifyListeners();
    try {
      _cart = await _service.updateItem(
        cartItemId: cartItemId,
        quantity: quantity,
      );
      return null;
    } catch (e) {
      return e.toString();
    } finally {
      _mutating = false;
      notifyListeners();
    }
  }

  Future<String?> removeItem(int cartItemId) async {
    _mutating = true;
    notifyListeners();
    try {
      _cart = await _service.removeItem(cartItemId);
      return null;
    } catch (e) {
      return e.toString();
    } finally {
      _mutating = false;
      notifyListeners();
    }
  }

  Future<void> clearCart() async {
    _mutating = true;
    notifyListeners();
    try {
      _cart = await _service.clearCart();
    } catch (_) {
      _cart = Cart.empty;
    } finally {
      _mutating = false;
      notifyListeners();
    }
  }

  Future<String?> applyCoupon(String code) async {
    _mutating = true;
    notifyListeners();
    try {
      _cart = await _service.applyCoupon(code);
      return null;
    } catch (e) {
      return e.toString();
    } finally {
      _mutating = false;
      notifyListeners();
    }
  }

  Future<void> removeCoupon() async {
    _mutating = true;
    notifyListeners();
    try {
      _cart = await _service.removeCoupon();
    } finally {
      _mutating = false;
      notifyListeners();
    }
  }
}
