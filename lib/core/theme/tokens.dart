import 'package:material_ui/material_ui.dart';

/// Design tokens from the JOESPH brand guidelines: 4/8/12/16/24/32 spacing,
/// 10-16 px cards, 18-24 px panels, 150-220 ms motion.
class Space {
  const Space._();
  static const double xs = 4;
  static const double s = 8;
  static const double m = 12;
  static const double l = 16;
  static const double xl = 24;
  static const double xxl = 32;
}

class Radii {
  const Radii._();
  static const Radius card = Radius.circular(14);
  static const Radius panel = Radius.circular(20);
  static const Radius chip = Radius.circular(10);
  static const BorderRadius cardBorder = BorderRadius.all(card);
  static const BorderRadius panelBorder = BorderRadius.all(panel);
  static const BorderRadius chipBorder = BorderRadius.all(chip);
}

class Motion {
  const Motion._();
  static const Duration fast = Duration(milliseconds: 150);
  static const Duration normal = Duration(milliseconds: 180);
  static const Duration slow = Duration(milliseconds: 220);
}

/// Layout breakpoint where the phone bottom bar gives way to a desktop rail.
class Breakpoints {
  const Breakpoints._();
  static const double rail = 900;
  static const double wide = 1400;
}
