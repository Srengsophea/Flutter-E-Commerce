import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';

class NetworkPhoneImage extends StatelessWidget {
  const NetworkPhoneImage({
    super.key,
    required this.url,
    this.fit = BoxFit.contain,
    this.padding = const EdgeInsets.all(10),
    this.borderRadius = 14,
    this.backgroundColor = AppColors.surface,
  });

  final String url;
  final BoxFit fit;
  final EdgeInsets padding;
  final double borderRadius;
  final Color backgroundColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(borderRadius),
      ),
      clipBehavior: Clip.antiAlias,
      padding: padding,
      child: url.isEmpty
          ? const Center(
              child: Icon(
                Icons.smartphone_rounded,
                size: 40,
                color: AppColors.inkSubtle,
              ),
            )
          : CachedNetworkImage(
              imageUrl: url,
              fit: fit,
              placeholder: (_, _) => Center(
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.borderStrong,
                  ),
                ),
              ),
              errorWidget: (_, _, _) => const Center(
                child: Icon(
                  Icons.smartphone_rounded,
                  size: 40,
                  color: AppColors.inkSubtle,
                ),
              ),
            ),
    );
  }
}
