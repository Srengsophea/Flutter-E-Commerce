import '../core/network/api_client.dart';
import '../models/product.dart';

class WishlistService {
  WishlistService({ApiClient? client}) : _client = client ?? ApiClient.instance;
  final ApiClient _client;

  Future<List<Product>> fetchWishlist() async {
    try {
      final res = await _client.dio.get('/wishlist');
      final raw = res.data['data'] as List? ?? const [];
      return raw
          .whereType<Map<String, dynamic>>()
          .map((item) => item['product'])
          .whereType<Map<String, dynamic>>()
          .map(Product.fromJson)
          .toList();
    } catch (e) {
      throw ApiClient.parseError(e, fallback: 'Unable to load wishlist.');
    }
  }

  Future<void> add(int productId) async {
    try {
      await _client.dio.post('/wishlist', data: {'product_id': productId});
    } catch (e) {
      throw ApiClient.parseError(e, fallback: 'Unable to save to wishlist.');
    }
  }

  Future<void> remove(int productId) async {
    try {
      await _client.dio.delete('/wishlist/$productId');
    } catch (e) {
      throw ApiClient.parseError(
        e,
        fallback: 'Unable to remove from wishlist.',
      );
    }
  }
}
