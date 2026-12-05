import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/formatters.dart';
import '../models/order.dart';
import '../services/checkout_service.dart';
import '../widgets/khqr_payment_sheet.dart';
import '../widgets/network_phone_image.dart';

class OrderTrackingScreen extends StatefulWidget {
  const OrderTrackingScreen({super.key, this.initialOrderNumber});

  final String? initialOrderNumber;

  @override
  State<OrderTrackingScreen> createState() => _OrderTrackingScreenState();
}

class _OrderTrackingScreenState extends State<OrderTrackingScreen> {
  final CheckoutService _service = CheckoutService();
  final TextEditingController _ctrl = TextEditingController();

  Order? _order;
  bool _loading = false;
  String? _error;

  static const List<String> _pipeline = [
    'pending',
    'confirmed',
    'processing',
    'packed',
    'shipped',
    'out_for_delivery',
    'delivered',
  ];

  @override
  void initState() {
    super.initState();
    if (widget.initialOrderNumber != null &&
        widget.initialOrderNumber!.trim().isNotEmpty) {
      _ctrl.text = widget.initialOrderNumber!.trim();
      _lookup(_ctrl.text);
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _lookup(String orderNumber) async {
    final trimmed = orderNumber.trim();
    if (trimmed.isEmpty) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final order = await _service.trackOrder(trimmed);
      if (!mounted) return;
      setState(() {
        _order = order;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _order = null;
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _payKhqr() async {
    final order = _order;
    if (order == null) return;
    final paid = await showKhqrPaymentSheet(context, order: order);
    if (paid && mounted) {
      await _lookup(order.orderNumber);
    }
  }

  @override
  Widget build(BuildContext context) {
    final order = _order;
    final currentStepIndex = order != null
        ? _pipeline.indexOf(order.status.toLowerCase())
        : -1;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Track Order')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          const Text(
            'Enter your PhoneHub order number (e.g. PH-20261129-XXXXX) to view live fulfillment updates.',
            style: TextStyle(fontSize: 13, color: AppColors.inkMuted),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _ctrl,
                  textCapitalization: TextCapitalization.characters,
                  onSubmitted: _lookup,
                  decoration: const InputDecoration(
                    hintText: 'PH-YYYYMMDD-XXXXX',
                    prefixIcon: Icon(Icons.qr_code_scanner_rounded, size: 20),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              ElevatedButton(
                onPressed: _loading ? null : () => _lookup(_ctrl.text),
                child: _loading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Track'),
              ),
            ],
          ),
          const SizedBox(height: 18),
          if (_error != null)
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.dangerSoft,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                _error!,
                style: const TextStyle(
                  color: AppColors.danger,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          if (order != null) ...[
            // Order Header Card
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
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          order.orderNumber,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      _StatusChip(status: order.status),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Placed ${Formatters.dateTime(order.createdAt)}',
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.inkMuted,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Text(
                        'Payment: ${order.paymentMethod.toUpperCase()}',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: 8),
                      _StatusChip(status: order.paymentStatus),
                      const Spacer(),
                      Text(
                        Formatters.price(order.totalAmount),
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                  if (!order.isPaid && order.paymentMethod == 'khqr') ...[
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _payKhqr,
                        icon: const Icon(Icons.qr_code_2_rounded, size: 18),
                        label: const Text('Pay / Verify with KHQR'),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 18),

            // Progress Timeline
            if (currentStepIndex >= 0) ...[
              const Text(
                'Fulfillment Progress',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  children: _pipeline.asMap().entries.map((entry) {
                    final idx = entry.key;
                    final step = entry.value;
                    final done = idx <= currentStepIndex;
                    final current = idx == currentStepIndex;
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        children: [
                          Icon(
                            done
                                ? Icons.check_circle_rounded
                                : Icons.radio_button_unchecked_rounded,
                            size: 20,
                            color: current
                                ? AppColors.brand600
                                : (done
                                    ? AppColors.emerald
                                    : AppColors.borderStrong),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              Formatters.statusLabel(step),
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: current
                                    ? FontWeight.w800
                                    : (done
                                        ? FontWeight.w600
                                        : FontWeight.w400),
                                color: done
                                    ? AppColors.inkPrimary
                                    : AppColors.inkMuted,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],

            // Status History
            if (order.statusHistories.isNotEmpty) ...[
              const SizedBox(height: 18),
              const Text(
                'Activity Log',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              ...order.statusHistories.reversed.map(
                (h) => Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            Formatters.statusLabel(h.status),
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            Formatters.dateTime(h.createdAt),
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.inkMuted,
                            ),
                          ),
                        ],
                      ),
                      if (h.notes != null && h.notes!.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          h.notes!,
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: AppColors.inkSecondary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],

            // Items
            if (order.items.isNotEmpty) ...[
              const SizedBox(height: 18),
              const Text(
                'Ordered Devices',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              ...order.items.map(
                (item) => Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 54,
                        height: 60,
                        child: NetworkPhoneImage(
                          url: item.product?.displayImageUrl ?? '',
                          padding: const EdgeInsets.all(4),
                          borderRadius: 10,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.productName,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13.5,
                              ),
                            ),
                            if (item.variantName != null)
                              Text(
                                item.variantName!,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.inkMuted,
                                ),
                              ),
                            Text(
                              'Qty: ${item.quantity} · ${Formatters.price(item.unitPrice)}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.inkSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        Formatters.price(item.subtotal),
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});
  final String status;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: Formatters.statusBackground(status),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        Formatters.statusLabel(status),
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: Formatters.statusForeground(status),
        ),
      ),
    );
  }
}
