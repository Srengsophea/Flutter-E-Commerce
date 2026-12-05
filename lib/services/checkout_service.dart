import '../core/network/api_client.dart';
import '../models/cart.dart';
import '../models/order.dart';
import '../models/product.dart';

class CheckoutResult {
  const CheckoutResult({required this.order, required this.payment});
  final Order order;
  final Map<String, dynamic> payment;
}

class KhqrGenerationResult {
  const KhqrGenerationResult({
    this.qrString,
    this.md5,
    this.raw = const {},
  });
  final String? qrString;
  final String? md5;
  final Map<String, dynamic> raw;
}

class PaymentVerificationResult {
  const PaymentVerificationResult({
    required this.paid,
    required this.message,
    this.order,
  });
  final bool paid;
  final String message;
  final Order? order;
}

class OrdersPageResult {
  const OrdersPageResult({required this.orders, required this.meta});
  final List<Order> orders;
  final PaginationMeta meta;
}

class CheckoutService {
  CheckoutService({ApiClient? client}) : _client = client ?? ApiClient.instance;
  final ApiClient _client;

  Future<CheckoutResult> checkout({
    required Map<String, dynamic> shippingAddress,
    required String paymentMethod,
    String shippingMethod = 'standard',
    String? customerNotes,
    List<CartItem> items = const [],
    String? guestEmail,
    String? guestName,
    String? guestPhone,
    Map<String, dynamic>? paymentData,
  }) async {
    try {
      final res = await _client.dio.post(
        '/checkout',
        data: {
          'shipping_address': shippingAddress,
          'payment_method': paymentMethod,
          'shipping_method': shippingMethod,
          if (customerNotes != null && customerNotes.trim().isNotEmpty)
            'customer_notes': customerNotes.trim(),
          'payment_data': ?paymentData,
          if (items.isNotEmpty)
            'items': items
                .map(
                  (e) => {
                    'product_id': e.productId,
                    if (e.variantId != null) 'variant_id': e.variantId,
                    'quantity': e.quantity,
                  },
                )
                .toList(),
          'guest_session_id': _client.guestSessionId,
          if (guestEmail != null && guestEmail.isNotEmpty)
            'guest_email': guestEmail,
          if (guestName != null && guestName.isNotEmpty)
            'guest_name': guestName,
          if (guestPhone != null && guestPhone.isNotEmpty)
            'guest_phone': guestPhone,
        },
      );
      final data = res.data['data'] as Map<String, dynamic>;
      return CheckoutResult(
        order: Order.fromJson(data['order'] as Map<String, dynamic>),
        payment: data['payment'] is Map<String, dynamic>
            ? data['payment'] as Map<String, dynamic>
            : const {},
      );
    } catch (e) {
      throw ApiClient.parseError(e, fallback: 'Unable to complete checkout.');
    }
  }

  Future<OrdersPageResult> fetchOrders({int page = 1}) async {
    try {
      final res = await _client.dio.get(
        '/orders',
        queryParameters: {'page': page},
      );
      final raw = res.data['data'] as List? ?? const [];
      return OrdersPageResult(
        orders: raw
            .whereType<Map<String, dynamic>>()
            .map(Order.fromJson)
            .toList(),
        meta: PaginationMeta.fromJson(res.data['meta'] as Map<String, dynamic>?),
      );
    } catch (e) {
      throw ApiClient.parseError(e, fallback: 'Unable to load orders.');
    }
  }

  Future<Order> fetchOrderDetail(int id) async {
    try {
      final res = await _client.dio.get('/orders/$id');
      return Order.fromJson(res.data['data'] as Map<String, dynamic>);
    } catch (e) {
      throw ApiClient.parseError(e, fallback: 'Unable to load order detail.');
    }
  }

  Future<Order> trackOrder(String orderNumber) async {
    try {
      final res = await _client.dio.get('/orders/track/${orderNumber.trim()}');
      return Order.fromJson(res.data['data'] as Map<String, dynamic>);
    } catch (e) {
      throw ApiClient.parseError(
        e,
        fallback: 'Order not found. Please check your tracking ID.',
      );
    }
  }

  Future<KhqrGenerationResult> generateKhqr(
    String orderNumber, {
    String currency = 'USD',
  }) async {
    try {
      final res = await _client.dio.post(
        '/orders/$orderNumber/khqr',
        data: {'currency': currency},
      );
      final data = res.data['data'] as Map<String, dynamic>? ?? const {};
      return KhqrGenerationResult(
        qrString: (data['qrString'] ?? data['qr'])?.toString(),
        md5: data['md5']?.toString(),
        raw: data,
      );
    } catch (e) {
      throw ApiClient.parseError(e, fallback: 'Unable to generate KHQR.');
    }
  }

  Future<PaymentVerificationResult> verifyPayment(
    String orderNumber, {
    String? md5,
  }) async {
    try {
      final res = await _client.dio.post(
        '/orders/$orderNumber/verify-payment',
        data: {if (md5 != null && md5.isNotEmpty) 'md5': md5},
      );
      final body = res.data as Map<String, dynamic>;
      return PaymentVerificationResult(
        paid: body['paid'] == true,
        message: (body['message'] ?? '').toString(),
        order: body['data'] is Map<String, dynamic>
            ? Order.fromJson(body['data'] as Map<String, dynamic>)
            : null,
      );
    } catch (e) {
      throw ApiClient.parseError(e, fallback: 'Unable to verify payment.');
    }
  }
}
