import '../core/utils/formatters.dart';
import 'product.dart';

class Coupon {
  const Coupon({
    required this.id,
    required this.code,
    required this.type,
    required this.value,
    this.minSpend,
    this.maxDiscount,
    this.isActive = true,
  });

  final int id;
  final String code;
  final String type;
  final double value;
  final double? minSpend;
  final double? maxDiscount;
  final bool isActive;

  factory Coupon.fromJson(Map<String, dynamic> json) {
    return Coupon(
      id: Formatters.toInt(json['id']),
      code: (json['code'] ?? '').toString(),
      type: (json['type'] ?? 'fixed').toString(),
      value: Formatters.toDouble(json['value']),
      minSpend: json['min_spend'] != null
          ? Formatters.toDouble(json['min_spend'])
          : null,
      maxDiscount: json['max_discount'] != null
          ? Formatters.toDouble(json['max_discount'])
          : null,
      isActive: json['is_active'] == null
          ? true
          : (json['is_active'] == true || json['is_active'] == 1),
    );
  }
}

class CartItem {
  const CartItem({
    required this.id,
    required this.productId,
    this.variantId,
    required this.quantity,
    required this.unitPrice,
    this.product,
    this.variant,
  });

  final int id;
  final int productId;
  final int? variantId;
  final int quantity;
  final double unitPrice;
  final Product? product;
  final ProductVariant? variant;

  double get lineTotal => unitPrice * quantity;

  double? get originalUnitPrice {
    final base = variant?.price ?? product?.basePrice ?? 0;
    return base > unitPrice ? base : null;
  }

  factory CartItem.fromJson(Map<String, dynamic> json) {
    return CartItem(
      id: Formatters.toInt(json['id']),
      productId: Formatters.toInt(json['product_id']),
      variantId: json['variant_id'] == null
          ? null
          : Formatters.toInt(json['variant_id']),
      quantity: Formatters.toInt(json['quantity'], fallback: 1),
      unitPrice: Formatters.toDouble(json['unit_price']),
      product: json['product'] is Map<String, dynamic>
          ? Product.fromJson(json['product'] as Map<String, dynamic>)
          : null,
      variant: json['variant'] is Map<String, dynamic>
          ? ProductVariant.fromJson(json['variant'] as Map<String, dynamic>)
          : null,
    );
  }
}

class Cart {
  const Cart({
    this.id,
    this.items = const [],
    this.subtotal = 0,
    this.discountAmount = 0,
    this.shippingFee = 0,
    this.taxAmount = 0,
    this.totalAmount = 0,
    this.coupon,
  });

  final int? id;
  final List<CartItem> items;
  final double subtotal;
  final double discountAmount;
  final double shippingFee;
  final double taxAmount;
  final double totalAmount;
  final Coupon? coupon;

  int get totalCount => items.fold(0, (sum, item) => sum + item.quantity);

  static const Cart empty = Cart();

  factory Cart.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    return Cart(
      id: json['id'] == null ? null : Formatters.toInt(json['id']),
      items: rawItems is List
          ? rawItems
              .whereType<Map<String, dynamic>>()
              .map(CartItem.fromJson)
              .toList()
          : const [],
      subtotal: Formatters.toDouble(json['subtotal']),
      discountAmount: Formatters.toDouble(json['discount_amount']),
      shippingFee: Formatters.toDouble(json['shipping_fee']),
      taxAmount: Formatters.toDouble(json['tax_amount']),
      totalAmount: Formatters.toDouble(json['total_amount']),
      coupon: json['coupon'] is Map<String, dynamic>
          ? Coupon.fromJson(json['coupon'] as Map<String, dynamic>)
          : null,
    );
  }
}
