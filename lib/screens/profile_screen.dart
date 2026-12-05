import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/config/app_config.dart';
import '../core/network/api_client.dart';
import '../core/theme/app_theme.dart';
import '../providers/auth_provider.dart';
import '../providers/cart_provider.dart';
import '../providers/catalog_provider.dart';
import '../providers/compare_provider.dart';
import '../providers/wishlist_provider.dart';
import '../services/catalog_service.dart';
import '../widgets/auth_sheet.dart';
import 'addresses_screen.dart';
import 'compare_screen.dart';
import 'order_tracking_screen.dart';
import 'orders_screen.dart';
import 'wishlist_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = context.read<AuthProvider>();
      if (auth.isAuthenticated) {
        auth.refreshDashboard();
      }
    });
  }

  Future<void> _openServerSettings() async {
    final ctrl = TextEditingController(text: AppConfig.serverBaseUrl);
    String? statusMsg;
    bool testing = false;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('API Server URL'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Point the mobile app to your PhoneHub Laravel backend.',
                style: TextStyle(fontSize: 12.5, color: AppColors.inkMuted),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: ctrl,
                decoration: const InputDecoration(
                  labelText: 'Server Base URL',
                  hintText: 'http://10.0.2.2:8000',
                ),
              ),
              if (statusMsg != null) ...[
                const SizedBox(height: 10),
                Text(
                  statusMsg!,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: statusMsg!.startsWith('Connected')
                        ? AppColors.emerald
                        : AppColors.danger,
                  ),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () async {
                await AppConfig.setServerUrl(null);
                ApiClient.instance.refreshBaseUrl();
                ctrl.text = AppConfig.serverBaseUrl;
                setDialogState(() => statusMsg = 'Reset to default.');
              },
              child: const Text('Reset'),
            ),
            TextButton(
              onPressed: testing
                  ? null
                  : () async {
                      setDialogState(() {
                        testing = true;
                        statusMsg = null;
                      });
                      await AppConfig.setServerUrl(ctrl.text);
                      ApiClient.instance.refreshBaseUrl();
                      try {
                        final brands = await CatalogService().fetchBrands();
                        setDialogState(() {
                          testing = false;
                          statusMsg =
                              'Connected! Found ${brands.length} brands.';
                        });
                      } catch (e) {
                        setDialogState(() {
                          testing = false;
                          statusMsg = 'Failed: $e';
                        });
                      }
                    },
              child: Text(testing ? 'Testing...' : 'Test'),
            ),
            ElevatedButton(
              onPressed: () async {
                await AppConfig.setServerUrl(ctrl.text);
                ApiClient.instance.refreshBaseUrl();
                if (!ctx.mounted) return;
                Navigator.of(ctx).pop();
                if (!mounted) return;
                context.read<CatalogProvider>().loadHome();
                context.read<CartProvider>().fetchCart();
                setState(() {});
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    ctrl.dispose();
  }

  Future<void> _openEditProfile() async {
    final auth = context.read<AuthProvider>();
    final user = auth.user;
    if (user == null) return;
    final nameCtrl = TextEditingController(text: user.name);
    final phoneCtrl = TextEditingController(text: user.phone ?? '');

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit Profile'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Full Name'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: phoneCtrl,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'Phone Number'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (nameCtrl.text.trim().isEmpty) return;
              final ok = await auth.updateProfile(
                name: nameCtrl.text,
                phone: phoneCtrl.text,
              );
              if (ctx.mounted) Navigator.pop(ctx);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      ok ? 'Profile updated' : (auth.error ?? 'Update failed'),
                    ),
                  ),
                );
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    nameCtrl.dispose();
    phoneCtrl.dispose();
  }

  Future<void> _openChangePassword() async {
    final auth = context.read<AuthProvider>();
    final currCtrl = TextEditingController();
    final newCtrl = TextEditingController();
    final confCtrl = TextEditingController();
    String? err;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Change Password'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (err != null) ...[
                Text(
                  err!,
                  style: const TextStyle(color: AppColors.danger, fontSize: 12.5),
                ),
                const SizedBox(height: 8),
              ],
              TextField(
                controller: currCtrl,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Current Password'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: newCtrl,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'New Password'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: confCtrl,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Confirm New Password',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                final msg = await auth.changePassword(
                  currentPassword: currCtrl.text,
                  password: newCtrl.text,
                  passwordConfirmation: confCtrl.text,
                );
                if (msg == null) {
                  if (ctx.mounted) Navigator.pop(ctx);
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Password changed!')),
                    );
                  }
                } else {
                  setDialogState(() => err = msg);
                }
              },
              child: const Text('Update'),
            ),
          ],
        ),
      ),
    );
    currCtrl.dispose();
    newCtrl.dispose();
    confCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final wishlist = context.watch<WishlistProvider>();
    final compareCount = context.watch<CompareProvider>().count;
    final user = auth.user;
    final dash = auth.dashboard;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Account')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          // User Header Card
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF18181B), Color(0xFF27272A)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: user == null
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Welcome to PhoneHub',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Sign in to manage orders, addresses, wishlist, and checkout faster.',
                        style: TextStyle(color: Colors.white70, fontSize: 13),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: AppColors.ink,
                            ),
                            onPressed: () => showAuthSheet(context),
                            child: const Text('Sign In'),
                          ),
                          const SizedBox(width: 10),
                          OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.white,
                              side: const BorderSide(color: Colors.white38),
                            ),
                            onPressed: () =>
                                showAuthSheet(context, initialRegister: true),
                            child: const Text('Create Account'),
                          ),
                        ],
                      ),
                    ],
                  )
                : Column(
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 26,
                            backgroundColor: AppColors.brand600,
                            child: Text(
                              user.name.isNotEmpty
                                  ? user.name[0].toUpperCase()
                                  : 'U',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  user.name,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                Text(
                                  user.email,
                                  style: const TextStyle(
                                    color: Colors.white70,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: _openEditProfile,
                            icon: const Icon(
                              Icons.edit_outlined,
                              color: Colors.white70,
                            ),
                          ),
                        ],
                      ),
                      if (dash != null) ...[
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            _StatPill('Orders', '${dash.totalOrders}'),
                            const SizedBox(width: 8),
                            _StatPill('Active', '${dash.pendingOrders}'),
                            const SizedBox(width: 8),
                            _StatPill('Delivered', '${dash.completedOrders}'),
                            const SizedBox(width: 8),
                            _StatPill('Saved', '${dash.wishlistCount}'),
                          ],
                        ),
                      ],
                    ],
                  ),
          ),

          const SizedBox(height: 18),
          const Text(
            'Shopping & Orders',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.7,
              color: AppColors.inkMuted,
            ),
          ),
          const SizedBox(height: 8),
          _MenuCard(
            children: [
              if (user != null) ...[
                _MenuTile(
                  icon: Icons.receipt_long_outlined,
                  title: 'My Orders',
                  subtitle: 'Order history & payment status',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const OrdersScreen()),
                  ),
                ),
                const Divider(height: 1),
                _MenuTile(
                  icon: Icons.location_on_outlined,
                  title: 'Saved Addresses',
                  subtitle: '${auth.addresses.length} address(es)',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const AddressesScreen()),
                  ),
                ),
                const Divider(height: 1),
              ],
              _MenuTile(
                icon: Icons.local_shipping_outlined,
                title: 'Track an Order',
                subtitle: 'Check live delivery status by order ID',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const OrderTrackingScreen(),
                  ),
                ),
              ),
              const Divider(height: 1),
              _MenuTile(
                icon: Icons.favorite_border_rounded,
                title: 'Wishlist',
                subtitle: '${wishlist.items.length} saved devices',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const WishlistScreen()),
                ),
              ),
              const Divider(height: 1),
              _MenuTile(
                icon: Icons.compare_arrows_rounded,
                title: 'Compare Devices',
                subtitle: '$compareCount selected',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const CompareScreen()),
                ),
              ),
            ],
          ),

          const SizedBox(height: 18),
          const Text(
            'Settings',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.7,
              color: AppColors.inkMuted,
            ),
          ),
          const SizedBox(height: 8),
          _MenuCard(
            children: [
              _MenuTile(
                icon: Icons.dns_outlined,
                title: 'API Server URL',
                subtitle: AppConfig.serverBaseUrl,
                onTap: _openServerSettings,
              ),
              if (user != null) ...[
                const Divider(height: 1),
                _MenuTile(
                  icon: Icons.lock_outline_rounded,
                  title: 'Change Password',
                  subtitle: 'Update your account password',
                  onTap: _openChangePassword,
                ),
                const Divider(height: 1),
                _MenuTile(
                  icon: Icons.logout_rounded,
                  title: 'Sign Out',
                  iconColor: AppColors.danger,
                  titleColor: AppColors.danger,
                  onTap: () async {
                    await auth.logout();
                    if (!context.mounted) return;
                    context.read<WishlistProvider>().clearLocal();
                    await context.read<CartProvider>().fetchCart();
                  },
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  const _StatPill(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(color: Colors.white70, fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }
}

class _MenuCard extends StatelessWidget {
  const _MenuCard({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(children: children),
    );
  }
}

class _MenuTile extends StatelessWidget {
  const _MenuTile({
    required this.icon,
    required this.title,
    this.subtitle,
    this.iconColor,
    this.titleColor,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final Color? iconColor;
  final Color? titleColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: iconColor ?? AppColors.inkPrimary),
      title: Text(
        title,
        style: TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 14.5,
          color: titleColor ?? AppColors.inkPrimary,
        ),
      ),
      subtitle: subtitle != null
          ? Text(
              subtitle!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12, color: AppColors.inkMuted),
            )
          : null,
      trailing: const Icon(
        Icons.chevron_right_rounded,
        color: AppColors.inkSubtle,
      ),
      onTap: onTap,
    );
  }
}
