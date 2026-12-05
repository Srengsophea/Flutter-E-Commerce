import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'core/config/app_config.dart';
import 'core/network/api_client.dart';
import 'core/theme/app_theme.dart';
import 'providers/auth_provider.dart';
import 'providers/cart_provider.dart';
import 'providers/catalog_provider.dart';
import 'providers/compare_provider.dart';
import 'providers/wishlist_provider.dart';
import 'screens/main_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppConfig.init();
  await ApiClient.instance.init();

  runApp(const PhoneHubApp());
}

class PhoneHubApp extends StatelessWidget {
  const PhoneHubApp({super.key, this.autoBootstrap = true});

  final bool autoBootstrap;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) {
            final p = AuthProvider();
            if (autoBootstrap) p.init();
            return p;
          },
        ),
        ChangeNotifierProvider(
          create: (_) {
            final p = CatalogProvider();
            if (autoBootstrap) p.loadHome();
            return p;
          },
        ),
        ChangeNotifierProvider(
          create: (_) {
            final p = CartProvider();
            if (autoBootstrap) p.fetchCart();
            return p;
          },
        ),
        ChangeNotifierProvider(
          create: (_) {
            final p = WishlistProvider();
            if (autoBootstrap && ApiClient.instance.hasToken) {
              p.fetchWishlist();
            }
            return p;
          },
        ),
        ChangeNotifierProvider(
          create: (_) {
            final p = CompareProvider();
            if (autoBootstrap) p.init();
            return p;
          },
        ),
      ],
      child: MaterialApp(
        title: 'PhoneHub',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        home: const MainShell(),
      ),
    );
  }
}
