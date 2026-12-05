import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/formatters.dart';
import '../providers/cart_provider.dart';
import '../widgets/network_phone_image.dart';
import 'checkout_screen.dart';
import 'product_detail_screen.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({super.key, this.onBrowseCatalog});

  final VoidCallback? onBrowseCatalog;

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  final TextEditingController _couponCtrl = TextEditingController();
  bool _applyingCoupon = false;

  static const double _freeShippingThreshold = 500.0;

  @override
  void dispose() {
    _couponCtrl.dispose();
    super.dispose();
  }

  Future<void> _applyCoupon(String code) async {
    if (code.trim().isEmpty || _applyingCoupon) return;
    setState(() => _applyingCoupon = true);
    final err = await context.read<CartProvider>().applyCoupon(code);
    if (!mounted) return;
    setState(() => _applyingCoupon = false);
    if (err == null) {
      _couponCtrl.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Coupon discount applied!')),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err), backgroundColor: AppColors.danger),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final cartProv = context.watch<CartProvider>();
    final cart = cartProv.cart;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('Cart (${cart.totalCount})'),
        actions: [
          if (cart.items.isNotEmpty)
            TextButton(
              onPressed: () async {
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Clear Cart?'),
                    content: const Text(
                      'Remove all devices currently in your shopping bag?',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        child: const Text('Cancel'),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        child: const Text('Clear'),
                      ),
                    ],
                  ),
                );
                if (ok == true && mounted) {
                  await cartProv.clearCart();
                }
              },
              child: const Text('Clear'),
            ),
        ],
      ),
      body: cartProv.loading && cart.items.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : cart.items.isEmpty
              ? _EmptyCart(onBrowse: widget.onBrowseCatalog)
              : RefreshIndicator(
                  onRefresh: cartProv.fetchCart,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                    children: [
                      // Free shipping progress meter
                      _ShippingMeter(subtotal: cart.subtotal),
                      const SizedBox(height: 14),

                      // Cart Items
                      ...cart.items.map((item) {
                        final product = item.product;
                        final variant = item.variant;
                        return Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.background,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              InkWell(
                                onTap: product != null
                                    ? () => Navigator.of(context).push(
                                          MaterialPageRoute(
                                            builder: (_) => ProductDetailScreen(
                                              slug: product.slug,
                                            ),
                                          ),
                                        )
                                    : null,
                                child: SizedBox(
                                  width: 82,
                                  height: 92,
                                  child: NetworkPhoneImage(
                                    url: product?.displayImageUrl ?? '',
                                    padding: const EdgeInsets.all(8),
                                    borderRadius: 12,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Expanded(
                                          child: Text(
                                            product?.name ?? 'Smartphone',
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w700,
                                              fontSize: 14.5,
                                            ),
                                          ),
                                        ),
                                        IconButton(
                                          visualDensity: VisualDensity.compact,
                                          padding: EdgeInsets.zero,
                                          constraints: const BoxConstraints(),
                                          icon: const Icon(
                                            Icons.delete_outline_rounded,
                                            size: 19,
                                            color: AppColors.inkMuted,
                                          ),
                                          onPressed: () =>
                                              cartProv.removeItem(item.id),
                                        ),
                                      ],
                                    ),
                                    if (variant != null) ...[
                                      const SizedBox(height: 3),
                                      Text(
                                        variant.shortLabel,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: AppColors.inkMuted,
                                        ),
                                      ),
                                    ],
                                    const SizedBox(height: 10),
                                    Row(
                                      children: [
                                        Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              Formatters.price(item.lineTotal),
                                              style: const TextStyle(
                                                fontSize: 15.5,
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                            if (item.originalUnitPrice != null)
                                              Text(
                                                Formatters.price(
                                                  item.originalUnitPrice! *
                                                      item.quantity,
                                                ),
                                                style: const TextStyle(
                                                  fontSize: 11.5,
                                                  color: AppColors.inkSubtle,
                                                  decoration: TextDecoration
                                                      .lineThrough,
                                                ),
                                              ),
                                          ],
                                        ),
                                        const Spacer(),
                                        Container(
                                          decoration: BoxDecoration(
                                            color: AppColors.surfaceMuted,
                                            borderRadius:
                                                BorderRadius.circular(10),
                                            border: Border.all(
                                              color: AppColors.border,
                                            ),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              InkWell(
                                                onTap: () async {
                                                  final err = await cartProv
                                                      .updateQuantity(
                                                    item.id,
                                                    item.quantity - 1,
                                                  );
                                                  if (err != null &&
                                                      context.mounted) {
                                                    ScaffoldMessenger.of(
                                                      context,
                                                    ).showSnackBar(
                                                      SnackBar(
                                                        content: Text(err),
                                                        backgroundColor:
                                                            AppColors.danger,
                                                      ),
                                                    );
                                                  }
                                                },
                                                child: const Padding(
                                                  padding: EdgeInsets.all(7),
                                                  child: Icon(
                                                    Icons.remove_rounded,
                                                    size: 16,
                                                  ),
                                                ),
                                              ),
                                              Padding(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 8,
                                                ),
                                                child: Text(
                                                  '${item.quantity}',
                                                  style: const TextStyle(
                                                    fontWeight: FontWeight.w700,
                                                    fontSize: 13.5,
                                                  ),
                                                ),
                                              ),
                                              InkWell(
                                                onTap: () async {
                                                  final err = await cartProv
                                                      .updateQuantity(
                                                    item.id,
                                                    item.quantity + 1,
                                                  );
                                                  if (err != null &&
                                                      context.mounted) {
                                                    ScaffoldMessenger.of(
                                                      context,
                                                    ).showSnackBar(
                                                      SnackBar(
                                                        content: Text(err),
                                                        backgroundColor:
                                                            AppColors.danger,
                                                      ),
                                                    );
                                                  }
                                                },
                                                child: const Padding(
                                                  padding: EdgeInsets.all(7),
                                                  child: Icon(
                                                    Icons.add_rounded,
                                                    size: 16,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      }),

                      const SizedBox(height: 8),

                      // Coupon section
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Promo Code',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13.5,
                              ),
                            ),
                            const SizedBox(height: 8),
                            if (cart.coupon != null)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.emeraldSoft,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.local_offer_outlined,
                                      size: 16,
                                      color: Color(0xFF047857),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        '${cart.coupon!.code} applied (-${Formatters.price(cart.discountAmount)})',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 13,
                                          color: Color(0xFF047857),
                                        ),
                                      ),
                                    ),
                                    TextButton(
                                      onPressed: cartProv.removeCoupon,
                                      child: const Text('Remove'),
                                    ),
                                  ],
                                ),
                              )
                            else ...[
                              Row(
                                children: [
                                  Expanded(
                                    child: TextField(
                                      controller: _couponCtrl,
                                      textCapitalization:
                                          TextCapitalization.characters,
                                      decoration: const InputDecoration(
                                        hintText: 'Enter code (e.g. WELCOME10)',
                                        isDense: true,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  ElevatedButton(
                                    onPressed: _applyingCoupon
                                        ? null
                                        : () => _applyCoupon(_couponCtrl.text),
                                    child: _applyingCoupon
                                        ? const SizedBox(
                                            width: 16,
                                            height: 16,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: Colors.white,
                                            ),
                                          )
                                        : const Text('Apply'),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 6,
                                children: [
                                  'WELCOME10',
                                  'PHONEHUB50',
                                  'FLAGSHIP100',
                                ].map((code) {
                                  return ActionChip(
                                    label: Text(
                                      code,
                                      style: const TextStyle(fontSize: 11),
                                    ),
                                    onPressed: () => _applyCoupon(code),
                                  );
                                }).toList(),
                              ),
                            ],
                          ],
                        ),
                      ),

                      const SizedBox(height: 14),

                      // Order Summary
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.background,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Column(
                          children: [
                            _SummaryLine(
                              label: 'Subtotal',
                              value: Formatters.price(cart.subtotal),
                            ),
                            if (cart.discountAmount > 0) ...[
                              const SizedBox(height: 8),
                              _SummaryLine(
                                label: 'Discount',
                                value: '-${Formatters.price(cart.discountAmount)}',
                                valueColor: AppColors.emerald,
                              ),
                            ],
                            const SizedBox(height: 8),
                            _SummaryLine(
                              label: 'Standard Shipping',
                              value: cart.shippingFee == 0
                                  ? 'FREE'
                                  : Formatters.price(cart.shippingFee),
                              valueColor: cart.shippingFee == 0
                                  ? AppColors.emerald
                                  : null,
                            ),
                            const Divider(height: 22),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Total',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                Text(
                                  Formatters.price(cart.totalAmount),
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w900,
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
      bottomNavigationBar: cart.items.isEmpty
          ? null
          : SafeArea(
              child: Container(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                decoration: const BoxDecoration(
                  color: AppColors.background,
                  border: Border(top: BorderSide(color: AppColors.border)),
                ),
                child: ElevatedButton.icon(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const CheckoutScreen()),
                  ),
                  icon: const Icon(Icons.lock_outline_rounded, size: 18),
                  label: Text(
                    'Checkout · ${Formatters.price(cart.totalAmount)}',
                  ),
                ),
              ),
            ),
    );
  }
}

