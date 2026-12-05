import 'dart:async';
import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/formatters.dart';
import '../models/order.dart';
import '../services/checkout_service.dart';

/// Displays an interactive Bakong KHQR payment sheet and polls payment verification.
/// Returns `true` if payment was verified on Bakong, `false` if closed pending.
Future<bool> showKhqrPaymentSheet(
  BuildContext context, {
  required Order order,
}) async {
  final res = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    isDismissible: false,
    enableDrag: false,
    backgroundColor: AppColors.background,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _KhqrSheetBody(order: order),
  );
  return res == true;
}

class _KhqrSheetBody extends StatefulWidget {
  const _KhqrSheetBody({required this.order});

  final Order order;

  @override
  State<_KhqrSheetBody> createState() => _KhqrSheetBodyState();
}

class _KhqrSheetBodyState extends State<_KhqrSheetBody> {
  final CheckoutService _service = CheckoutService();

  String _currency = 'USD';
  String? _qrString;
  String? _md5;
  bool _generating = true;
  bool _verifying = false;
  bool _paid = false;
  String? _statusMessage;
  int _secondsRemaining = 15 * 60;
  Timer? _countdownTimer;
  Timer? _pollTimer;

  @override
  void initState() {
    super.initState();
    _qrString = widget.order.latestPayment?.khqrPayload;
    _md5 = widget.order.latestPayment?.md5;
    _loadKhqr();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (_secondsRemaining > 0) {
        setState(() => _secondsRemaining--);
      }
    });
    _pollTimer = Timer.periodic(const Duration(seconds: 6), (_) {
      if (mounted && !_paid && !_verifying) {
        _verify(silent: true);
      }
    });
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _pollTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadKhqr() async {
    setState(() {
      _generating = true;
      _statusMessage = null;
    });
    try {
      final res = await _service.generateKhqr(
        widget.order.orderNumber,
        currency: _currency,
      );
      if (!mounted) return;
      setState(() {
        if (res.qrString != null && res.qrString!.isNotEmpty) {
          _qrString = res.qrString;
        }
        if (res.md5 != null && res.md5!.isNotEmpty) {
          _md5 = res.md5;
        }
        _generating = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _generating = false;
        if (_qrString == null || _qrString!.isEmpty) {
          _statusMessage = e.toString();
        }
      });
    }
  }

  Future<void> _verify({bool silent = false}) async {
    if (_verifying || _paid) return;
    setState(() {
      _verifying = true;
      if (!silent) _statusMessage = null;
    });
    try {
      final res = await _service.verifyPayment(
        widget.order.orderNumber,
        md5: _md5,
      );
      if (!mounted) return;
      if (res.paid) {
        _pollTimer?.cancel();
        _countdownTimer?.cancel();
        setState(() {
          _paid = true;
          _verifying = false;
          _statusMessage = res.message;
        });
        await Future.delayed(const Duration(milliseconds: 900));
        if (mounted) Navigator.of(context).pop(true);
      } else {
        setState(() {
          _verifying = false;
          if (!silent) _statusMessage = res.message;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _verifying = false;
        if (!silent) _statusMessage = e.toString();
      });
    }
  }

  String get _formattedTimer {
    final m = (_secondsRemaining ~/ 60).toString().padLeft(2, '0');
    final s = (_secondsRemaining % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final amountUsd = widget.order.totalAmount;
    final displayAmount = _currency == 'KHR'
        ? Formatters.khrPrice(amountUsd)
        : Formatters.price(amountUsd);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.khqrRed,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    'KHQR',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.0,
                      fontSize: 12,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Bakong KHQR Payment',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        'Order #${widget.order.orderNumber}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.inkMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(_paid),
                  child: const Text('Pay Later'),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Currency switch
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'USD', label: Text('USD (\$)')),
                ButtonSegment(value: 'KHR', label: Text('KHR (៛)')),
              ],
              selected: {_currency},
              onSelectionChanged: (sel) {
                setState(() => _currency = sel.first);
                _loadKhqr();
              },
            ),
            const SizedBox(height: 16),

            // KHQR Card
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.border),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 16,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 12,
                    ),
                    color: AppColors.khqrRed,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'PhoneHub Merchant',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                        Text(
                          'Expires $_formattedTimer',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        Text(
                          displayAmount,
                          style: const TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.6,
                            color: AppColors.ink,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'sophea_sreng2@bkrt · Scan with ABA, Bakong, Wing, ACLEDA',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 11.5,
                            color: AppColors.inkMuted,
                          ),
                        ),
                        const SizedBox(height: 18),
                        if (_paid)
                          Column(
                            children: const [
                              Icon(
                                Icons.check_circle_rounded,
                                size: 72,
                                color: AppColors.emerald,
                              ),
                              SizedBox(height: 10),
                              Text(
                                'Payment Confirmed!',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.emerald,
                                ),
                              ),
                            ],
                          )
                        else if (_generating && (_qrString == null || _qrString!.isEmpty))
                          const SizedBox(
                            height: 200,
                            child: Center(child: CircularProgressIndicator()),
                          )
                        else if (_qrString != null && _qrString!.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: QrImageView(
                              data: _qrString!,
                              version: QrVersions.auto,
                              size: 210,
                              backgroundColor: Colors.white,
                            ),
                          )
                        else
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 28),
                            child: Text(
                              'KHQR preview unavailable offline.',
                              style: TextStyle(color: AppColors.inkMuted),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            if (_statusMessage != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _paid ? AppColors.emeraldSoft : AppColors.infoSoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  _statusMessage!,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: _paid ? const Color(0xFF047857) : AppColors.brand700,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _paid || _verifying ? null : () => _verify(silent: false),
              icon: _verifying
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.verified_rounded, size: 19),
              label: Text(
                _paid
                    ? 'Payment Confirmed'
                    : (_verifying ? 'Checking Bakong...' : 'I Have Paid · Verify'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
