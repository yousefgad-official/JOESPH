import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/l10n/keys.dart';
import '../../core/lock/biometric.dart';
import '../../core/lock/pin_lock.dart';
import '../../core/theme/tokens.dart';
import '../common/brand_mark.dart';

/// Covers the app with a PIN pad when a lock is set.
///
/// The app locks again whenever it goes to the background, so handing the phone
/// to someone does not hand them the data.
class LockGate extends ConsumerStatefulWidget {
  const LockGate({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<LockGate> createState() => _LockGateState();
}

class _LockGateState extends ConsumerState<LockGate> {
  bool _unlocked = false;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onHide: () {
        if (mounted) setState(() => _unlocked = false);
      },
      onPause: () {
        if (mounted) setState(() => _unlocked = false);
      },
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider).value;
    final hash = settings?.pinHash;
    final salt = settings?.pinSalt;
    final lock = (hash != null && salt != null)
        ? PinLock(hash: hash, salt: salt)
        : null;

    if (lock == null || _unlocked) return widget.child;
    return LockScreen(
      lock: lock,
      biometricEnabled: settings?.biometricEnabled ?? false,
      onUnlocked: () => setState(() => _unlocked = true),
      // The way out of a forgotten PIN. There is no identity on a server to
      // check, so the only honest door is to delete what the lock is guarding
      // and start again; the screen says so in full before it opens.
      onForgotten: () async {
        await ref.read(settingsRepositoryProvider).deleteAllData();
        if (mounted) setState(() => _unlocked = true);
      },
    );
  }
}

/// The PIN pad itself. It only reports success; the gate owns the state.
class LockScreen extends StatefulWidget {
  const LockScreen({
    super.key,
    required this.lock,
    required this.onUnlocked,
    this.biometricEnabled = false,
    this.authenticate,
    this.onForgotten,
  });

  final PinLock lock;
  final VoidCallback onUnlocked;

  /// The PIN is always the way in; the fingerprint is an extra door.
  final bool biometricEnabled;

  /// Injected by tests; the app passes the device authenticator.
  final Future<bool> Function(String reason)? authenticate;

  /// Wipes the local records after the user has confirmed, in writing, that
  /// they understand the PIN cannot be recovered. Null hides the door.
  final Future<void> Function()? onForgotten;

  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> {
  String _entered = '';
  bool _wrong = false;

  Future<void> _forgotPin() async {
    final strings = context.strings;
    final word = strings.t(L.lockForgotWord);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => _ForgotPinDialog(word: word),
    );
    if (confirmed != true) return;
    await widget.onForgotten?.call();
  }

  Future<void> _unlockWithBiometric() async {
    final authenticator =
        widget.authenticate ??
        (reason) => Biometric.authenticate(reason);
    final ok = await authenticator(context.strings.t(L.lockBiometricReason));
    if (ok && mounted) widget.onUnlocked();
  }

  void _press(String digit) {
    if (_entered.length >= PinLock.maxLength) return;
    setState(() {
      _entered += digit;
      _wrong = false;
    });
    if (_entered.length >= 4 && widget.lock.matches(_entered)) {
      widget.onUnlocked();
    }
  }

  void _backspace() {
    if (_entered.isEmpty) return;
    setState(() => _entered = _entered.substring(0, _entered.length - 1));
  }

