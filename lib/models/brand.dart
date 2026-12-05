class Brand {
  const Brand({
    required this.id,
    required this.name,
    required this.slug,
    this.logo,
    this.description,
    this.isFeatured = false,
    this.productsCount = 0,
  });

  final int id;
  final String name;
  final String slug;
  final String? logo;
  final String? description;
  final bool isFeatured;
  final int productsCount;

  factory Brand.fromJson(Map<String, dynamic> json) {
    return Brand(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: (json['name'] ?? '').toString(),
      slug: (json['slug'] ?? '').toString(),
      logo: json['logo']?.toString(),
      description: json['description']?.toString(),
      isFeatured: json['is_featured'] == true || json['is_featured'] == 1,
      productsCount: (json['products_count'] as num?)?.toInt() ?? 0,
    );
  }
}

class Category {
  const Category({
    required this.id,
    this.parentId,
    required this.name,
    required this.slug,
    this.description,
    this.image,
    this.productsCount = 0,
    this.children = const [],
  });

  final int id;
  final int? parentId;
  final String name;
  final String slug;
  final String? description;
  final String? image;
  final int productsCount;
  final List<Category> children;

  factory Category.fromJson(Map<String, dynamic> json) {
    final rawChildren = json['children'];
    return Category(
      id: (json['id'] as num?)?.toInt() ?? 0,
      parentId: (json['parent_id'] as num?)?.toInt(),
      name: (json['name'] ?? '').toString(),
      slug: (json['slug'] ?? '').toString(),
      description: json['description']?.toString(),
      image: json['image']?.toString(),
      productsCount: (json['products_count'] as num?)?.toInt() ?? 0,
      children: rawChildren is List
          ? rawChildren
              .whereType<Map<String, dynamic>>()
              .map(Category.fromJson)
              .toList()
          : const [],
    );
  }
}
