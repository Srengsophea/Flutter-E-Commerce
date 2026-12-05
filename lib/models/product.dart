import '../core/config/app_config.dart';
import '../core/utils/formatters.dart';
import 'brand.dart';

class ProductImage {
  const ProductImage({
    required this.id,
    required this.productId,
    this.variantId,
    required this.imagePath,
    this.isPrimary = false,
    this.displayOrder = 0,
  });

  final int id;
  final int productId;
  final int? variantId;
  final String imagePath;
  final bool isPrimary;
  final int displayOrder;

  String get resolvedUrl => AppConfig.resolveMediaUrl(imagePath);

  factory ProductImage.fromJson(Map<String, dynamic> json) {
    return ProductImage(
      id: Formatters.toInt(json['id']),
      productId: Formatters.toInt(json['product_id']),
      variantId: json['variant_id'] == null
          ? null
          : Formatters.toInt(json['variant_id']),
      imagePath: (json['image_path'] ?? '').toString(),
      isPrimary: json['is_primary'] == true || json['is_primary'] == 1,
      displayOrder: Formatters.toInt(json['display_order']),
    );
  }
}

class ProductVariant {
  const ProductVariant({
    required this.id,
    required this.productId,
    required this.sku,
    required this.name,
    this.color,
    this.colorHex,
    this.storage,
    this.ram,
    required this.price,
    this.salePrice,
    required this.stock,
    this.isActive = true,
    this.images = const [],
  });

  final int id;
  final int productId;
  final String sku;
  final String name;
  final String? color;
  final String? colorHex;
  final String? storage;
  final String? ram;
  final double price;
  final double? salePrice;
  final int stock;
  final bool isActive;
  final List<ProductImage> images;

  bool get hasDiscount =>
      salePrice != null && salePrice! > 0 && salePrice! < price;

  double get effectivePrice => hasDiscount ? salePrice! : price;

  int get discountPercent =>
      hasDiscount ? (((price - salePrice!) / price) * 100).round() : 0;

  String get shortLabel {
    final parts = [
      if (color != null && color!.isNotEmpty) color!,
      if (storage != null && storage!.isNotEmpty) storage!,
    ];
    return parts.isNotEmpty ? parts.join(' · ') : name;
  }

