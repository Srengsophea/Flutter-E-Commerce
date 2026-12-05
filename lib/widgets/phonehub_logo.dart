import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';

class PhoneHubLogo extends StatelessWidget {
  const PhoneHubLogo({
    super.key,
    this.showWordmark = true,
    this.iconSize = 30,
  });

  final bool showWordmark;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Image.asset(
            'assets/images/phonehub_logo.png',
            width: iconSize,
            height: iconSize,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => Container(
              width: iconSize,
              height: iconSize,
              decoration: BoxDecoration(
                color: AppColors.inkPrimary,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.smartphone_rounded,
                color: Colors.white,
                size: 18,
              ),
            ),
          ),
        ),
        if (showWordmark) ...[
          const SizedBox(width: 9),
          const Text(
            'PhoneHub',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.6,
              color: AppColors.ink,
            ),
          ),
        ],
      ],
    );
  }
}
