import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/config/app_config.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/formatters.dart';
import '../providers/catalog_provider.dart';
import '../providers/compare_provider.dart';
import '../widgets/brand_chip.dart';
import '../widgets/network_phone_image.dart';
import '../widgets/phonehub_logo.dart';
import '../widgets/product_card.dart';
import 'compare_screen.dart';
import 'order_tracking_screen.dart';
import 'product_detail_screen.dart';
import 'wishlist_screen.dart';

class _HeroDevice {
  const _HeroDevice({
    required this.slug,
    required this.brand,
    required this.name,
    required this.tagline,
    required this.specs,
    required this.price,
    required this.oldPrice,
  });

  final String slug;
  final String brand;
  final String name;
  final String tagline;
  final String specs;
  final double price;
  final double oldPrice;
}

const List<_HeroDevice> _spotlightDevices = [
  _HeroDevice(
    slug: 'iphone-16-pro-max',
    brand: 'APPLE',
    name: 'iPhone 16 Pro Max',
    tagline: 'Titanium Grade 5',
    specs: 'A18 Pro · 48MP Fusion · 5x Optical Zoom',
    price: 1149,
    oldPrice: 1199,
  ),
  _HeroDevice(
    slug: 'samsung-galaxy-s25-ultra',
    brand: 'SAMSUNG',
    name: 'Galaxy S25 Ultra',
    tagline: 'Snapdragon 8 Elite',
    specs: '200MP Quad Tele · Dynamic AMOLED 2X · S-Pen',
    price: 1299,
    oldPrice: 1399,
  ),
  _HeroDevice(
    slug: 'google-pixel-9-pro-xl',
    brand: 'GOOGLE',
    name: 'Pixel 9 Pro XL',
    tagline: 'Tensor G4 AI',
    specs: 'Pro Triple Visor · Super Actua · 16GB RAM',
    price: 1099,
    oldPrice: 1199,
  ),
];

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.onOpenCatalog,
  });

  final void Function({
    String? brandSlug,
    String? categorySlug,
    String? initialSearch,
    bool onSaleOnly,
    bool focusSearch,
  }) onOpenCatalog;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final PageController _heroController = PageController();
  int _activeHero = 0;
  Timer? _heroTimer;

  @override
  void initState() {
    super.initState();
    _heroTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted || !_heroController.hasClients) return;
      final next = (_activeHero + 1) % _spotlightDevices.length;
      _heroController.animateToPage(
        next,
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeOutCubic,
      );
    });
  }

  @override
  void dispose() {
    _heroTimer?.cancel();
    _heroController.dispose();
    super.dispose();
  }

  void _openProduct(String slug) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => ProductDetailScreen(slug: slug)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final catalog = context.watch<CatalogProvider>();
    final compareCount = context.watch<CompareProvider>().count;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        titleSpacing: 16,
        title: const PhoneHubLogo(),
        actions: [
          IconButton(
            tooltip: 'Search phones',
            icon: const Icon(Icons.search_rounded),
            onPressed: () => widget.onOpenCatalog(focusSearch: true),
          ),
          Stack(
            alignment: Alignment.center,
            children: [
              IconButton(
                tooltip: 'Compare phones',
                icon: const Icon(Icons.compare_arrows_rounded),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const CompareScreen()),
                ),
              ),
              if (compareCount > 0)
                Positioned(
                  top: 8,
                  right: 6,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 1,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.brand600,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '$compareCount',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          IconButton(
            tooltip: 'Wishlist',
            icon: const Icon(Icons.favorite_border_rounded),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const WishlistScreen()),
            ),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: catalog.loadHome,
        child: CustomScrollView(
          slivers: [
            // Search & Track bar
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
                child: Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        onTap: () => widget.onOpenCatalog(focusSearch: true),
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceMuted,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: const Row(
                            children: [
                              Icon(
                                Icons.search_rounded,
                                size: 20,
                                color: AppColors.inkMuted,
                              ),
                              SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'Search iPhone 16, Galaxy S25, Pixel...',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: AppColors.inkMuted,
                                    fontSize: 13.5,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    InkWell(
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const OrderTrackingScreen(),
                        ),
                      ),
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.brand50,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.brand200),
                        ),
                        child: const Row(
                          children: [
                            Icon(
                              Icons.local_shipping_outlined,
                              size: 18,
                              color: AppColors.brand600,
                            ),
                            SizedBox(width: 6),
                            Text(
                              'Track',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: AppColors.brand600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Connection error banner if backend unreachable
            if (catalog.homeError != null)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.amberSoft,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: AppColors.amber.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.wifi_off_rounded,
                          color: Color(0xFFB45309),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Backend Connection Issue',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13.5,
                                  color: Color(0xFF92400E),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                catalog.homeError!,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Color(0xFF92400E),
                                ),
                              ),
                            ],
                          ),
                        ),
                        TextButton(
                          onPressed: catalog.loadHome,
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

            // Flagship Hero Spotlight Carousel
            SliverToBoxAdapter(
              child: Column(
                children: [
                  SizedBox(
                    height: 222,
                    child: PageView.builder(
                      controller: _heroController,
                      onPageChanged: (i) => setState(() => _activeHero = i),
                      itemCount: _spotlightDevices.length,
                      itemBuilder: (context, index) {
                        final item = _spotlightDevices[index];
                        final imageUrl = AppConfig.resolveMediaUrl(
                          null,
                          fallbackSlug: item.slug,
                        );
                        return Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: InkWell(
                            onTap: () => _openProduct(item.slug),
                            borderRadius: BorderRadius.circular(22),
                            child: Container(
                              padding: const EdgeInsets.all(18),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [
                                    Color(0xFFFAFAFA),
                                    Color(0xFFEEF4FF),
                                  ],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                borderRadius: BorderRadius.circular(22),
                                border: Border.all(color: AppColors.border),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    flex: 6,
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 4,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppColors.inkPrimary,
                                            borderRadius:
                                                BorderRadius.circular(8),
                                          ),
                                          child: Text(
                                            '${item.brand} · ${item.tagline}',
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 10,
                                              fontWeight: FontWeight.w700,
                                              letterSpacing: 0.4,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 10),
                                        Text(
                                          item.name,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 20,
                                            fontWeight: FontWeight.w800,
                                            letterSpacing: -0.6,
                                            color: AppColors.ink,
                                            height: 1.15,
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          item.specs,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 11.5,
                                            color: AppColors.inkSecondary,
                                          ),
                                        ),
                                        const Spacer(),
                                        Row(
                                          children: [
                                            Text(
                                              Formatters.priceWhole(item.price),
                                              style: const TextStyle(
                                                fontSize: 18,
                                                fontWeight: FontWeight.w800,
                                                color: AppColors.ink,
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Text(
                                              Formatters.priceWhole(
                                                item.oldPrice,
                                              ),
                                              style: const TextStyle(
                                                fontSize: 12.5,
                                                color: AppColors.inkMuted,
                                                decoration:
                                                    TextDecoration.lineThrough,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    flex: 4,
                                    child: NetworkPhoneImage(
                                      url: imageUrl,
                                      padding: const EdgeInsets.all(4),
                                      backgroundColor: Colors.transparent,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(_spotlightDevices.length, (i) {
                      final active = i == _activeHero;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        width: active ? 20 : 6,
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
              ),
            ),

            // Official Brands strip
            if (catalog.brands.isNotEmpty) ...[
              SliverToBoxAdapter(
                child: _SectionHeader(
                  title: 'Official Manufacturers',
                  actionLabel: 'All Brands',
                  onAction: () => widget.onOpenCatalog(),
                ),
              ),
              SliverToBoxAdapter(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      for (var i = 0; i < catalog.brands.length; i++) ...[
                        if (i > 0) const SizedBox(width: 8),
                        BrandBadge(
                          brand: catalog.brands[i],
                          onTap: () => widget.onOpenCatalog(
                            brandSlug: catalog.brands[i].slug,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],

            // Quick Trust Strip
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 4),
                child: Row(
                  children: const [
                    Expanded(
                      child: _TrustPill(
                        icon: Icons.verified_user_outlined,
                        label: 'Official Warranty',
                      ),
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: _TrustPill(
                        icon: Icons.local_shipping_outlined,
                        label: 'Free Ship \$500+',
                      ),
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: _TrustPill(
                        icon: Icons.qr_code_2_rounded,
                        label: 'Bakong KHQR',
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Loading skeleton when initial fetch is running
            if (catalog.loadingHome && catalog.featured.isEmpty)
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 48),
                  child: Center(child: CircularProgressIndicator()),
                ),
              ),

            // Featured Flagships
            if (catalog.featured.isNotEmpty) ...[
              SliverToBoxAdapter(
                child: _SectionHeader(
                  title: 'Featured Flagships',
                  actionLabel: 'See All',
                  onAction: () => widget.onOpenCatalog(),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                sliver: SliverGrid(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final product = catalog.featured[index];
                      return ProductCard(
                        product: product,
                        onTap: () => _openProduct(product.slug),
                      );
                    },
                    childCount: catalog.featured.length,
                  ),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 0.68,
                  ),
                ),
              ),
            ],

            // Flash / Sale Deals
            if (catalog.deals.isNotEmpty) ...[
              SliverToBoxAdapter(
                child: _SectionHeader(
                  title: 'Hot Deals',
                  actionLabel: 'View Deals',
                  onAction: () => widget.onOpenCatalog(onSaleOnly: true),
                ),
              ),
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 256,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: catalog.deals.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 12),
                    itemBuilder: (_, index) {
                      final product = catalog.deals[index];
                      return SizedBox(
                        width: 172,
                        child: ProductCard(
                          product: product,
                          onTap: () => _openProduct(product.slug),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ],

            // Best Sellers
            if (catalog.bestsellers.isNotEmpty) ...[
              SliverToBoxAdapter(
                child: _SectionHeader(
                  title: 'Best Sellers',
                  actionLabel: 'Explore Catalog',
                  onAction: () => widget.onOpenCatalog(),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
                sliver: SliverGrid(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final product = catalog.bestsellers[index];
                      return ProductCard(
                        product: product,
                        onTap: () => _openProduct(product.slug),
                      );
                    },
                    childCount: catalog.bestsellers.length,
                  ),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 0.68,
                  ),
                ),
              ),
            ] else
              const SliverToBoxAdapter(child: SizedBox(height: 28)),
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    required this.actionLabel,
    required this.onAction,
  });

  final String title;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 12, 10),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 17.5,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.4,
                color: AppColors.ink,
              ),
            ),
          ),
          TextButton(
            onPressed: onAction,
            style: TextButton.styleFrom(
              foregroundColor: AppColors.brand600,
              textStyle: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(actionLabel),
                const SizedBox(width: 2),
                const Icon(Icons.chevron_right_rounded, size: 18),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TrustPill extends StatelessWidget {
  const _TrustPill({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 15, color: AppColors.brand600),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppColors.inkPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
