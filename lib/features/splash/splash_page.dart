import 'package:material_ui/material_ui.dart';

import '../../core/brand/brand.dart';
import '../common/brand_mark.dart';

/// First screen: the identity, then the app.
class SplashPage extends StatelessWidget {
  const SplashPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Brand.darkNavy,
      // The gradient has to cover the window, not the width of the word inside
      // it: a DecoratedBox with no size of its own took the Column's width, and
      // the navy Scaffold showed as a hard strip down the side of the very
      // first screen.
      body: SizedBox.expand(
        child: DecoratedBox(
        decoration: const BoxDecoration(
          // Cobalt into the dark navy: the two colours the icon is drawn with,
          // so the launch window the system paints and the first frame are one
          // surface instead of a colour change.
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Brand.cobalt, Brand.darkNavy],
          ),
        ),
        // `expand`, because a Stack gives its non-positioned child loose
        // constraints and lays it at the start corner: the SafeArea took the
        // width of the wordmark and the whole block sat against the right edge
        // instead of in the middle of the screen.
        child: Stack(
          fit: StackFit.expand,
          children: [
            Positioned(
              top: -120,
              right: -80,
              child: _Glow(
                size: 320,
                color: Brand.accentOrange.withValues(alpha: 0.18),
              ),
            ),
            Positioned(
              bottom: -140,
              left: -100,
              child: _Glow(
                size: 380,
                color: Brand.cobalt.withValues(alpha: 0.45),
              ),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 32,
                  vertical: 24,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Spacer(),
                    const BrandLogo(size: 116, radius: 28),
                    const SizedBox(height: 28),
                    const BrandWordmark(
                      wordmarkSize: 52,
                      descriptorSize: 13,
                      showTagline: true,
                      color: Brand.pureWhite,
                    ),
                    const Spacer(),
                    Container(
                      height: 1,
                      width: 120,
                      color: Brand.accentOrange.withValues(alpha: 0.55),
                    ),
                    const SizedBox(height: 16),
                    const DeveloperCredit(color: Brand.pureWhite),
                  ],
                ),
              ),
            ),
          ],
          ),
        ),
      ),
    );
  }
}

class _Glow extends StatelessWidget {
  const _Glow({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [color, color.withValues(alpha: 0)],
        ),
      ),
    );
  }
}