  void _submit() {
    if (widget.lock.matches(_entered)) {
      widget.onUnlocked();
      return;
    }
    setState(() {
      _wrong = true;
      _entered = '';
    });
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final theme = Theme.of(context);
    // A PIN is four to eight digits, so the pad shows four dots and grows one
    // more per digit typed past that. Six fixed dots never filled for the
    // four-digit PIN the pad itself unlocks on.
    final dots = _entered.length < PinLock.minLength
        ? PinLock.minLength
        : _entered.length;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(Space.l),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const BrandLogo(size: 56),
                  const SizedBox(height: Space.l),
                  Text(
                    strings.t(L.lockTitle),
                    style: theme.textTheme.titleLarge,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: Space.s),
                  Text(
                    strings.t(L.lockHint),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: Space.l),
                  Row(
                    key: const ValueKey('pin-dots'),
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var i = 0; i < dots; i++)
                        Container(
                          margin: const EdgeInsets.symmetric(horizontal: 5),
                          width: 14,
                          height: 14,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: i < _entered.length
                                ? theme.colorScheme.secondary
                                : theme.colorScheme.onSurface.withValues(
                                    alpha: 0.15,
                                  ),
                          ),
                        ),
                    ],
                  ),
                  if (_wrong) ...[
                    const SizedBox(height: Space.s),
                    Text(
                      strings.t(L.lockWrong),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.error,
                      ),
                    ),
                  ],
                  const SizedBox(height: Space.l),
                  for (final row in const [
                    ['1', '2', '3'],
                    ['4', '5', '6'],
                    ['7', '8', '9'],
                    ['', '0', '<'],
                  ])
                    Padding(
                      padding: const EdgeInsets.only(bottom: Space.s),
                      // A number pad reads 1 2 3 left to right even in an
                      // Arabic interface; mirroring it puts 3 where 1 belongs.
                      child: Directionality(
                        textDirection: TextDirection.ltr,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            for (final key in row)
                              SizedBox(
                                width: 84,
                                height: 60,
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 4,
                                  ),
                                  child: key.isEmpty
                                      ? const SizedBox.shrink()
                                      : key == '<'
                                      ? IconButton(
                                          tooltip: strings.t(L.delete),
                                          onPressed: _backspace,
                                          icon: const Icon(
                                            Icons.backspace_outlined,
                                          ),
                                        )
                                      : FilledButton.tonal(
                                          onPressed: () => _press(key),
                                          child: Text(
                                            key,
                                            style: const TextStyle(
                                              fontSize: 20,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  TextButton(
                    onPressed: _submit,
                    child: Text(strings.t(L.lockUnlock)),
                  ),
                  if (widget.biometricEnabled)
                    TextButton.icon(
                      onPressed: _unlockWithBiometric,
                      icon: const Icon(Icons.fingerprint),
                      label: Text(strings.t(L.lockBiometric)),
                    ),
                  if (widget.onForgotten != null)
                    TextButton(
                      onPressed: _forgotPin,
                      child: Text(strings.t(L.lockForgot)),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Says what a forgotten PIN costs, and takes a written confirmation before it
/// does it. The confirm button stays dead until the word is typed exactly, so
/// the door cannot be opened by tapping twice.
class _ForgotPinDialog extends StatefulWidget {
  const _ForgotPinDialog({required this.word});

  final String word;

  @override
  State<_ForgotPinDialog> createState() => _ForgotPinDialogState();
}

class _ForgotPinDialogState extends State<_ForgotPinDialog> {
  final TextEditingController _typed = TextEditingController();

  @override
  void dispose() {
    _typed.dispose();
    super.dispose();
  }

  bool get _matches =>
      _typed.text.trim().toLowerCase() == widget.word.trim().toLowerCase();

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    return AlertDialog(
      title: Text(strings.t(L.lockForgotTitle)),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(strings.t(L.lockForgotBody)),
            const SizedBox(height: Space.l),
            Text(
              '${strings.t(L.lockForgotType)}: ${widget.word}',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: Space.s),
            TextField(
              key: const ValueKey('forgot-pin-word'),
              controller: _typed,
              autofocus: true,
              onChanged: (_) => setState(() {}),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(strings.t(L.cancel)),
        ),
        FilledButton(
          key: const ValueKey('forgot-pin-confirm'),
          onPressed: _matches
              ? () => Navigator.of(context).pop(true)
              : null,
          child: Text(strings.t(L.lockForgotConfirm)),
        ),
      ],
    );
  }
}
