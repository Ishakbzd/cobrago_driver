import 'package:flutter/widgets.dart';

/// The Material 3 window size classes of `DESIGN_SYSTEM.md` section 2.
///
/// The app never locks an orientation (Q-001 is open); a page reads the class
/// from the available width and changes structure, not just scale.
enum WindowSizeClass {
  /// Below 600 logical pixels.
  compact,

  /// 600 to 839 logical pixels.
  medium,

  /// 840 logical pixels and above.
  expanded
  ;

  /// The class for a logical width.
  static WindowSizeClass forWidth(double width) {
    if (width < 600) return compact;
    if (width < 840) return medium;
    return expanded;
  }

  /// The class of the window around [context].
  static WindowSizeClass of(BuildContext context) {
    return forWidth(MediaQuery.sizeOf(context).width);
  }
}
