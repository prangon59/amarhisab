import 'package:material_ui/material_ui.dart';

/// Consistent spacing, corner radii, and touch-target constants.
abstract final class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
  static const double xxxl = 32;

  static const double screenHorizontal = 16;
  static const double minTouchTarget = 48;

  /// Bottom clearance so scroll views never hide behind FloatingNavDock.
  static const double dockClearance = 104;
}

abstract final class AppRadii {
  static const double icon = 12;
  static const double control = 16;
  static const double card = 20;
  static const double hero = 24;
  static const double pill = 999;

  static final BorderRadius iconRadius = BorderRadius.circular(icon);
  static final BorderRadius controlRadius = BorderRadius.circular(control);
  static final BorderRadius cardRadius = BorderRadius.circular(card);
  static final BorderRadius heroRadius = BorderRadius.circular(hero);
  static final BorderRadius pillRadius = BorderRadius.circular(pill);
}
