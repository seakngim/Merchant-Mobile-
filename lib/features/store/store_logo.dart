import 'package:flutter/material.dart';

import 'mock_photo.dart';
import 'store_media.dart';

/// The store's logo wherever the store is shown (profile card, side menu,
/// dashboard avatar). Updates live when the logo is changed or removed in
/// Edit store profile; shows [fallback] when there is no logo.
class StoreLogo extends StatelessWidget {
  const StoreLogo({super.key, required this.size, required this.fallback, this.radius, this.circle = false});
  final double size;
  final double? radius;
  final bool circle;
  final Widget fallback;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: StoreMedia.instance,
        builder: (context, _) {
          final logo = StoreMedia.instance.logo;
          if (logo == null) return fallback;
          return MockPhotoView(logo, size: size, radius: radius, circle: circle);
        },
      );
}
