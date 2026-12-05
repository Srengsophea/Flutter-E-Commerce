import '../core/utils/formatters.dart';
import 'product.dart';

class OrderItem {
  const OrderItem({
    required this.id,
    required this.orderId,
    required this.productId,
    this.variantId,
    required this.productName,
    this.variantName,
    required this.sku,
    required this.unitPrice,
    required this.quantity,
    required this.subtotal,
    this.product,
    this.review,
  });

  final int id;
  final int orderId;
  final int productId;
  final int? variantId;
  final String productName;
  final String? variantName;
  final String sku;
  final double unitPrice;
  final int quantity;
  final double subtotal;
  final Product? product;
  final Review? review;

  factory OrderItem.fromJson(Map<String, dynamic> json) {
    return OrderItem(
      id: Formatters.toInt(json['id']),
      orderId: Formatters.toInt(json['order_id']),
      productId: Formatters.toInt(json['product_id']),
      variantId: json['variant_id'] == null
          ? null
          : Formatters.toInt(json['variant_id']),
      productName: (json['product_name'] ?? '').toString(),
      variantName: json['variant_name']?.toString(),
      sku: (json['sku'] ?? '').toString(),
      unitPrice: Formatters.toDouble(json['unit_price']),
      quantity: Formatters.toInt(json['quantity'], fallback: 1),
      subtotal: Formatters.toDouble(json['subtotal']),
      product: json['product'] is Map<String, dynamic>
          ? Product.fromJson(json['product'] as Map<String, dynamic>)
          : null,
      review: json['review'] is Map<String, dynamic>
          ? Review.fromJson(json['review'] as Map<String, dynamic>)
          : null,
    );
  }
}

class OrderStatusHistory {
  const OrderStatusHistory({
    required this.id,
    required this.orderId,
    required this.status,
    this.notes,
    required this.createdAt,
  });

  final int id;
  final int orderId;
  final String status;
  final String? notes;
  final String createdAt;

  factory OrderStatusHistory.fromJson(Map<String, dynamic> json) {
    return OrderStatusHistory(
      id: Formatters.toInt(json['id']),
      orderId: Formatters.toInt(json['order_id']),
      status: (json['status'] ?? '').toString(),
      notes: json['notes']?.toString(),
      createdAt: (json['created_at'] ?? '').toString(),
    );
  }
}

class PaymentRecord {
  const PaymentRecord({
    required this.id,
    required this.transactionId,
    required this.provider,
    required this.amount,
    required this.currency,
    required this.status,
    this.payload = const {},
  });

  final int id;
  final String transactionId;
  final String provider;
  final double amount;
  final String currency;
  final String status;
  final Map<String, dynamic> payload;

  String? get khqrPayload =>
      (payload['qr_string'] ?? payload['khqr_payload'])?.toString();
  String? get md5 => payload['md5']?.toString();

  factory PaymentRecord.fromJson(Map<String, dynamic> json) {
    return PaymentRecord(
      id: Formatters.toInt(json['id']),
      transactionId: (json['transaction_id'] ?? '').toString(),
      provider: (json['provider'] ?? '').toString(),
      amount: Formatters.toDouble(json['amount']),
      currency: (json['currency'] ?? 'USD').toString(),
      status: (json['status'] ?? 'pending').toString(),
      payload: json['payload'] is Map<String, dynamic>
          ? json['payload'] as Map<String, dynamic>
          : const {},
    );
  }
}

class Order {
  const Order({
    required this.id,
    required this.orderNumber,
    required this.userId,
    required this.status,
    required this.paymentStatus,
    required this.paymentMethod,
    this.shippingMethod = 'standard',
    required this.subtotal,
    this.discountAmount = 0,
    this.couponCode,
    this.shippingFee = 0,
    this.taxAmount = 0,
    required this.totalAmount,
    this.shippingAddressSnapshot = const {},
    this.customerNotes,
    this.items = const [],
    this.statusHistories = const [],
    this.payments = const [],
    required this.createdAt,
  });

  final int id;
  final String orderNumber;
  final int userId;
  final String status;
  final String paymentStatus;
  final String paymentMethod;
  final String shippingMethod;
  final double subtotal;
  final double discountAmount;
  final String? couponCode;
  final double shippingFee;
  final double taxAmount;
  final double totalAmount;
  final Map<String, dynamic> shippingAddressSnapshot;
  final String? customerNotes;
  final List<OrderItem> items;
  final List<OrderStatusHistory> statusHistories;
  final List<PaymentRecord> payments;
  final String createdAt;

  bool get isPaid => paymentStatus.toLowerCase() == 'paid';

  PaymentRecord? get latestPayment => payments.isNotEmpty ? payments.last : null;

  factory Order.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    final rawHistories = json['status_histories'];
    final rawPayments = json['payments'];

    return Order(
      id: Formatters.toInt(json['id']),
      orderNumber: (json['order_number'] ?? '').toString(),
      userId: Formatters.toInt(json['user_id']),
      status: (json['status'] ?? 'pending').toString(),
      paymentStatus: (json['payment_status'] ?? 'pending').toString(),
      paymentMethod: (json['payment_method'] ?? 'cod').toString(),
      shippingMethod: (json['shipping_method'] ?? 'standard').toString(),
      subtotal: Formatters.toDouble(json['subtotal']),
      discountAmount: Formatters.toDouble(json['discount_amount']),
      couponCode: json['coupon_code']?.toString(),
      shippingFee: Formatters.toDouble(json['shipping_fee']),
      taxAmount: Formatters.toDouble(json['tax_amount']),
      totalAmount: Formatters.toDouble(json['total_amount']),
      shippingAddressSnapshot:
          json['shipping_address_snapshot'] is Map<String, dynamic>
              ? json['shipping_address_snapshot'] as Map<String, dynamic>
              : const {},
      customerNotes: json['customer_notes']?.toString(),
      items: rawItems is List
          ? rawItems
              .whereType<Map<String, dynamic>>()
              .map(OrderItem.fromJson)
              .toList()
          : const [],
      statusHistories: rawHistories is List
          ? rawHistories
              .whereType<Map<String, dynamic>>()
              .map(OrderStatusHistory.fromJson)
              .toList()
          : const [],
      payments: rawPayments is List
          ? rawPayments
              .whereType<Map<String, dynamic>>()
              .map(PaymentRecord.fromJson)
              .toList()
          : const [],
      createdAt: (json['created_at'] ?? '').toString(),
    );
  }
}
