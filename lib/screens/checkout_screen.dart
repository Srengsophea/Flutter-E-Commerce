import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/formatters.dart';
import '../models/user.dart';
import '../providers/auth_provider.dart';
import '../providers/cart_provider.dart';
import '../services/checkout_service.dart';
import '../widgets/auth_sheet.dart';
import '../widgets/khqr_payment_sheet.dart';
import 'order_tracking_screen.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _formKey = GlobalKey<FormState>();
  final _checkoutService = CheckoutService();

  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _line1Ctrl = TextEditingController();
  final _line2Ctrl = TextEditingController();
  final _communeCtrl = TextEditingController();
  final _districtCtrl = TextEditingController();
  final _provinceCtrl = TextEditingController(text: 'Phnom Penh');
  final _notesCtrl = TextEditingController();

  String _shippingMethod = 'standard';
  String _paymentMethod = 'khqr';
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _prefillUser());
  }

  void _prefillUser() {
    final auth = context.read<AuthProvider>();
    final user = auth.user;
    if (user != null) {
      if (_nameCtrl.text.isEmpty) _nameCtrl.text = user.name;
      if (_phoneCtrl.text.isEmpty && user.phone != null) {
        _phoneCtrl.text = user.phone!;
      }
      if (_emailCtrl.text.isEmpty) _emailCtrl.text = user.email;
    }
    final defaultAddr = auth.addresses.where((a) => a.isDefault).firstOrNull ??
        auth.addresses.firstOrNull;
    if (defaultAddr != null) {
      _applyAddress(defaultAddr);
    }
  }

  void _applyAddress(Address addr) {
    setState(() {
      _nameCtrl.text = addr.fullName;
      _phoneCtrl.text = addr.phone;
      _line1Ctrl.text = addr.addressLine1;
      _line2Ctrl.text = addr.addressLine2 ?? '';
      _communeCtrl.text = addr.commune ?? '';
      _districtCtrl.text = addr.district ?? '';
      _provinceCtrl.text = addr.province ?? addr.city ?? 'Phnom Penh';
      if (addr.deliveryNotes != null && addr.deliveryNotes!.isNotEmpty) {
        _notesCtrl.text = addr.deliveryNotes!;
      }
    });
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _line1Ctrl.dispose();
    _line2Ctrl.dispose();
    _communeCtrl.dispose();
    _districtCtrl.dispose();
    _provinceCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  double _shippingFeeFor(double subtotal) {
    switch (_shippingMethod) {
      case 'express':
        return 25.0;
      case 'pickup':
        return 0.0;
      default:
        return subtotal >= 500 ? 0.0 : 15.0;
    }
  }

  Future<void> _submitOrder() async {
    if (!_formKey.currentState!.validate() || _submitting) return;
    final cartProv = context.read<CartProvider>();
    final cart = cartProv.cart;
    if (cart.items.isEmpty) return;

    setState(() => _submitting = true);
    try {
      final shippingAddress = {
        'full_name': _nameCtrl.text.trim(),
        'phone': _phoneCtrl.text.trim(),
        'email': _emailCtrl.text.trim(),
        'address_line_1': _line1Ctrl.text.trim(),
        if (_line2Ctrl.text.trim().isNotEmpty)
          'address_line_2': _line2Ctrl.text.trim(),
        if (_communeCtrl.text.trim().isNotEmpty)
          'commune': _communeCtrl.text.trim(),
        if (_districtCtrl.text.trim().isNotEmpty)
          'district': _districtCtrl.text.trim(),
        'province': _provinceCtrl.text.trim().isEmpty
            ? 'Phnom Penh'
            : _provinceCtrl.text.trim(),
        'city': _provinceCtrl.text.trim().isEmpty
            ? 'Phnom Penh'
            : _provinceCtrl.text.trim(),
        'country': 'Cambodia',
        if (_notesCtrl.text.trim().isNotEmpty)
          'delivery_notes': _notesCtrl.text.trim(),
      };

      final res = await _checkoutService.checkout(
        shippingAddress: shippingAddress,
        paymentMethod: _paymentMethod,
        shippingMethod: _shippingMethod,
        customerNotes: _notesCtrl.text.trim(),
        items: cart.items,
        guestEmail: _emailCtrl.text.trim(),
        guestName: _nameCtrl.text.trim(),
        guestPhone: _phoneCtrl.text.trim(),
      );

      await cartProv.fetchCart();
      if (!mounted) return;
      await context.read<AuthProvider>().refreshDashboard();
      if (!mounted) return;

      if (_paymentMethod == 'khqr') {
        await showKhqrPaymentSheet(context, order: res.order);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Order placed successfully!')),
        );
      }

      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => OrderTrackingScreen(
            initialOrderNumber: res.order.orderNumber,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString()),
          backgroundColor: AppColors.danger,
        ),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final cart = context.watch<CartProvider>().cart;
    final shippingFee = _shippingFeeFor(cart.subtotal);
    final total =
        (cart.subtotal - cart.discountAmount + shippingFee + cart.taxAmount)
            .clamp(0.0, double.infinity);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Secure Checkout')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            // Guest prompt or saved addresses
            if (!auth.isAuthenticated)
              Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.brand50,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.brand200),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.person_outline_rounded,
                      color: AppColors.brand600,
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        'Have an account? Sign in to use saved addresses.',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.brand700,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () async {
                        final ok = await showAuthSheet(context);
                        if (ok && mounted) _prefillUser();
                      },
                      child: const Text('Sign In'),
                    ),
                  ],
                ),
              )
            else if (auth.addresses.isNotEmpty) ...[
              const Text(
                'Saved Addresses',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 88,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: auth.addresses.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 10),
                  itemBuilder: (_, i) {
                    final a = auth.addresses[i];
                    return InkWell(
                      onTap: () => _applyAddress(a),
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        width: 220,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    a.fullName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                                if (a.isDefault)
                                  const Text(
                                    'DEFAULT',
                                    style: TextStyle(
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.brand600,
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 3),
                            Text(
                              a.formattedSummary,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: AppColors.inkMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 16),
            ],

            // Shipping details
            const Text(
              'Shipping Details',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _nameCtrl,
              decoration: const InputDecoration(labelText: 'Full Name *'),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Required' : null,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _phoneCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(labelText: 'Phone *'),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'Required' : null,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextFormField(
                    controller: _emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(labelText: 'Email *'),
                    validator: (v) => (v == null || !v.contains('@'))
                        ? 'Valid email required'
                        : null,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _line1Ctrl,
              decoration: const InputDecoration(
                labelText: 'Street / House Number *',
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Required' : null,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _communeCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Sangkat / Commune',
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextFormField(
                    controller: _districtCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Khan / District',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _provinceCtrl,
              decoration: const InputDecoration(labelText: 'City / Province'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _notesCtrl,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Delivery Notes (Optional)',
              ),
            ),

            // Shipping method
            const SizedBox(height: 22),
            const Text(
              'Delivery Method',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            _MethodTile(
              title: 'Standard Delivery',
              subtitle: cart.subtotal >= 500
                  ? 'Free over \$500 · 1-3 business days'
                  : '1-3 business days',
              trailing: cart.subtotal >= 500 ? 'FREE' : '\$15.00',
              selected: _shippingMethod == 'standard',
              onTap: () => setState(() => _shippingMethod = 'standard'),
            ),
            const SizedBox(height: 8),
            _MethodTile(
              title: 'Express Same-Day',
              subtitle: 'Priority courier in Phnom Penh',
              trailing: '\$25.00',
              selected: _shippingMethod == 'express',
              onTap: () => setState(() => _shippingMethod = 'express'),
            ),
            const SizedBox(height: 8),
            _MethodTile(
              title: 'Store Pickup',
              subtitle: 'Collect at PhoneHub Flagship Store',
              trailing: 'FREE',
              selected: _shippingMethod == 'pickup',
              onTap: () => setState(() => _shippingMethod = 'pickup'),
            ),

            // Payment method
            const SizedBox(height: 22),
            const Text(
              'Payment Method',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            _MethodTile(
              icon: Icons.qr_code_2_rounded,
              title: 'Bakong KHQR',
              subtitle: 'ABA, Bakong, Wing, ACLEDA & 40+ banks',
              selected: _paymentMethod == 'khqr',
              onTap: () => setState(() => _paymentMethod = 'khqr'),
            ),
            const SizedBox(height: 8),
            _MethodTile(
              icon: Icons.payments_outlined,
              title: 'Cash on Delivery (COD)',
              subtitle: 'Pay in cash when your phone arrives',
              selected: _paymentMethod == 'cod',
              onTap: () => setState(() => _paymentMethod = 'cod'),
            ),
            const SizedBox(height: 8),
            _MethodTile(
              icon: Icons.credit_card_rounded,
              title: 'Card Payment (Stripe)',
              subtitle: 'Visa / Mastercard instant online settlement',
              selected: _paymentMethod == 'stripe',
              onTap: () => setState(() => _paymentMethod = 'stripe'),
            ),

            // Order Summary
            const SizedBox(height: 22),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Order Summary (${cart.totalCount} items)',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 10),
                  ...cart.items.map(
                    (it) => Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${it.quantity}× ${it.product?.name ?? 'Phone'}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.inkSecondary,
                              ),
                            ),
                          ),
                          Text(
                            Formatters.price(it.lineTotal),
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const Divider(height: 18),
                  _RowPair('Subtotal', Formatters.price(cart.subtotal)),
                  if (cart.discountAmount > 0) ...[
                    const SizedBox(height: 5),
                    _RowPair(
                      'Discount',
                      '-${Formatters.price(cart.discountAmount)}',
                      color: AppColors.emerald,
                    ),
                  ],
                  const SizedBox(height: 5),
                  _RowPair(
                    'Shipping',
                    shippingFee == 0 ? 'FREE' : Formatters.price(shippingFee),
                    color: shippingFee == 0 ? AppColors.emerald : null,
                  ),
                  const Divider(height: 18),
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
                        Formatters.price(total),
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
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          decoration: const BoxDecoration(
            color: AppColors.background,
            border: Border(top: BorderSide(color: AppColors.border)),
          ),
          child: ElevatedButton(
            onPressed: _submitting ? null : _submitOrder,
            child: _submitting
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : Text(
                    _paymentMethod == 'khqr'
                        ? 'Place Order & Show KHQR · ${Formatters.price(total)}'
                        : 'Place Order · ${Formatters.price(total)}',
                  ),
          ),
        ),
      ),
    );
  }
}

class _MethodTile extends StatelessWidget {
  const _MethodTile({
    this.icon,
    required this.title,
    required this.subtitle,
    this.trailing,
    required this.selected,
    required this.onTap,
  });

  final IconData? icon;
  final String title;
  final String subtitle;
  final String? trailing;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected ? AppColors.brand50 : AppColors.background,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? AppColors.brand600 : AppColors.border,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              selected
                  ? Icons.radio_button_checked_rounded
                  : Icons.radio_button_off_rounded,
              color: selected ? AppColors.brand600 : AppColors.inkSubtle,
              size: 20,
            ),
            if (icon != null) ...[
              const SizedBox(width: 10),
              Icon(icon, size: 22, color: AppColors.inkPrimary),
            ],
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13.5,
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
            if (trailing != null)
              Text(
                trailing!,
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                  color: trailing == 'FREE'
                      ? AppColors.emerald
                      : AppColors.inkPrimary,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _RowPair extends StatelessWidget {
  const _RowPair(this.label, this.value, {this.color});
  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 13, color: AppColors.inkMuted),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: color ?? AppColors.inkPrimary,
          ),
        ),
      ],
    );
  }
}
