import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// A user's photo, filling its box.
///
/// Kept on disk, so it is downloaded once rather than on every app start, and
/// decoded at the size it is shown: stored photos are up to 1440px, and
/// decoding one in full for a 36px icon is slow and holds megabytes of memory.
///
/// Handles the empty-URL case explicitly: a user with no photo has `photo_url:
/// ""`, which is not a valid image URL — so the placeholder must be chosen
/// *before* the network widget is built, not left to an error builder.
class AvatarImage extends StatelessWidget {
  const AvatarImage({super.key, required this.url, this.iconSize = 80});

  final String url;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    if (url.isEmpty) return _placeholder();
    return LayoutBuilder(builder: (context, box) {
      final side = box.biggest.longestSide;
      return CachedNetworkImage(
        imageUrl: url,
        fit: BoxFit.cover,
        width: box.hasBoundedWidth ? double.infinity : null,
        height: box.hasBoundedHeight ? double.infinity : null,
        memCacheWidth: side.isFinite && side > 0
            ? (side * MediaQuery.devicePixelRatioOf(context)).ceil()
            : null,
        fadeInDuration: const Duration(milliseconds: 150),
        fadeOutDuration: Duration.zero,
        errorWidget: (_, _, _) => _placeholder(),
        placeholder: (_, _) => Container(
          color: AppColors.skyLight.withValues(alpha: 0.4),
          // A spinner inside a small icon is only noise.
          child: side < 100
              ? null
              : const Center(
                  child: SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
        ),
      );
    });
  }

  Widget _placeholder() => Container(
        color: AppColors.skyLight,
        child: Icon(Icons.person_rounded,
            size: iconSize, color: AppColors.skyDark),
      );
}
