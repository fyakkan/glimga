import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/place.dart';
import '../../theme/glimga_theme.dart';

/// Builds the image for a bundled photo asset (photos ship inside the app,
/// so they also work offline). Overridable in tests.
final photoImageProvider = Provider<ImageProvider Function(String asset)>(
  (ref) => (asset) => AssetImage(asset),
);

/// How long a photo takes to fade in once decoded.
const photoFadeDuration = Duration(milliseconds: 200);

/// A bundled place photo with a short fade-in and a drawn fallback (theme
/// colour + icon) for no photo or a missing/broken asset – never a broken
/// image.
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
        image: ref.watch(photoImageProvider)(photo.imageAsset),
        fit: BoxFit.cover,
        width: double.infinity,
        height: height,
        semanticLabel: semanticLabel,
        excludeFromSemantics: semanticLabel == null,
        gaplessPlayback: true,
        frameBuilder: (context, image, frame, wasSynchronouslyLoaded) {
          if (wasSynchronouslyLoaded) return image;
          // Soft teal underneath while the asset decodes, then a short fade.
          return ColoredBox(
            color: GlimgaColors.tealSoft,
            child: AnimatedOpacity(
              key: const Key('photo-fade'),
              opacity: frame == null ? 0 : 1,
              duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : photoFadeDuration,
              curve: Curves.easeOut,
              child: image,
            ),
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
