import 'package:material_ui/material_ui.dart';

import '../../core/brand/brand.dart';

/// The JOESPH logo from the brand kit.
class BrandLogo extends StatelessWidget {
  const BrandLogo({super.key, this.size = 72, this.radius = 20});

  final double size;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: [
          BoxShadow(
            color: Brand.premiumGold.withValues(alpha: 0.18),
            blurRadius: size * 0.25,
            offset: Offset(0, size * 0.06),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: Image.asset(
          'assets/brand/app_icon.png',
          width: size,
          height: size,
          filterQuality: FilterQuality.high,
          semanticLabel: Brand.name,
        ),
      ),
    );
  }
}

/// The JOESPH wordmark with its descriptor, in the brand gold gradient.
class BrandWordmark extends StatelessWidget {
  const BrandWordmark({
    super.key,
    this.wordmarkSize = 34,
    this.descriptorSize = 11,
    this.crossAxisAlignment = CrossAxisAlignment.center,
    this.showTagline = false,
  });

  final double wordmarkSize;
  final double descriptorSize;
  final CrossAxisAlignment crossAxisAlignment;
  final bool showTagline;

  @override
  Widget build(BuildContext context) {
    final languageCode = Localizations.localeOf(context).languageCode;
    final isArabic = languageCode == 'ar';
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: crossAxisAlignment,
      children: [
        ShaderMask(
          blendMode: BlendMode.srcIn,
          shaderCallback: (bounds) => Brand.goldGradient.createShader(bounds),
          child: Text(
            Brand.name,
            textDirection: TextDirection.ltr,
            style: TextStyle(
              fontFamily: 'Cairo',
              fontSize: wordmarkSize,
              fontWeight: FontWeight.w900,
              letterSpacing: wordmarkSize * 0.06,
              height: 1.1,
              color: Colors.white,
            ),
          ),
        ),
        SizedBox(height: descriptorSize * 0.3),
        Text(
          Brand.descriptorFor(languageCode),
          textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
          style: TextStyle(
            fontFamily: 'Cairo',
            fontSize: descriptorSize,
            fontWeight: FontWeight.w600,
            letterSpacing: isArabic ? 0 : descriptorSize * 0.18,
            color: Brand.premiumGold,
            height: 1.2,
          ),
        ),
        if (showTagline) ...[
          SizedBox(height: descriptorSize * 0.6),
          Text(
            Brand.taglineFor(languageCode),
            textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
            style: TextStyle(
              fontFamily: 'Cairo',
              // A shade larger in Arabic: at 11 points the shadda over the ط
              // reads as two dots, which makes «خطّط» look like «خطّق».
              fontSize: descriptorSize * (isArabic ? 1.35 : 1.05),
              fontWeight: FontWeight.w500,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }
}

/// The developer credit, exactly as the user wrote it.
class DeveloperCredit extends StatelessWidget {
  const DeveloperCredit({super.key, this.alignment = TextAlign.center});

  final TextAlign alignment;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final cross = alignment == TextAlign.center
        ? CrossAxisAlignment.center
        : CrossAxisAlignment.start;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: cross,
      children: [
        Text(
          Brand.developerCredit,
          textAlign: alignment,
          textDirection: TextDirection.ltr,
          style: TextStyle(
            fontFamily: 'Cairo',
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: scheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          Brand.developerCreditAr,
          textAlign: alignment,
          style: TextStyle(
            fontFamily: 'Cairo',
            fontSize: 12.5,
            fontWeight: FontWeight.w500,
            color: scheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
