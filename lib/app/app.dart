import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    hide GlobalMaterialLocalizations, GlobalCupertinoLocalizations;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/brand/brand.dart';
import '../core/l10n/app_strings.dart';
import '../core/theme/app_theme.dart';
import '../domain/models/app_settings.dart';
import '../features/shell/app_shell.dart';
import '../features/splash/splash_page.dart';
import 'providers.dart';
import '../features/lock/lock_gate.dart';

class JoesphApp extends ConsumerWidget {
  const JoesphApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings =
        ref.watch(settingsProvider).value ?? const AppSettings();
    return MaterialApp(
      title: Brand.name,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: settings.themeMode,
      locale: settings.locale,
      supportedLocales: AppStrings.supportedLocales,
      localizationsDelegates: const [
        AppStrings.delegate,
        // material_ui ships the Material localizations for every locale.
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (context, child) {
        // Respect the system text size, within the range the layouts handle.
        final media = MediaQuery.of(context);
        // The system setting and the in-app control multiply, so a user who
        // already enlarged text on the phone still gets the size they picked
        // here. The product is capped where the layouts are tested.
        final systemFactor = media.textScaler.scale(14) / 14;
        final factor = (systemFactor * settings.textScale).clamp(0.85, 1.8);
        return MediaQuery(
          data: media.copyWith(textScaler: TextScaler.linear(factor)),
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: const _SplashGate(),
    );
  }
}

/// Shows the brand splash, then hands over to the shell.
class _SplashGate extends ConsumerStatefulWidget {
  const _SplashGate();

  @override
  ConsumerState<_SplashGate> createState() => _SplashGateState();
}

class _SplashGateState extends ConsumerState<_SplashGate> {
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    final duration = ref.read(splashDurationProvider);
    if (duration == Duration.zero) {
      _ready = true;
    } else {
      Future<void>.delayed(duration, () {
        if (mounted) setState(() => _ready = true);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 220),
      child: _ready
          ? const LockGate(child: AppShell())
          : const SplashPage(),
    );
  }
}
