import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/formatters.dart';
import '../models/product.dart';
import '../providers/auth_provider.dart';
import '../providers/cart_provider.dart';
import '../providers/compare_provider.dart';
import '../providers/wishlist_provider.dart';
import '../services/catalog_service.dart';
import '../widgets/auth_sheet.dart';
import '../widgets/network_phone_image.dart';
import '../widgets/product_card.dart';

class ProductDetailScreen extends StatefulWidget {
  const ProductDetailScreen({super.key, required this.slug});

  final String slug;

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  final CatalogService _service = CatalogService();

  Product? _product;
  List<Product> _similar = [];
  ProductVariant? _selectedVariant;
  String? _selectedStorage;
  String? _selectedColor;
  int _quantity = 1;
  int _galleryIndex = 0;
  bool _loading = true;
  bool _addingToCart = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await _service.fetchProductDetail(widget.slug);
      if (!mounted) return;
      final p = res.product;
      final defaultVariant =
          p.variants.where((v) => v.isActive && v.stock > 0).firstOrNull ??
              p.variants.firstOrNull;
      setState(() {
        _product = p;
        _similar = res.similarProducts;
        _selectedVariant = defaultVariant;
        _selectedStorage = defaultVariant?.storage;
        _selectedColor = defaultVariant?.color;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  void _selectStorage(String storage) {
    final variants = _product?.variants ?? const <ProductVariant>[];
    final currentColor = (_selectedColor ?? '').toLowerCase();
    final match = variants
            .where(
              (v) =>
                  v.storage == storage &&
                  (v.color ?? '').toLowerCase() == currentColor,
            )
            .firstOrNull ??
        variants
            .where((v) => v.storage == storage && v.stock > 0)
            .firstOrNull ??
        variants.where((v) => v.storage == storage).firstOrNull;
    setState(() {
      _selectedStorage = storage;
      if (match != null) {
        _selectedVariant = match;
        if (match.color != null && match.color!.isNotEmpty) {
          _selectedColor = match.color;
        }
        if (match.stock > 0 && _quantity > match.stock) {
          _quantity = match.stock;
        }
      }
    });
  }

  void _selectColor(String color) {
    final variants = _product?.variants ?? const <ProductVariant>[];
    final currentStorage = _selectedStorage ?? '';
    final targetLower = color.toLowerCase();
    final match = variants
            .where(
              (v) =>
                  (v.color ?? '').toLowerCase() == targetLower &&
                  v.storage == currentStorage,
            )
            .firstOrNull ??
        variants
            .where(
              (v) => (v.color ?? '').toLowerCase() == targetLower && v.stock > 0,
            )
            .firstOrNull ??
        variants
            .where((v) => (v.color ?? '').toLowerCase() == targetLower)
            .firstOrNull;
    setState(() {
      _selectedColor = color;
      if (match != null) {
        _selectedVariant = match;
        if (match.storage != null && match.storage!.isNotEmpty) {
          _selectedStorage = match.storage;
        }
        if (match.stock > 0 && _quantity > match.stock) {
          _quantity = match.stock;
        }
      }
    });
  }

  Color _resolveSwatchColor(String? colorName, String? colorHex) {
    final parsed = Formatters.parseHexColor(colorHex);
    if (parsed != null) return parsed;
    final lower = (colorName ?? '').toLowerCase();
    if (lower.contains('black') || lower.contains('obsidian') || lower.contains('midnight') || lower.contains('graphite')) {
      return const Color(0xFF1F2937);
    }
    if (lower.contains('white') || lower.contains('porcelain') || lower.contains('starlight') || lower.contains('pearl')) {
      return const Color(0xFFF4F4F5);
    }
    if (lower.contains('blue') || lower.contains('ocean') || lower.contains('cobalt') || lower.contains('ultramarine')) {
      return const Color(0xFF2563EB);
    }
    if (lower.contains('green') || lower.contains('emerald') || lower.contains('jade') || lower.contains('karst') || lower.contains('mint') || lower.contains('hazel')) {
      return const Color(0xFF0F766E);
    }
    if (lower.contains('gold') || lower.contains('desert') || lower.contains('sand') || lower.contains('amber')) {
      return const Color(0xFFD4AF37);
    }
    if (lower.contains('purple') || lower.contains('violet') || lower.contains('lavender')) {
      return const Color(0xFF7C3AED);
    }
    if (lower.contains('pink') || lower.contains('rose')) {
      return const Color(0xFFEC4899);
    }
    if (lower.contains('red') || lower.contains('crimson') || lower.contains('coral')) {
      return const Color(0xFFDC2626);
    }
    if (lower.contains('orange') || lower.contains('sunset')) {
      return const Color(0xFFEA580C);
    }
    if (lower.contains('silver') || lower.contains('titanium') || lower.contains('gray') || lower.contains('grey')) {
      return const Color(0xFF9CA3AF);
    }
    return AppColors.brand600;
  }

  Widget _buildVariantSelectors(Product product) {
    final variants = product.variants;

    // Unique storage options sorted by capacity
    final storages = <String>[];
    for (final v in variants) {
      if (v.storage != null &&
          v.storage!.trim().isNotEmpty &&
          !storages.contains(v.storage)) {
        storages.add(v.storage!);
      }
    }
    storages.sort(
      (a, b) =>
          Formatters.parseCapacityToGb(a) - Formatters.parseCapacityToGb(b),
    );

    // Unique color options preserving order
    final colors = <({String name, String? hex})>[];
    for (final v in variants) {
      final name = v.color?.trim();
      if (name != null &&
          name.isNotEmpty &&
          !colors.any((c) => c.name.toLowerCase() == name.toLowerCase())) {
        colors.add((name: name, hex: v.colorHex));
      }
    }

    final activeStorage = _selectedStorage ?? storages.firstOrNull;
    final activeColor = _selectedColor ?? colors.firstOrNull?.name;

    // Fallback when a product only defines raw variant names without color/storage
    if (storages.isEmpty && colors.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'OPTION',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.8,
              color: AppColors.inkMuted,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: variants.map((v) {
              final selected = _selectedVariant?.id == v.id;
              return InkWell(
                onTap: () => setState(() => _selectedVariant = v),
                borderRadius: BorderRadius.circular(12),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: selected ? AppColors.brand50 : AppColors.background,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: selected ? AppColors.brand600 : AppColors.border,
                      width: selected ? 1.6 : 1,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        v.name,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: selected
                              ? AppColors.brand700
                              : AppColors.inkPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        Formatters.price(v.effectivePrice),
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppColors.inkMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 1. Space (Storage & RAM) Selector
        if (storages.isNotEmpty) ...[
          Row(
            children: [
              const Text(
                'SPACE (STORAGE & RAM)',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.7,
                  color: AppColors.inkMuted,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${activeStorage ?? ''}${_selectedVariant?.ram != null && _selectedVariant!.ram!.isNotEmpty ? ' · ${_selectedVariant!.ram}' : ''}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.inkPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: storages.map((storage) {
              final selected = activeStorage == storage;
              final variantForStorage = variants
                      .where(
                        (v) =>
                            v.storage == storage &&
                            (v.color ?? '').toLowerCase() ==
                                (activeColor ?? '').toLowerCase(),
                      )
                      .firstOrNull ??
                  variants.where((v) => v.storage == storage).firstOrNull;
              final hasAnyStock = variants
                  .where((v) => v.storage == storage)
                  .any((v) => v.stock > 0);

              return InkWell(
                onTap: () => _selectStorage(storage),
                borderRadius: BorderRadius.circular(14),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: selected
                        ? AppColors.brand50
                        : (hasAnyStock
                            ? AppColors.background
                            : AppColors.surface),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: selected ? AppColors.brand600 : AppColors.border,
                      width: selected ? 1.8 : 1,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        storage,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: selected
                              ? AppColors.brand700
                              : (hasAnyStock
                                  ? AppColors.ink
                                  : AppColors.inkMuted),
                          decoration:
                              hasAnyStock ? null : TextDecoration.lineThrough,
                        ),
                      ),
                      if (variantForStorage?.ram != null &&
                          variantForStorage!.ram!.isNotEmpty) ...[
                        Text(
                          ' / ${variantForStorage.ram}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: selected
                                ? AppColors.brand600
                                : AppColors.inkMuted,
                          ),
                        ),
                      ],
                      if (selected) ...[
                        const SizedBox(width: 6),
                        const Icon(
                          Icons.check_circle_rounded,
                          size: 15,
                          color: AppColors.brand600,
                        ),
                      ],
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ],

        if (storages.isNotEmpty && colors.isNotEmpty)
          const SizedBox(height: 18),

        // 2. Color Selector
        if (colors.isNotEmpty) ...[
          Row(
            children: [
              const Text(
                'COLOR',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.7,
                  color: AppColors.inkMuted,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  activeColor ?? '',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.inkPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: colors.map((c) {
              final selected =
                  (activeColor ?? '').toLowerCase() == c.name.toLowerCase();
              final matchingVariant = variants
                      .where(
                        (v) =>
                            (v.color ?? '').toLowerCase() ==
                                c.name.toLowerCase() &&
                            (activeStorage == null ||
                                v.storage == activeStorage),
                      )
                      .firstOrNull ??
                  variants
                      .where(
                        (v) =>
                            (v.color ?? '').toLowerCase() ==
                            c.name.toLowerCase(),
                      )
                      .firstOrNull;
              final inStock = (matchingVariant?.stock ?? 0) > 0;
              final swatch = _resolveSwatchColor(c.name, c.hex);

              return InkWell(
                onTap: () => _selectColor(c.name),
                borderRadius: BorderRadius.circular(14),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: selected
                        ? AppColors.brand50
                        : (inStock ? AppColors.background : AppColors.surface),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: selected ? AppColors.brand600 : AppColors.border,
                      width: selected ? 1.8 : 1,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 20,
                        height: 20,
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: selected
                                ? AppColors.brand600
                                : AppColors.borderStrong,
                            width: selected ? 1.5 : 1,
                          ),
                        ),
                        child: Container(
                          decoration: BoxDecoration(
                            color: inStock
                                ? swatch
                                : swatch.withValues(alpha: 0.45),
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        c.name,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight:
                              selected ? FontWeight.w700 : FontWeight.w600,
                          color: selected
                              ? AppColors.brand700
                              : (inStock
                                  ? AppColors.inkPrimary
                                  : AppColors.inkMuted),
                          decoration:
                              inStock ? null : TextDecoration.lineThrough,
                        ),
                      ),
                      if (selected) ...[
                        const SizedBox(width: 6),
                        const Icon(
                          Icons.check_rounded,
                          size: 15,
                          color: AppColors.brand600,
                        ),
                      ],
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ],
    );
  }

  double get _activePrice {
    if (_selectedVariant != null) return _selectedVariant!.effectivePrice;
    return _product?.effectivePrice ?? 0;
  }

  double? get _originalPrice {
    if (_selectedVariant != null) {
      return _selectedVariant!.hasDiscount ? _selectedVariant!.price : null;
    }
    return (_product?.hasDiscount ?? false) ? _product!.basePrice : null;
  }

  int get _activeStock {
    if (_selectedVariant != null) return _selectedVariant!.stock;
    return _product?.totalStock ?? 0;
  }

  Future<void> _addToCart() async {
    final p = _product;
    if (p == null || _activeStock <= 0 || _addingToCart) return;
    setState(() => _addingToCart = true);
    final err = await context.read<CartProvider>().addItem(
          productId: p.id,
          variantId: _selectedVariant?.id,
          quantity: _quantity,
        );
    if (!mounted) return;
    setState(() => _addingToCart = false);

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(err ?? 'Added ${p.name} to your cart'),
          backgroundColor: err != null ? AppColors.danger : AppColors.inkPrimary,
        ),
      );
  }

  Future<void> _openReviewDialog() async {
    final auth = context.read<AuthProvider>();
    if (!auth.isAuthenticated) {
      final signedIn = await showAuthSheet(
        context,
        subtitle: 'Sign in with a verified purchase to submit a review.',
      );
      if (!signedIn || !mounted) return;
    }
    final product = _product;
    if (product == null) return;

    final submitted = await showModalBottomSheet<Review>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _WriteReviewSheet(
        productId: product.id,
        service: _service,
      ),
    );
    if (submitted != null && mounted) {
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Review submitted! Thank you.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    if (_error != null || _product == null) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(_error ?? 'Device not found', textAlign: TextAlign.center),
                const SizedBox(height: 16),
                ElevatedButton(onPressed: _load, child: const Text('Retry')),
              ],
            ),
          ),
        ),
      );
    }

    final product = _product!;
    final gallery = product.galleryUrls;
    final wishlist = context.watch<WishlistProvider>();
    final compare = context.watch<CompareProvider>();
    final saved = wishlist.isSaved(product.id);
    final compared = compare.contains(product.id);

    // Group specifications by group_name
    final Map<String, List<Specification>> groupedSpecs = {};
    for (final s in product.specifications) {
      groupedSpecs.putIfAbsent(s.groupName, () => []).add(s);
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          product.brand?.name ?? 'Device',
          style: const TextStyle(fontSize: 16),
        ),
        actions: [
          IconButton(
            tooltip: 'Compare',
            icon: Icon(
              Icons.compare_arrows_rounded,
              color: compared ? AppColors.brand600 : AppColors.inkPrimary,
            ),
            onPressed: () async {
              final msg = await compare.toggle(product);
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(msg)),
              );
            },
          ),
          IconButton(
            tooltip: 'Wishlist',
            icon: Icon(
              saved ? Icons.favorite_rounded : Icons.favorite_border_rounded,
              color: saved ? AppColors.danger : AppColors.inkPrimary,
            ),
            onPressed: () async {
              final res = await wishlist.toggle(product);
              if (!context.mounted) return;
              if (res == 'AUTH_REQUIRED') {
                final ok = await showAuthSheet(
                  context,
                  subtitle: 'Sign in to save devices to your wishlist.',
                );
                if (ok && context.mounted) {
                  await wishlist.fetchWishlist();
                  await wishlist.toggle(product);
                }
              }
            },
          ),
        ],
      ),
      body: CustomScrollView(
        slivers: [
          // Gallery
          SliverToBoxAdapter(
            child: Column(
              children: [
                SizedBox(
                  height: 300,
                  child: PageView.builder(
                    itemCount: gallery.length,
                    onPageChanged: (i) => setState(() => _galleryIndex = i),
                    itemBuilder: (_, index) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: NetworkPhoneImage(
                          url: gallery[index],
                          padding: const EdgeInsets.all(20),
                          borderRadius: 22,
                        ),
                      );
                    },
                  ),
                ),
                if (gallery.length > 1) ...[
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(gallery.length, (i) {
                      final active = i == _galleryIndex;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        width: active ? 18 : 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: active
                              ? AppColors.inkPrimary
                              : AppColors.borderStrong,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      );
                    }),
                  ),
                ],
              ],
            ),
          ),

