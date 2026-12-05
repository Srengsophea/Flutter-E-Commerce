import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';
import '../models/brand.dart';

class BrandBadge extends StatelessWidget {
  const BrandBadge({
    super.key,
    required this.brand,
    this.selected = false,
    this.onTap,
  });

  final Brand brand;
  final bool selected;
  final VoidCallback? onTap;

  Color _brandAccent(String slug) {
    switch (slug.toLowerCase()) {
      case 'apple':
        return const Color(0xFF18181B);
      case 'samsung':
        return const Color(0xFF034EA2);
      case 'google':
        return const Color(0xFF4285F4);
      case 'xiaomi':
        return const Color(0xFFFF6900);
      case 'oneplus':
        return const Color(0xFFEB0029);
      case 'oppo':
        return const Color(0xFF046A38);
      case 'vivo':
        return const Color(0xFF415FFF);
      case 'nothing':
        return const Color(0xFF111827);
      case 'asus':
        return const Color(0xFFDC2626);
      default:
        return AppColors.brand600;
    }
  }

  IconData _brandIcon(String slug) {
    switch (slug.toLowerCase()) {
      case 'apple':
        return Icons.apple_rounded;
      case 'google':
        return Icons.g_mobiledata_rounded;
      default:
        return Icons.smartphone_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final accent = _brandAccent(brand.slug);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: selected ? AppColors.inkPrimary : AppColors.background,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? AppColors.inkPrimary : AppColors.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: selected
                    ? Colors.white.withValues(alpha: 0.14)
                    : accent.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              alignment: Alignment.center,
              child: brand.slug.toLowerCase() == 'apple' ||
                      brand.slug.toLowerCase() == 'google'
                  ? Icon(
                      _brandIcon(brand.slug),
                      size: 18,
                      color: selected ? Colors.white : accent,
                    )
                  : Text(
                      brand.name.isNotEmpty
                          ? brand.name.substring(0, 1).toUpperCase()
                          : 'P',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: selected ? Colors.white : accent,
                      ),
                    ),
            ),
            const SizedBox(width: 9),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  brand.name,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.2,
                    fontWeight: FontWeight.w700,
                    color: selected ? Colors.white : AppColors.inkPrimary,
                  ),
                ),
                if (brand.productsCount > 0) ...[
                  const SizedBox(height: 2),
                  Text(
                    '${brand.productsCount} models',
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 10.5,
                      height: 1.2,
                      color: selected ? Colors.white70 : AppColors.inkMuted,
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
