import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/formatters.dart';
import '../models/product.dart';
import '../providers/cart_provider.dart';
import '../providers/compare_provider.dart';
import '../providers/wishlist_provider.dart';
import 'auth_sheet.dart';
import 'network_phone_image.dart';

class ProductCard extends StatefulWidget {
  const ProductCard({
    super.key,
    required this.product,
    required this.onTap,
  });

  final Product product;
  final VoidCallback onTap;

  @override
  State<ProductCard> createState() => _ProductCardState();
}

class _ProductCardState extends State<ProductCard> {
  bool _adding = false;

  Future<void> _quickAdd() async {
    if (_adding || !widget.product.inStock) return;
    setState(() => _adding = true);

    final defaultVariant = widget.product.variants
            .where((v) => v.isActive && v.stock > 0)
            .firstOrNull ??
        widget.product.variants.firstOrNull;

    final err = await context.read<CartProvider>().addItem(
          productId: widget.product.id,
          variantId: defaultVariant?.id,
          quantity: 1,
        );

    if (!mounted) return;
    setState(() => _adding = false);

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            err ?? 'Added ${widget.product.name} to cart',
          ),
          backgroundColor: err != null ? AppColors.danger : AppColors.inkPrimary,
        ),
      );
  }

  Future<void> _toggleWishlist() async {
    final wishlist = context.read<WishlistProvider>();
    final res = await wishlist.toggle(widget.product);
    if (!mounted) return;
    if (res == 'AUTH_REQUIRED') {
      final signedIn = await showAuthSheet(
        context,
        subtitle: 'Sign in to save devices to your wishlist.',
      );
      if (signedIn && mounted) {
        await wishlist.fetchWishlist();
        await wishlist.toggle(widget.product);
      }
      return;
    }
    if (res != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(res), backgroundColor: AppColors.danger),
      );
    }
  }

  Future<void> _toggleCompare() async {
    final msg = await context.read<CompareProvider>().toggle(widget.product);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    final product = widget.product;
    final wishlist = context.watch<WishlistProvider>();
    final compare = context.watch<CompareProvider>();
    final saved = wishlist.isSaved(product.id);
    final compared = compare.contains(product.id);

    return GestureDetector(
      onTap: widget.onTap,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Studio image showcase
            Expanded(
              child: Stack(
                children: [
                  Positioned.fill(
                    child: NetworkPhoneImage(
                      url: product.displayImageUrl,
                      padding: const EdgeInsets.all(14),
                      borderRadius: 0,
                      backgroundColor: AppColors.surface,
                    ),
                  ),
                  // Top-left discount or badge
                  Positioned(
                    top: 8,
                    left: 8,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (product.hasDiscount)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.danger,
                              borderRadius: BorderRadius.circular(7),
                            ),
                            child: Text(
                              '-${product.discountPercent}%',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          )
                        else if (product.isBestseller)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.inkPrimary,
                              borderRadius: BorderRadius.circular(7),
                            ),
                            child: const Text(
                              'TOP',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.4,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  // Top-right action pills
                  Positioned(
                    top: 6,
                    right: 6,
                    child: Column(
                      children: [
                        _MiniIconButton(
                          icon: saved
                              ? Icons.favorite_rounded
                              : Icons.favorite_border_rounded,
                          iconColor:
                              saved ? AppColors.danger : AppColors.inkSecondary,
                          onTap: _toggleWishlist,
                        ),
                        const SizedBox(height: 5),
                        _MiniIconButton(
                          icon: Icons.compare_arrows_rounded,
                          iconColor: compared
                              ? AppColors.brand600
                              : AppColors.inkSecondary,
                          active: compared,
                          onTap: _toggleCompare,
                        ),
                      ],
                    ),
                  ),
                  if (!product.inStock)
                    Positioned(
                      bottom: 8,
                      left: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.72),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text(
                          'Out of stock',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            // Info area
            Padding(
              padding: const EdgeInsets.fromLTRB(11, 10, 11, 11),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          (product.brand?.name ?? 'Smartphone').toUpperCase(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.9,
                            color: AppColors.inkMuted,
                          ),
                        ),
                      ),
                      const Icon(
                        Icons.star_rounded,
                        size: 13,
                        color: AppColors.amber,
                      ),
                      const SizedBox(width: 2),
                      Text(
                        product.ratingCache.toStringAsFixed(1),
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.inkSecondary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    product.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      height: 1.25,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              Formatters.price(product.effectivePrice),
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: AppColors.ink,
                                letterSpacing: -0.3,
                              ),
                            ),
                            if (product.hasDiscount)
                              Text(
                                Formatters.price(product.basePrice),
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AppColors.inkSubtle,
                                  decoration: TextDecoration.lineThrough,
                                ),
                              ),
                          ],
                        ),
                      ),
                      SizedBox(
                        width: 34,
                        height: 34,
                        child: Material(
                          color: product.inStock
                              ? AppColors.inkPrimary
                              : AppColors.surfaceMuted,
                          borderRadius: BorderRadius.circular(10),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(10),
                            onTap: product.inStock ? _quickAdd : null,
                            child: Center(
                              child: _adding
                                  ? const SizedBox(
                                      width: 14,
                                      height: 14,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : Icon(
                                      Icons.add_shopping_cart_rounded,
                                      size: 16,
                                      color: product.inStock
                                          ? Colors.white
                                          : AppColors.inkSubtle,
                                    ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniIconButton extends StatelessWidget {
  const _MiniIconButton({
    required this.icon,
    required this.iconColor,
    required this.onTap,
    this.active = false,
  });

  final IconData icon;
  final Color iconColor;
  final VoidCallback onTap;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: active
          ? AppColors.brand50
          : Colors.white.withValues(alpha: 0.92),
      shape: CircleBorder(
        side: BorderSide(
          color: active ? AppColors.brand200 : AppColors.border,
        ),
      ),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Icon(icon, size: 15, color: iconColor),
        ),
      ),
    );
  }
}
