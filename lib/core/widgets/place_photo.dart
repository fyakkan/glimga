import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/place.dart';
import '../../theme/glimga_theme.dart';
import 'skeleton.dart';

/// Wikimedia asks clients to identify themselves (requests without a
/// User-Agent get HTTP 403).
const _photoHeaders = {'User-Agent': 'Glimga/1.0 (hackaTUM 2026 Munich app; de.glimga.glimga)'};

/// Builds the image for a photo URL. Network + disk cache in the app;
/// overridden in tests (no platform plugins there).
final photoImageProvider = Provider<ImageProvider Function(String url)>(
  (ref) => (url) => CachedNetworkImageProvider(url, headers: _photoHeaders),
);

/// A place photo with a shimmer while loading and a drawn fallback (theme
/// colour + icon) for an empty URL or a load error – never a broken image.
class PlacePhotoView extends ConsumerWidget {
  const PlacePhotoView({
    super.key,
    required this.photo,
    required this.fallbackIcon,
    this.height,
    this.radius = 0,
    this.semanticLabel,
  });

  final PlacePhoto photo;
  final IconData fallbackIcon;
  final double? height;
  final double radius;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final fallback = PhotoFallback(icon: fallbackIcon);
    final Widget child;
    if (photo.isEmpty) {
      child = fallback;
    } else {
      child = Image(
        key: const Key('photo-image'),
        image: ref.watch(photoImageProvider)(photo.imageUrl),
        fit: BoxFit.cover,
        width: double.infinity,
        height: height,
        semanticLabel: semanticLabel,
        excludeFromSemantics: semanticLabel == null,
        gaplessPlayback: true,
        frameBuilder: (context, image, frame, wasSynchronouslyLoaded) {
          if (wasSynchronouslyLoaded || frame != null) return image;
          return const Skeleton(
            key: Key('photo-loading'),
            child: SkeletonBox(height: double.infinity, radius: 0),
          );
        },
        errorBuilder: (context, error, stackTrace) => fallback,
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox(width: double.infinity, height: height, child: child),
    );
  }
}

/// Drawn stand-in when there is no photo: soft teal with the category icon.
class PhotoFallback extends StatelessWidget {
  const PhotoFallback({super.key, required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: ColoredBox(
          key: const Key('photo-fallback'),
          color: GlimgaColors.tealSoft,
          child: Center(
            child: LayoutBuilder(
              builder: (context, c) {
                final size = (c.maxHeight.isFinite ? c.maxHeight * 0.4 : 48.0).clamp(24.0, 64.0);
                return Icon(icon, size: size, color: GlimgaColors.teal);
              },
            ),
          ),
        ),
      );
}
