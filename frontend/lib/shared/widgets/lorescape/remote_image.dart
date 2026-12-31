import 'package:cached_network_image/cached_network_image.dart';
import 'package:context_app/app/config/lorescape_tokens.dart';
import 'package:context_app/core/services/place_image_cache_manager.dart';
import 'package:flutter/material.dart';

/// 填滿空間的網路圖片。沒有圖或載不到時用品牌色的漸層頂著。
class RemoteImage extends StatelessWidget {
  const RemoteImage(this.url, {super.key});

  final String? url;

  @override
  Widget build(BuildContext context) {
    final url = this.url;
    if (url == null || url.isEmpty) return const BrandGradient();
    return CachedNetworkImage(
      imageUrl: url,
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
      cacheManager: PlaceImageCacheManager.instance,
      placeholder: (context, _) => ColoredBox(
        color: context.tokens.paperSunk,
        child: const SizedBox.expand(),
      ),
      errorWidget: (_, _, _) => const BrandGradient(),
    );
  }
}

/// 沒有照片時的底。上面常疊白字，所以兩種主題都用深的。
class BrandGradient extends StatelessWidget {
  const BrandGradient({super.key});

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [LorescapeTokens.light.inkBg3, LorescapeTokens.light.clay],
      ),
    ),
    child: const SizedBox.expand(),
  );
}
