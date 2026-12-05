import '../core/network/api_client.dart';
import '../models/brand.dart';
import '../models/product.dart';

class ProductsPageResult {
  const ProductsPageResult({required this.items, required this.meta});
  final List<Product> items;
  final PaginationMeta meta;
}

class ProductDetailResult {
  const ProductDetailResult({
    required this.product,
    required this.similarProducts,
  });
  final Product product;
  final List<Product> similarProducts;
}

class CatalogService {
  CatalogService({ApiClient? client}) : _client = client ?? ApiClient.instance;
  final ApiClient _client;

  Future<ProductsPageResult> fetchProducts({
    int page = 1,
    int perPage = 12,
    String? search,
    String? brand,
    String? category,
    double? minPrice,
    double? maxPrice,
    String? ram,
    String? storage,
    bool inStock = false,
    bool onSale = false,
    bool featured = false,
    String sort = 'featured',
  }) async {
    try {
      final params = <String, dynamic>{
        'page': page,
        'per_page': perPage,
        'sort': sort,
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
        if (brand != null && brand.isNotEmpty) 'brand': brand,
        if (category != null && category.isNotEmpty) 'category': category,
        'min_price': ?minPrice,
        'max_price': ?maxPrice,
        if (ram != null && ram.isNotEmpty) 'ram': ram,
        if (storage != null && storage.isNotEmpty) 'storage': storage,
        if (inStock) 'in_stock': 1,
        if (onSale) 'on_sale': 1,
        if (featured) 'featured': 1,
      };
      final res = await _client.dio.get('/products', queryParameters: params);
      final rawItems = res.data['data'] as List? ?? const [];
      final meta = PaginationMeta.fromJson(
        res.data['meta'] as Map<String, dynamic>?,
      );
      return ProductsPageResult(
        items: rawItems
            .whereType<Map<String, dynamic>>()
            .map(Product.fromJson)
            .toList(),
        meta: meta,
      );
    } catch (e) {
      throw ApiClient.parseError(e, fallback: 'Unable to load products.');
    }
  }

  Future<List<Product>> fetchSuggestions(String query) async {
    if (query.trim().isEmpty) return const [];
    try {
      final res = await _client.dio.get(
        '/products/suggestions',
        queryParameters: {'q': query.trim()},
      );
      final raw = res.data['data'] as List? ?? const [];
      return raw
          .whereType<Map<String, dynamic>>()
          .map(Product.fromJson)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<ProductDetailResult> fetchProductDetail(String slug) async {
    try {
      final res = await _client.dio.get('/products/$slug');
      final product = Product.fromJson(res.data['data'] as Map<String, dynamic>);
      final rawSimilar = res.data['similar_products'] as List? ?? const [];
      return ProductDetailResult(
        product: product,
        similarProducts: rawSimilar
            .whereType<Map<String, dynamic>>()
            .map(Product.fromJson)
            .toList(),
      );
    } catch (e) {
      throw ApiClient.parseError(e, fallback: 'Unable to load device details.');
    }
  }

  Future<List<Brand>> fetchBrands() async {
    try {
      final res = await _client.dio.get('/brands');
      final raw = res.data['data'] as List? ?? const [];
      return raw
          .whereType<Map<String, dynamic>>()
          .map(Brand.fromJson)
          .toList();
    } catch (e) {
      throw ApiClient.parseError(e, fallback: 'Unable to load brands.');
    }
  }

  Future<List<Category>> fetchCategories() async {
    try {
      final res = await _client.dio.get('/categories');
      final raw = res.data['data'] as List? ?? const [];
      return raw
          .whereType<Map<String, dynamic>>()
          .map(Category.fromJson)
          .toList();
    } catch (e) {
      throw ApiClient.parseError(e, fallback: 'Unable to load categories.');
    }
  }

  Future<Review> submitReview({
    required int productId,
    int? orderItemId,
    required int rating,
    required String title,
    required String comment,
  }) async {
    try {
      final res = await _client.dio.post(
        '/reviews',
        data: {
          'product_id': productId,
          'order_item_id': ?orderItemId,
          'rating': rating,
          'title': title.trim(),
          'comment': comment.trim(),
        },
      );
      return Review.fromJson(res.data['data'] as Map<String, dynamic>);
    } catch (e) {
      throw ApiClient.parseError(e, fallback: 'Unable to submit review.');
    }
  }
}