  factory ProductVariant.fromJson(Map<String, dynamic> json) {
    final rawImages = json['images'];
    return ProductVariant(
      id: Formatters.toInt(json['id']),
      productId: Formatters.toInt(json['product_id']),
      sku: (json['sku'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      color: json['color']?.toString(),
      colorHex: json['color_hex']?.toString(),
      storage: json['storage']?.toString(),
      ram: json['ram']?.toString(),
      price: Formatters.toDouble(json['price']),
      salePrice: json['sale_price'] != null
          ? Formatters.toDouble(json['sale_price'])
          : null,
      stock: Formatters.toInt(json['stock']),
      isActive: json['is_active'] == null
          ? true
          : (json['is_active'] == true || json['is_active'] == 1),
      images: rawImages is List
          ? rawImages
              .whereType<Map<String, dynamic>>()
              .map(ProductImage.fromJson)
              .toList()
          : const [],
    );
  }
}

class Specification {
  const Specification({
    this.id,
    required this.groupName,
    required this.name,
    required this.value,
    this.displayOrder = 0,
  });

  final int? id;
  final String groupName;
  final String name;
  final String value;
  final int displayOrder;

  factory Specification.fromJson(Map<String, dynamic> json) {
    return Specification(
      id: json['id'] == null ? null : Formatters.toInt(json['id']),
      groupName: (json['group_name'] ?? 'General').toString(),
      name: (json['name'] ?? '').toString(),
      value: (json['value'] ?? '').toString(),
      displayOrder: Formatters.toInt(json['display_order']),
    );
  }
}

class Review {
  const Review({
    required this.id,
    required this.productId,
    required this.userId,
    required this.rating,
    required this.title,
    required this.comment,
    this.isVerifiedPurchase = true,
    this.status = 'approved',
    this.userName,
    this.userAvatar,
    required this.createdAt,
  });

  final int id;
  final int productId;
  final int userId;
  final int rating;
  final String title;
  final String comment;
  final bool isVerifiedPurchase;
  final String status;
  final String? userName;
  final String? userAvatar;
  final String createdAt;

  factory Review.fromJson(Map<String, dynamic> json) {
    final userMap = json['user'];
    return Review(
      id: Formatters.toInt(json['id']),
      productId: Formatters.toInt(json['product_id']),
      userId: Formatters.toInt(json['user_id']),
      rating: Formatters.toInt(json['rating'], fallback: 5),
      title: (json['title'] ?? '').toString(),
      comment: (json['comment'] ?? '').toString(),
      isVerifiedPurchase: json['is_verified_purchase'] == true ||
          json['is_verified_purchase'] == 1,
      status: (json['status'] ?? 'approved').toString(),
      userName: userMap is Map<String, dynamic>
          ? userMap['name']?.toString()
          : null,
      userAvatar: userMap is Map<String, dynamic>
          ? userMap['avatar']?.toString()
          : null,
      createdAt: (json['created_at'] ?? '').toString(),
    );
  }
}

class Product {
  const Product({
    required this.id,
    required this.brandId,
    required this.categoryId,
    required this.name,
    required this.slug,
    required this.sku,
    this.shortDescription,
    this.description,
    required this.basePrice,
    this.salePrice,
    this.hasVariants = false,
    this.isFeatured = false,
    this.isBestseller = false,
    this.isActive = true,
    this.warrantyInfo,
    this.ratingCache = 5.0,
    this.reviewsCount = 0,
    this.brand,
    this.category,
    this.variants = const [],
    this.images = const [],
    this.primaryImage,
    this.specifications = const [],
    this.reviews = const [],
  });

  final int id;
  final int brandId;
  final int categoryId;
  final String name;
  final String slug;
  final String sku;
  final String? shortDescription;
  final String? description;
  final double basePrice;
  final double? salePrice;
  final bool hasVariants;
  final bool isFeatured;
  final bool isBestseller;
  final bool isActive;
  final String? warrantyInfo;
  final double ratingCache;
  final int reviewsCount;
  final Brand? brand;
  final Category? category;
  final List<ProductVariant> variants;
  final List<ProductImage> images;
  final ProductImage? primaryImage;
  final List<Specification> specifications;
  final List<Review> reviews;

  bool get hasDiscount =>
      salePrice != null && salePrice! > 0 && salePrice! < basePrice;

  double get effectivePrice => hasDiscount ? salePrice! : basePrice;

  int get discountPercent => hasDiscount
      ? (((basePrice - salePrice!) / basePrice) * 100).round()
      : 0;

  int get totalStock {
    if (variants.isEmpty) return 10;
    return variants
        .where((v) => v.isActive)
        .fold(0, (sum, v) => sum + v.stock);
  }

  bool get inStock => totalStock > 0;

  String get displayImageUrl {
    final candidate = primaryImage?.imagePath ??
        images.where((i) => i.isPrimary).firstOrNull?.imagePath ??
        images.firstOrNull?.imagePath;
    return AppConfig.resolveMediaUrl(candidate, fallbackSlug: slug);
  }

  List<String> get galleryUrls {
    final urls = <String>{};
    if (primaryImage != null && primaryImage!.imagePath.isNotEmpty) {
      urls.add(primaryImage!.resolvedUrl);
    }
    for (final img in images) {
      if (img.imagePath.isNotEmpty) {
        urls.add(img.resolvedUrl);
      }
    }
    if (urls.isEmpty) {
      urls.add(AppConfig.resolveMediaUrl(null, fallbackSlug: slug));
    }
    return urls.toList();
  }

  String? findSpec(List<String> keywords) {
    for (final kw in keywords) {
      final lower = kw.toLowerCase();
      for (final spec in specifications) {
        if (spec.name.toLowerCase().contains(lower) &&
            spec.value.trim().isNotEmpty) {
          return spec.value;
        }
      }
    }
    return null;
  }

  factory Product.fromJson(Map<String, dynamic> json) {
    final rawVariants = json['variants'];
    final rawImages = json['images'];
    final rawSpecs = json['specifications'];
    final rawReviews = json['reviews'];

    List<Specification> parsedSpecs = const [];
    if (rawSpecs is List) {
      parsedSpecs = rawSpecs
          .whereType<Map<String, dynamic>>()
          .map(Specification.fromJson)
          .toList();
    } else if (rawSpecs is Map<String, dynamic>) {
      parsedSpecs = rawSpecs.entries
          .map(
            (e) => Specification(
              groupName: 'General',
              name: e.key,
              value: e.value.toString(),
            ),
          )
          .toList();
    }

    return Product(
      id: Formatters.toInt(json['id']),
      brandId: Formatters.toInt(json['brand_id']),
      categoryId: Formatters.toInt(json['category_id']),
      name: (json['name'] ?? '').toString(),
      slug: (json['slug'] ?? '').toString(),
      sku: (json['sku'] ?? '').toString(),
      shortDescription: json['short_description']?.toString(),
      description: json['description']?.toString(),
      basePrice: Formatters.toDouble(json['base_price']),
      salePrice: json['sale_price'] != null
          ? Formatters.toDouble(json['sale_price'])
          : null,
      hasVariants: json['has_variants'] == true || json['has_variants'] == 1,
      isFeatured: json['is_featured'] == true || json['is_featured'] == 1,
      isBestseller:
          json['is_bestseller'] == true || json['is_bestseller'] == 1,
      isActive: json['is_active'] == null
          ? true
          : (json['is_active'] == true || json['is_active'] == 1),
      warrantyInfo: json['warranty_info']?.toString(),
      ratingCache: json['rating_cache'] != null
          ? Formatters.toDouble(json['rating_cache'])
          : 5.0,
      reviewsCount: Formatters.toInt(json['reviews_count']),
      brand: json['brand'] is Map<String, dynamic>
          ? Brand.fromJson(json['brand'] as Map<String, dynamic>)
          : null,
      category: json['category'] is Map<String, dynamic>
          ? Category.fromJson(json['category'] as Map<String, dynamic>)
          : null,
      variants: rawVariants is List
          ? rawVariants
              .whereType<Map<String, dynamic>>()
              .map(ProductVariant.fromJson)
              .toList()
          : const [],
      images: rawImages is List
          ? rawImages
              .whereType<Map<String, dynamic>>()
              .map(ProductImage.fromJson)
              .toList()
          : const [],
      primaryImage: json['primary_image'] is Map<String, dynamic>
          ? ProductImage.fromJson(json['primary_image'] as Map<String, dynamic>)
          : null,
      specifications: parsedSpecs,
      reviews: rawReviews is List
          ? rawReviews
              .whereType<Map<String, dynamic>>()
              .map(Review.fromJson)
              .toList()
          : const [],
    );
  }
}

class PaginationMeta {
  const PaginationMeta({
    required this.currentPage,
    required this.lastPage,
    required this.perPage,
    required this.total,
  });

  final int currentPage;
  final int lastPage;
  final int perPage;
  final int total;

  bool get hasMore => currentPage < lastPage;

  factory PaginationMeta.fromJson(Map<String, dynamic>? json) {
    if (json == null) {
      return const PaginationMeta(
        currentPage: 1,
        lastPage: 1,
        perPage: 12,
        total: 0,
      );
    }
    return PaginationMeta(
      currentPage: Formatters.toInt(json['current_page'], fallback: 1),
      lastPage: Formatters.toInt(json['last_page'], fallback: 1),
      perPage: Formatters.toInt(json['per_page'], fallback: 12),
      total: Formatters.toInt(json['total']),
    );
  }
}
