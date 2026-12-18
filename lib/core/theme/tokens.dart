import 'package:material_ui/material_ui.dart';

/// Design tokens. One scale, used everywhere, so that a value is never
/// invented at a call site.
///
/// The spacing scale is a 4 px grid: 4 / 8 / 12 / 16 / 20 / 24 / 32 / 40 / 48 /
/// 64. A screen's side padding is [Layout.screen] on phones and
/// [Layout.screenWide] from [Breakpoints.rail] up.
class Space {
  const Space._();
  static const double xxs = 2;
  static const double xs = 4;
  static const double s = 8;
  static const double m = 12;
  static const double l = 16;
  static const double xl = 20;
  static const double xxl = 24;
  static const double xxxl = 32;
  static const double huge = 40;
  static const double giant = 48;
  static const double massive = 64;
}

/// Corner radii. Cards are soft, not round: 20 px on a 393 px phone reads as a
/// card, not as a bubble. Pills are for actions and chips only.
class Radii {
  const Radii._();
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double xxl = 28;

  static const Radius card = Radius.circular(lg);
  static const Radius panel = Radius.circular(xl);
  static const Radius chip = Radius.circular(999);
  static const Radius field = Radius.circular(md);

  static const BorderRadius cardBorder = BorderRadius.all(card);
  static const BorderRadius panelBorder = BorderRadius.all(panel);
  static const BorderRadius chipBorder = BorderRadius.all(chip);
  static const BorderRadius fieldBorder = BorderRadius.all(field);
  static const BorderRadius xsBorder = BorderRadius.all(Radius.circular(xs));
  static const BorderRadius smBorder = BorderRadius.all(Radius.circular(sm));
  static const BorderRadius mdBorder = BorderRadius.all(Radius.circular(md));
  static const BorderRadius lgBorder = BorderRadius.all(Radius.circular(lg));
  static const BorderRadius xlBorder = BorderRadius.all(Radius.circular(xl));
}

/// Elevation. Light theme: a hairline plus a soft shadow, never a hard drop
/// shadow. Dark theme: elevation is carried by the surface colour, so the
/// shadows are almost invisible by design.
class Elevation {
  const Elevation._();
  static const List<BoxShadow> e0 = [];
  static const List<BoxShadow> e1 = [
    BoxShadow(color: Color(0x0D1C1E25), blurRadius: 2, offset: Offset(0, 1)),
  ];
  static const List<BoxShadow> e2 = [
    BoxShadow(color: Color(0x141C1E25), blurRadius: 18, offset: Offset(0, 6)),
    BoxShadow(color: Color(0x0A1C1E25), blurRadius: 3, offset: Offset(0, 1)),
  ];
  static const List<BoxShadow> e3 = [
    BoxShadow(color: Color(0x1F1C1E25), blurRadius: 40, offset: Offset(0, 18)),
    BoxShadow(color: Color(0x0F1C1E25), blurRadius: 6, offset: Offset(0, 2)),
  ];
}

/// Motion. Short and calm: nothing in the app moves for longer than a quarter
/// of a second, except a screen transition.
class Motion {
  const Motion._();
  static const Duration fast = Duration(milliseconds: 120);
  static const Duration normal = Duration(milliseconds: 180);
  static const Duration slow = Duration(milliseconds: 240);
  static const Duration sheet = Duration(milliseconds: 280);
  static const Curve curve = Curves.easeOutCubic;
}

/// Layout breakpoints. The phone shell is thumb-driven; from [rail] up the app
/// is a desktop window with a collapsible sidebar.
class Breakpoints {
  const Breakpoints._();
  static const double rail = 900;
  static const double wide = 1400;
}

class Layout {
  const Layout._();
  static const double screen = 20;
  static const double screenWide = 32;
  static const double railWidth = 84;
  static const double railExtended = 248;
  static const double contentMax = 1120;
  static const double bottomBarHeight = 68;
  static const double navCreateSize = 56;
  static const double touchTarget = 44;
}
