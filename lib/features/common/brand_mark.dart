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
            color: Brand.accentOrange.withValues(alpha: 0.18),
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

/// The JOESPH wordmark with its descriptor.
class BrandWordmark extends StatelessWidget {
  const BrandWordmark({
    super.key,
    this.wordmarkSize = 34,
    this.descriptorSize = 11,
    this.crossAxisAlignment = CrossAxisAlignment.center,
    this.showTagline = false,
    this.color,
  });

  /// The wordmark's colour. Defaults to the theme's text colour, which is white
  /// on the dark shell and the dark navy on a light card. The splash passes the
  /// brand white because it draws on a fixed dark background.
  final Color? color;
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
        Text(
          Brand.name,
          textDirection: TextDirection.ltr,
          style: TextStyle(
            fontFamily: Brand.fontLatin,
            fontFamilyFallback: Brand.fontFallback,
            fontSize: wordmarkSize,
            fontWeight: FontWeight.w800,
            letterSpacing: wordmarkSize * 0.06,
            height: 1.1,
            color: color ?? Theme.of(context).colorScheme.onSurface,
          ),
        ),
        SizedBox(height: descriptorSize * 0.3),
        Text(
          Brand.descriptorFor(languageCode),
          textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
          style: TextStyle(
            fontFamily: Brand.fontLatin,
            fontFamilyFallback: Brand.fontFallback,
            fontSize: descriptorSize,
            fontWeight: FontWeight.w600,
            letterSpacing: isArabic ? 0 : descriptorSize * 0.18,
            color: color ?? Theme.of(context).colorScheme.secondary,
            height: 1.2,
          ),
        ),
        if (showTagline) ...[
          SizedBox(height: descriptorSize * 0.6),
          Text(
            Brand.taglineFor(languageCode),
            textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
            style: TextStyle(
              fontFamily: Brand.fontLatin,
              fontFamilyFallback: Brand.fontFallback,
              // A shade larger in Arabic: at 11 points the shadda over the ط
              // reads as two dots, which makes «خطّط» look like «خطّق».
              fontSize: descriptorSize * (isArabic ? 1.35 : 1.05),
              fontWeight: FontWeight.w500,
              // The tagline takes the wordmark's colour when one is given: on
              // the splash the wordmark is brand white and the tagline was
              // left at the theme's tertiary ink, #666A74 on cobalt, 1.06:1.
              color: color ?? Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }
}

/// The developer credit, exactly as the user wrote it.
class DeveloperCredit extends StatelessWidget {
  const DeveloperCredit({
    super.key,
    this.alignment = TextAlign.center,
    this.color,
  });

  final TextAlign alignment;

  /// The credit's colour when it sits on a surface the theme does not own. On
  /// the splash it was the theme's secondary ink on cobalt: 1.06:1, the user's
  /// own name on his own launch screen.
  final Color? color;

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
            fontFamily: Brand.fontLatin,
            fontFamilyFallback: Brand.fontFallback,
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: color ?? scheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          Brand.developerCreditAr,
          textAlign: alignment,
          style: TextStyle(
            fontFamily: Brand.fontLatin,
            fontFamilyFallback: Brand.fontFallback,
            fontSize: 12.5,
            fontWeight: FontWeight.w500,
            color: color ?? scheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
