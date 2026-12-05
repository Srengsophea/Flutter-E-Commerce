import 'package:flutter_test/flutter_test.dart';
import 'package:phonehub_mobile/core/config/app_config.dart';
import 'package:phonehub_mobile/core/utils/formatters.dart';
import 'package:phonehub_mobile/main.dart';
import 'package:phonehub_mobile/models/cart.dart';
import 'package:phonehub_mobile/models/order.dart';
import 'package:phonehub_mobile/models/product.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Formatters & AppConfig', () {
    test('formats USD and KHR prices accurately', () {
      expect(Formatters.price('1199.00'), '\$1,199.00');
      expect(Formatters.price(49.5), '\$49.50');
      expect(Formatters.khrPrice(10), '41,000 ៛');
      expect(Formatters.statusLabel('out_for_delivery'), 'Out For Delivery');
      expect(Formatters.parseCapacityToGb('1TB'), 1024);
      expect(Formatters.parseCapacityToGb('256GB'), 256);
    });

    test('resolves product media paths against active server origin', () {
      final resolved = AppConfig.resolveMediaUrl(
        '/images/products/iphone-16-pro-max.png',
      );
      expect(
        resolved,
        '${AppConfig.serverBaseUrl}/images/products/iphone-16-pro-max.png',
      );

      final fallback = AppConfig.resolveMediaUrl(
        null,
        fallbackSlug: 'galaxy-s25',
      );
      expect(
        fallback,
        '${AppConfig.serverBaseUrl}/images/products/galaxy-s25.png',
      );

      final external = AppConfig.resolveMediaUrl(
        'https://cdn.example.com/phone.png',
      );
      expect(external, 'https://cdn.example.com/phone.png');
    });
  });

  group('Model JSON parsing', () {
    test('parses Product with Laravel decimal string prices and variants', () {
      final product = Product.fromJson({
        'id': 1,
        'brand_id': 2,
        'category_id': 3,
        'name': 'iPhone 16 Pro Max',
        'slug': 'iphone-16-pro-max',
        'sku': 'IP16PM',
        'base_price': '1199.00',
        'sale_price': '1149.00',
        'is_featured': 1,
        'is_bestseller': true,
        'rating_cache': '4.90',
        'reviews_count': 24,
        'brand': {'id': 2, 'name': 'Apple', 'slug': 'apple'},
        'variants': [
          {
            'id': 11,
            'product_id': 1,
            'sku': 'IP16PM-256-TI',
            'name': 'Desert Titanium 256GB',
            'color': 'Desert Titanium',
            'color_hex': '#C5B09B',
            'storage': '256GB',
            'ram': '8GB',
            'price': '1199.00',
            'sale_price': '1149.00',
            'stock': 8,
          },
        ],
      });

      expect(product.hasDiscount, isTrue);
      expect(product.effectivePrice, 1149.0);
      expect(product.totalStock, 8);
      expect(product.brand?.name, 'Apple');
      expect(product.variants.first.storage, '256GB');
    });

    test('parses Cart and Order responses', () {
      final cart = Cart.fromJson({
        'id': 7,
        'subtotal': '1149.00',
        'discount_amount': '50.00',
        'shipping_fee': '0.00',
        'tax_amount': '0.00',
        'total_amount': '1099.00',
        'coupon': {
          'id': 1,
          'code': 'PHONEHUB50',
          'type': 'fixed',
          'value': '50.00',
        },
        'items': [
          {
            'id': 10,
            'product_id': 1,
            'variant_id': 11,
            'quantity': 1,
            'unit_price': '1149.00',
          },
        ],
      });
      expect(cart.totalCount, 1);
      expect(cart.totalAmount, 1099.0);
      expect(cart.coupon?.code, 'PHONEHUB50');

      final order = Order.fromJson({
        'id': 99,
        'order_number': 'PH-20261129-ABC12',
        'user_id': 2,
        'status': 'confirmed',
        'payment_status': 'paid',
        'payment_method': 'khqr',
        'subtotal': '1149.00',
        'total_amount': '1149.00',
        'created_at': '2026-11-29T10:00:00Z',
      });
      expect(order.isPaid, isTrue);
      expect(order.orderNumber, 'PH-20261129-ABC12');
    });
  });

  group('PhoneHubApp Widget Smoke Test', () {
    testWidgets('renders navigation tabs and home spotlight', (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(const PhoneHubApp(autoBootstrap: false));
      await tester.pump();

      expect(find.text('PhoneHub'), findsOneWidget);
      expect(find.text('Home'), findsOneWidget);
      expect(find.text('Catalog'), findsOneWidget);
      expect(find.text('Cart'), findsOneWidget);
      expect(find.text('Account'), findsOneWidget);

      await tester.tap(find.text('Account'));
      await tester.pump();
      expect(find.text('Welcome to PhoneHub'), findsOneWidget);

      await tester.scrollUntilVisible(find.text('API Server URL'), 200);
      expect(find.text('API Server URL'), findsOneWidget);
    });
  });
}
