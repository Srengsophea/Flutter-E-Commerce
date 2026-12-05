import '../core/network/api_client.dart';
import '../models/cart.dart';

class CartService {
  CartService({ApiClient? client}) : _client = client ?? ApiClient.instance;
  final ApiClient _client;

  Future<Cart> getCart() async {
    try {
      final res = await _client.dio.get('/cart');
      return Cart.fromJson(res.data['data'] as Map<String, dynamic>);
    } catch (e) {
      throw ApiClient.parseError(e, fallback: 'Unable to load cart.');
    }
  }

  Future<Cart> addItem({
    required int productId,
    int? variantId,
    int quantity = 1,
  }) async {
    try {
      final res = await _client.dio.post(
        '/cart/items',
        data: {
          'product_id': productId,
          'variant_id': ?variantId,
          'quantity': quantity,
        },
      );
      return Cart.fromJson(res.data['data'] as Map<String, dynamic>);
    } catch (e) {
      throw ApiClient.parseError(e, fallback: 'Unable to add item to cart.');
    }
  }

  Future<Cart> updateItem({
    required int cartItemId,
    required int quantity,
  }) async {
    try {
      final res = await _client.dio.put(
        '/cart/items/$cartItemId',
        data: {'quantity': quantity},
      );
      return Cart.fromJson(res.data['data'] as Map<String, dynamic>);
    } catch (e) {
      throw ApiClient.parseError(e, fallback: 'Unable to update quantity.');
    }
  }

  Future<Cart> removeItem(int cartItemId) async {
    try {
      final res = await _client.dio.delete('/cart/items/$cartItemId');
      return Cart.fromJson(res.data['data'] as Map<String, dynamic>);
    } catch (e) {
      throw ApiClient.parseError(e, fallback: 'Unable to remove item.');
    }
  }

  Future<Cart> clearCart() async {
    try {
      final res = await _client.dio.delete('/cart');
      return Cart.fromJson(res.data['data'] as Map<String, dynamic>);
    } catch (e) {
      throw ApiClient.parseError(e, fallback: 'Unable to clear cart.');
    }
  }

  Future<Cart> applyCoupon(String code) async {
    try {
      final res = await _client.dio.post(
        '/cart/coupon',
        data: {'code': code.trim().toUpperCase()},
      );
      return Cart.fromJson(res.data['data'] as Map<String, dynamic>);
    } catch (e) {
      throw ApiClient.parseError(e, fallback: 'Invalid coupon code.');
    }
  }

  Future<Cart> removeCoupon() async {
    try {
      final res = await _client.dio.delete('/cart/coupon');
      return Cart.fromJson(res.data['data'] as Map<String, dynamic>);
    } catch (e) {
      throw ApiClient.parseError(e);
    }
  }
}
