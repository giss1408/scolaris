import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// The app was drawn for phones. In a wide browser window it sits in a centred column, and is told it is that narrow, so that layouts which
/// read the screen width (the side rail) behave as inside the column. Phones and tablets are not touched.
class WebFrame extends StatelessWidget {
  const WebFrame({super.key, required this.child, this.enabled = kIsWeb});

  static const maxWidth = 720.0;

  final Widget child;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    if (!enabled) return child;
    final media = MediaQuery.of(context);
    final width = min(media.size.width, maxWidth);
    return ColoredBox(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: Center(
        child: SizedBox(
          width: width,
          height: media.size.height,
          child: MediaQuery(data: media.copyWith(size: Size(width, media.size.height)), child: ClipRect(child: child)),
        ),
      ),
    );
  }
}