class _ShippingMeter extends StatelessWidget {
  const _ShippingMeter({required this.subtotal});
  final double subtotal;

  @override
  Widget build(BuildContext context) {
    final remaining =
        (_CartScreenState._freeShippingThreshold - subtotal).clamp(0.0, 500.0);
    final progress =
        (subtotal / _CartScreenState._freeShippingThreshold).clamp(0.0, 1.0);
    final unlocked = remaining <= 0;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: unlocked ? AppColors.emeraldSoft : AppColors.brand50,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                unlocked
                    ? Icons.check_circle_rounded
                    : Icons.local_shipping_outlined,
                size: 18,
                color: unlocked ? const Color(0xFF047857) : AppColors.brand600,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  unlocked
                      ? 'You unlocked FREE standard shipping!'
                      : 'Add ${Formatters.price(remaining)} more for FREE shipping',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color:
                        unlocked ? const Color(0xFF047857) : AppColors.brand700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 6,
              backgroundColor: Colors.white,
              color: unlocked ? AppColors.emerald : AppColors.brand600,
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryLine extends StatelessWidget {
  const _SummaryLine({
    required this.label,
    required this.value,
    this.valueColor,
  });

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 13.5, color: AppColors.inkMuted),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: valueColor ?? AppColors.inkPrimary,
          ),
        ),
      ],
    );
  }
}

class _EmptyCart extends StatelessWidget {
  const _EmptyCart({this.onBrowse});
  final VoidCallback? onBrowse;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: AppColors.surfaceMuted,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Icon(
                Icons.shopping_bag_outlined,
                size: 34,
                color: AppColors.inkMuted,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Your bag is empty',
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            const Text(
              'Discover flagship smartphones with official warranty and instant KHQR or COD checkout.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13.5, color: AppColors.inkMuted),
            ),
            if (onBrowse != null) ...[
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: onBrowse,
                child: const Text('Explore Smartphones'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
