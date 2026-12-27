import 'package:material_ui/material_ui.dart';

import '../../core/brand/brand.dart';
import '../common/brand_mark.dart';

/// First screen: the official lock-up, then the app.
///
/// The mark, the word and the descriptor are one drawing from the owner's own
/// file, shown on the light it was drawn on: redrawing them from text put the
/// app's own type in place of the artwork and lost the spacing between them.
class SplashPage extends StatelessWidget {
  const SplashPage({super.key});

  /// The lock-up's own proportions (3:2). The image is laid out at this ratio
  /// so no letter is ever cropped, at any screen width.
  static const double lockupAspect = 3 / 2;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Brand.cream,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Spacer(),
                  AspectRatio(
                    aspectRatio: lockupAspect,
                    child: Image.asset(
                      'assets/brand/splash_lockup.png',
                      fit: BoxFit.contain,
                    ),
                  ),
                  const Spacer(),
                  Container(
                    height: 1,
                    width: 120,
                    color: Brand.orange.withValues(alpha: 0.55),
                  ),
                  const SizedBox(height: 16),
                  const DeveloperCredit(color: Brand.darkNavyInk),
                  // The credit sits above the gesture bar rather than against
                  // the bottom edge of the window.
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
