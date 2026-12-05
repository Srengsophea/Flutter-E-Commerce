import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/formatters.dart';
import '../models/product.dart';
import '../providers/cart_provider.dart';
import '../providers/compare_provider.dart';
import '../widgets/network_phone_image.dart';
import 'product_detail_screen.dart';

class CompareScreen extends StatefulWidget {
  const CompareScreen({super.key});

  @override
  State<CompareScreen> createState() => _CompareScreenState();
}

class _CompareScreenState extends State<CompareScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<CompareProvider>().ensureFullSpecs();
    });
  }

  String _storageSummary(Product p) {
    final storages = p.variants
        .map((v) => v.storage)
        .whereType<String>()
        .where((s) => s.isNotEmpty)
        .toSet()
        .toList();
    if (storages.isNotEmpty) {
      storages.sort(
        (a, b) =>
            Formatters.parseCapacityToGb(a) - Formatters.parseCapacityToGb(b),
      );
      return storages.join(' / ');
    }
    return p.findSpec(['storage', 'internal', 'rom']) ?? '—';
  }

  String _ramSummary(Product p) {
    final rams = p.variants
        .map((v) => v.ram)
        .whereType<String>()
        .where((s) => s.isNotEmpty)
        .toSet()
        .toList();
    if (rams.isNotEmpty) {
      rams.sort(
        (a, b) =>
            Formatters.parseCapacityToGb(a) - Formatters.parseCapacityToGb(b),
      );
      return rams.join(' / ');
    }
    return p.findSpec(['ram', 'memory']) ?? '—';
  }

  @override
  Widget build(BuildContext context) {
    final compare = context.watch<CompareProvider>();
    final items = compare.items;

    final rows = <MapEntry<String, String Function(Product)>>[
      MapEntry('Brand', (p) => p.brand?.name ?? '—'),
      MapEntry('Price', (p) => Formatters.price(p.effectivePrice)),
      MapEntry('Rating', (p) => '${p.ratingCache.toStringAsFixed(1)} ★'),
      MapEntry('Storage', _storageSummary),
      MapEntry('RAM', _ramSummary),
      MapEntry(
        'Display',
        (p) => p.findSpec(['display', 'screen', 'panel', 'oled']) ?? '—',
      ),
      MapEntry(
        'Chipset',
        (p) => p.findSpec(['chip', 'processor', 'soc', 'cpu']) ?? '—',
      ),
      MapEntry(
        'Camera',
        (p) => p.findSpec(['camera', 'rear', 'main']) ?? '—',
      ),
      MapEntry(
        'Battery',
        (p) => p.findSpec(['battery', 'mah', 'charging']) ?? '—',
      ),
      MapEntry('OS', (p) => p.findSpec(['os', 'operating', 'android', 'ios']) ?? '—'),
    ];

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('Compare (${items.length}/${CompareProvider.maxItems})'),
        actions: [
          if (items.isNotEmpty)
            TextButton(
              onPressed: compare.clear,
              child: const Text('Clear'),
            ),
        ],
      ),
      body: items.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: const [
                    Icon(
                      Icons.compare_arrows_rounded,
                      size: 48,
                      color: AppColors.inkSubtle,
                    ),
                    SizedBox(height: 14),
                    Text(
                      'No devices selected to compare',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      'Tap the compare icon on any smartphone card to compare specs side by side.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 13.5, color: AppColors.inkMuted),
                    ),
                  ],
                ),
              ),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (compare.loadingDetails)
                      const Padding(
                        padding: EdgeInsets.only(bottom: 10),
                        child: LinearProgressIndicator(),
                      ),
                    // Header row of devices
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(width: 96),
                        ...items.map((p) {
                          return Container(
                            width: 158,
                            margin: const EdgeInsets.only(right: 10),
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: Column(
                              children: [
                                Align(
                                  alignment: Alignment.topRight,
                                  child: InkWell(
                                    onTap: () => compare.remove(p.id),
                                    child: const Icon(
                                      Icons.close_rounded,
                                      size: 18,
                                      color: AppColors.inkMuted,
                                    ),
                                  ),
                                ),
                                InkWell(
                                  onTap: () => Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          ProductDetailScreen(slug: p.slug),
                                    ),
                                  ),
                                  child: SizedBox(
                                    height: 104,
                                    child: NetworkPhoneImage(
                                      url: p.displayImageUrl,
                                      padding: const EdgeInsets.all(6),
                                      backgroundColor: Colors.transparent,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  p.name,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                SizedBox(
                                  width: double.infinity,
                                  child: OutlinedButton(
                                    style: OutlinedButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 8,
                                      ),
                                    ),
                                    onPressed: p.inStock
                                        ? () async {
                                            final err = await context
                                                .read<CartProvider>()
                                                .addItem(
                                                  productId: p.id,
                                                  variantId:
                                                      p.variants.firstOrNull?.id,
                                                );
                                            if (!context.mounted) return;
                                            ScaffoldMessenger.of(context)
                                                .showSnackBar(
                                              SnackBar(
                                                content: Text(
                                                  err ??
                                                      'Added ${p.name} to cart',
                                                ),
                                              ),
                                            );
                                          }
                                        : null,
                                    child: const Text(
                                      'Add to Cart',
                                      style: TextStyle(fontSize: 12),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                      ],
                    ),
                    const SizedBox(height: 12),
                    // Spec Matrix Rows
                    ...rows.asMap().entries.map((rowEntry) {
                      final idx = rowEntry.key;
                      final row = rowEntry.value;
                      return Container(
                        decoration: BoxDecoration(
                          color: idx.isEven
                              ? AppColors.surface
                              : AppColors.background,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(
                              width: 96,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                ),
                                child: Text(
                                  row.key,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12.5,
                                    color: AppColors.inkMuted,
                                  ),
                                ),
                              ),
                            ),
                            ...items.map((p) {
                              return Container(
                                width: 158,
                                margin: const EdgeInsets.only(right: 10),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                ),
                                child: Text(
                                  row.value(p),
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.inkPrimary,
                                  ),
                                ),
                              );
                            }),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ),
    );
  }
}
