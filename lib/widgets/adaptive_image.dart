import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:luxsav_companion/data/catalogue.dart';

/// A bundled asset image or a live network image, picked by whether [path]
/// looks like a URL.
///
/// A network photo is loaded the fast way:
/// * the smallest of the portal's [sizes] that is sharp in the space it fills
///   (a 160-point card on a 3x phone loads the 480 px copy, a full-width hero
///   the 1600 px one), never the original upload;
/// * decoded at that size, so a big photo never costs a big decode;
/// * kept in the phone's disk cache, so the second launch shows it at once,
///   with no signal too;
/// * painted in the photo's own [colour] while it loads, then faded in.
///
/// A photo that fails to load shows [errorBuilder] instead of a broken icon.
class AdaptiveImage extends StatelessWidget {
  const AdaptiveImage(
    this.path, {
    super.key,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.errorBuilder,
    this.sizes,
    this.colour,
  });

  final String path;
  final double? width;
  final double? height;
  final BoxFit fit;
  final WidgetBuilder? errorBuilder;

  /// The portal's copies of [path]; null means only [path] exists.
  final ImageSizes? sizes;

  /// The photo's average colour (0xRRGGBB), shown while it loads.
  final int? colour;

  bool get _isNetwork =>
      path.startsWith('http://') || path.startsWith('https://');

  /// Widget tests have no disk cache (it needs the platform), so they load
  /// photos the plain way.
  static bool get _diskCache => !WidgetsBinding.instance.runtimeType
      .toString()
      .contains('TestWidgetsFlutterBinding');

  /// The address to load for a box [logicalWidth] wide on this screen.
  static String pick(
    String path,
    ImageSizes? sizes,
    double logicalWidth,
    double pixelRatio,
  ) => sizes == null ? path : sizes.forWidth(logicalWidth * pixelRatio);

  /// Starts loading a photo before it is on screen (the next page's hero, the
  /// first cards of a list), so it is there when the traveller gets there.
  static Future<void> precache(
    BuildContext context,
    String? path, {
    ImageSizes? sizes,
    double? width,
  }) async {
    if (path == null || !path.startsWith('http') || !_diskCache) return;
    final mq = MediaQuery.maybeOf(context);
    final w = width ?? mq?.size.width ?? 400;
    final url = pick(path, sizes, w, mq?.devicePixelRatio ?? 2);
    try {
      await precacheImage(CachedNetworkImageProvider(url), context);
    } catch (_) {
      // Only a head start; the image loads normally if this fails.
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_isNetwork) {
      return Image.asset(
        path,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: errorBuilder == null
            ? null
            : (context, error, stack) => errorBuilder!(context),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final mq = MediaQuery.maybeOf(context);
        final ratio = mq?.devicePixelRatio ?? 2;
        final logical =
            width ??
            (constraints.maxWidth.isFinite
                ? constraints.maxWidth
                : (mq?.size.width ?? 400));
        final url = pick(path, sizes, logical, ratio);
        // Decode no bigger than shown (and never above 2000 px).
        final decode = (logical * ratio).clamp(64, 2000).round();
        final hold = _hold(context);
        Widget failed(BuildContext c) =>
            errorBuilder?.call(c) ?? SizedBox(width: width, height: height);

        if (!_diskCache) {
          return Image.network(
            url,
            width: width,
            height: height,
            fit: fit,
            cacheWidth: decode,
            frameBuilder: (context, child, frame, sync) =>
                frame == null && !sync ? hold : child,
            errorBuilder: (c, error, stack) => failed(c),
          );
        }
        // A big photo first shows the small copy the card before it already
        // cached, so the page opens on a picture, then sharpens.
        final small = sizes?.thumb;
        final first = small != null && small != url
            ? CachedNetworkImage(
                imageUrl: small,
                width: width,
                height: height,
                fit: fit,
                fadeInDuration: Duration.zero,
                placeholder: (_, _) => hold,
                errorWidget: (_, _, _) => hold,
              )
            : hold;
        return CachedNetworkImage(
          imageUrl: url,
          width: width,
          height: height,
          fit: fit,
          memCacheWidth: decode,
          fadeInDuration: const Duration(milliseconds: 220),
          fadeOutDuration: Duration.zero,
          placeholder: (_, _) => first,
          errorWidget: (c, _, _) => failed(c),
        );
      },
    );
  }

  /// What shows while the photo loads: its own colour, else a soft neutral.
  Widget _hold(BuildContext context) {
    final c = colour;
    final light = Theme.of(context).brightness == Brightness.light;
    return Container(
      width: width,
      height: height,
      color: c != null
          ? Color(0xFF000000 | c)
          : (light ? const Color(0xFFEFF2EF) : const Color(0xFF1E2420)),
    );
  }
}
