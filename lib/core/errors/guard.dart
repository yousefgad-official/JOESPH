/// Runs [action] and turns a thrown error into a report instead of a crash.
///
/// A plugin call (an audio player, a file picker, a share sheet, the camera)
/// throws for reasons the user can do nothing about: a damaged file, an
/// unsupported codec, a revoked permission, a platform implementation that is
/// not there. Thrown from inside `onPressed`, the button looks dead and the
/// user presses it again, which is worse than an error message.
Future<T?> guardValue<T>(
  Future<T> Function() action, {
  required void Function() onFailure,
}) async {
  try {
    return await action();
  } catch (_) {
    onFailure();
    return null;
  }
}

Future<bool> guard(
  Future<void> Function() action, {
  required void Function() onFailure,
}) async {
  try {
    await action();
    return true;
  } catch (_) {
    onFailure();
    return false;
  }
}
