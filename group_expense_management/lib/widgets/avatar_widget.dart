import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

class AvatarWidget extends StatelessWidget {
  final double radius;
  final ImageProvider? imageProvider;
  final String? imageUrl;
  final String? fallbackAsset;
  final Color? backgroundColor;
  final Widget? fallbackChild;
  final Widget? child;

  const AvatarWidget({
    super.key,
    this.radius = 20,
    this.imageProvider,
    this.imageUrl,
    this.fallbackAsset,
    this.backgroundColor,
    this.fallbackChild,
    this.child,
  });

  @override
  Widget build(BuildContext context) {
    ImageProvider? finalImage;

    if (imageProvider != null) {
      finalImage = imageProvider;
    } else if (imageUrl != null && imageUrl!.isNotEmpty) {
      finalImage = CachedNetworkImageProvider(imageUrl!);
    } else if (fallbackAsset != null) {
      finalImage = AssetImage(fallbackAsset!);
    }

    return CircleAvatar(
      radius: radius,
      backgroundImage: finalImage,
      backgroundColor: backgroundColor ?? Colors.grey[200],
      child: finalImage == null ? fallbackChild : child,
    );
  }
}