          // Main Title, Price, Variants
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.brand50,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          (product.brand?.name ?? 'PHONEHUB').toUpperCase(),
                          style: const TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.7,
                            color: AppColors.brand600,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Icon(
                        Icons.star_rounded,
                        size: 16,
                        color: AppColors.amber,
                      ),
                      const SizedBox(width: 3),
                      Text(
                        '${product.ratingCache.toStringAsFixed(1)} (${product.reviewsCount} reviews)',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.inkSecondary,
                        ),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: _activeStock > 0
                              ? AppColors.emeraldSoft
                              : AppColors.dangerSoft,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          _activeStock > 0
                              ? '$_activeStock in stock'
                              : 'Out of stock',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: _activeStock > 0
                                ? const Color(0xFF047857)
                                : AppColors.danger,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    product.name,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.6,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        Formatters.price(_activePrice),
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          color: AppColors.ink,
                          letterSpacing: -0.5,
                        ),
                      ),
                      if (_originalPrice != null) ...[
                        const SizedBox(width: 10),
                        Text(
                          Formatters.price(_originalPrice),
                          style: const TextStyle(
                            fontSize: 15,
                            color: AppColors.inkSubtle,
                            decoration: TextDecoration.lineThrough,
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (product.shortDescription != null &&
                      product.shortDescription!.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text(
                      product.shortDescription!,
                      style: const TextStyle(
                        fontSize: 14,
                        height: 1.45,
                        color: AppColors.inkSecondary,
                      ),
                    ),
                  ],

                  // Separate Space (Storage & RAM) and Color Selectors
                  if (product.variants.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    _buildVariantSelectors(product),
                  ],

                  // Warranty + Shipping highlights
                  const SizedBox(height: 18),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      children: [
                        _HighlightRow(
                          icon: Icons.verified_user_outlined,
                          title: 'Official Warranty',
                          subtitle: product.warrantyInfo ??
                              '1-Year Official Manufacturer Warranty',
                        ),
                        const Divider(height: 18),
                        _HighlightRow(
                          icon: Icons.local_shipping_outlined,
                          title: 'Fast Nationwide Delivery',
                          subtitle: _activePrice >= 500
                              ? 'Qualifies for FREE standard shipping'
                              : 'Free shipping on orders over \$500',
                        ),
                      ],
                    ),
                  ),

                  // Overview description
                  if (product.description != null &&
                      product.description!.isNotEmpty) ...[
                    const SizedBox(height: 22),
                    const Text(
                      'Overview',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      product.description!,
                      style: const TextStyle(
                        fontSize: 14,
                        height: 1.55,
                        color: AppColors.inkSecondary,
                      ),
                    ),
                  ],

                  // Technical Specifications
                  if (groupedSpecs.isNotEmpty) ...[
                    const SizedBox(height: 24),
                    const Text(
                      'Technical Specifications',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 10),
                    ...groupedSpecs.entries.map((entry) {
                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.border),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                              color: AppColors.surfaceMuted,
                              child: Text(
                                entry.key.toUpperCase(),
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.8,
                                  color: AppColors.inkSecondary,
                                ),
                              ),
                            ),
                            ...entry.value.asMap().entries.map((row) {
                              final spec = row.value;
                              return Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 11,
                                ),
                                decoration: BoxDecoration(
                                  border: row.key > 0
                                      ? const Border(
                                          top: BorderSide(
                                            color: AppColors.border,
                                          ),
                                        )
                                      : null,
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      flex: 4,
                                      child: Text(
                                        spec.name,
                                        style: const TextStyle(
                                          fontSize: 13,
                                          color: AppColors.inkMuted,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      flex: 6,
                                      child: Text(
                                        spec.value,
                                        textAlign: TextAlign.right,
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.inkPrimary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }),
                          ],
                        ),
                      );
                    }),
                  ],

                  // Customer Reviews
                  const SizedBox(height: 22),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Customer Reviews (${product.reviews.length})',
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      OutlinedButton.icon(
                        onPressed: _openReviewDialog,
                        icon: const Icon(Icons.rate_review_outlined, size: 16),
                        label: const Text('Write Review'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (product.reviews.isEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: const Text(
                        'No reviews yet. Delivered buyers can share their feedback!',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.inkMuted,
                        ),
                      ),
                    )
                  else
                    ...product.reviews.map(
                      (r) => Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Row(
                                  children: List.generate(
                                    5,
                                    (i) => Icon(
                                      i < r.rating
                                          ? Icons.star_rounded
                                          : Icons.star_border_rounded,
                                      size: 16,
                                      color: AppColors.amber,
                                    ),
                                  ),
                                ),
                                const Spacer(),
                                Text(
                                  Formatters.date(r.createdAt),
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    color: AppColors.inkMuted,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              r.title,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              r.comment,
                              style: const TextStyle(
                                fontSize: 13,
                                height: 1.4,
                                color: AppColors.inkSecondary,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '${r.userName ?? 'Verified Buyer'}${r.isVerifiedPurchase ? ' · Verified Purchase' : ''}',
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.emerald,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                  // Similar Phones
                  if (_similar.isNotEmpty) ...[
                    const SizedBox(height: 22),
                    const Text(
                      'Similar Devices',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 256,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: _similar.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 12),
                        itemBuilder: (_, index) {
                          final sim = _similar[index];
                          return SizedBox(
                            width: 170,
                            child: ProductCard(
                              product: sim,
                              onTap: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) =>
                                      ProductDetailScreen(slug: sim.slug),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                  const SizedBox(height: 28),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          decoration: const BoxDecoration(
            color: AppColors.background,
            border: Border(top: BorderSide(color: AppColors.border)),
          ),
          child: Row(
            children: [
              // Quantity stepper
              Container(
                decoration: BoxDecoration(
                  color: AppColors.surfaceMuted,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      onPressed: _quantity > 1
                          ? () => setState(() => _quantity--)
                          : null,
                      icon: const Icon(Icons.remove_rounded, size: 18),
                    ),
                    Text(
                      '$_quantity',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      onPressed: _quantity < _activeStock
                          ? () => setState(() => _quantity++)
                          : null,
                      icon: const Icon(Icons.add_rounded, size: 18),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed:
                      _activeStock > 0 && !_addingToCart ? _addToCart : null,
                  icon: _addingToCart
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.shopping_bag_outlined, size: 19),
                  label: Text(
                    _activeStock > 0
                        ? 'Add to Cart · ${Formatters.price(_activePrice * _quantity)}'
                        : 'Out of Stock',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HighlightRow extends StatelessWidget {
  const _HighlightRow({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 20, color: AppColors.brand600),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.inkMuted,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _WriteReviewSheet extends StatefulWidget {
  const _WriteReviewSheet({
    required this.productId,
    required this.service,
  });

  final int productId;
  final CatalogService service;

  @override
  State<_WriteReviewSheet> createState() => _WriteReviewSheetState();
}

class _WriteReviewSheetState extends State<_WriteReviewSheet> {
  final _formKey = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  final _commentCtrl = TextEditingController();
  int _rating = 5;
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _titleCtrl.dispose();
    _commentCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final review = await widget.service.submitReview(
        productId: widget.productId,
        rating: _rating,
        title: _titleCtrl.text,
        comment: _commentCtrl.text,
      );
      if (mounted) Navigator.of(context).pop(review);
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _submitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + bottomInset),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Write a Review',
                style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(5, (i) {
                  final star = i + 1;
                  return IconButton(
                    icon: Icon(
                      star <= _rating
                          ? Icons.star_rounded
                          : Icons.star_border_rounded,
                      size: 32,
                      color: AppColors.amber,
                    ),
                    onPressed: () => setState(() => _rating = star),
                  );
                }),
              ),
              if (_error != null) ...[
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.dangerSoft,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    _error!,
                    style: const TextStyle(color: AppColors.danger, fontSize: 12.5),
                  ),
                ),
                const SizedBox(height: 10),
              ],
              TextFormField(
                controller: _titleCtrl,
                decoration: const InputDecoration(labelText: 'Review Title'),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Enter a title' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _commentCtrl,
                maxLines: 3,
                decoration: const InputDecoration(labelText: 'Your Experience'),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Enter your comment'
                    : null,
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _submitting ? null : _submit,
                child: _submitting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Submit Review'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
