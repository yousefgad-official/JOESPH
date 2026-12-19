import 'package:material_ui/material_ui.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/l10n/keys.dart';
import '../../core/location/device_location.dart';
import '../../core/theme/tokens.dart';

/// What the city card is saying about the device position.
enum LocationStage { idle, reading, fixed, refused }

/// The state the city card is in. One press moves it from [idle] to [reading]
/// and then to [fixed] or [refused]; it never moves on its own.
class LocationControlState {
  const LocationControlState._({
    required this.stage,
    this.found,
    this.failure,
    this.detail,
  });

  const LocationControlState.idle() : this._(stage: LocationStage.idle);

  const LocationControlState.reading() : this._(stage: LocationStage.reading);

  const LocationControlState.fixed(LocationFound found)
    : this._(stage: LocationStage.fixed, found: found);

  const LocationControlState.refused(LocationFailure failure, {String? detail})
    : this._(stage: LocationStage.refused, failure: failure, detail: detail);

  final LocationStage stage;
  final LocationFound? found;
  final LocationFailure? failure;
  final String? detail;

  bool get isReading => stage == LocationStage.reading;
}

/// The one control that asks the device where it is, and the line that says
/// what happened.
///
/// Nothing here pretends: while the read is running the button is disabled, a
/// refusal says which refusal it was, and the two refusals only the settings can
/// undo get the button that opens those settings.
class LocationControl extends StatelessWidget {
  const LocationControl({
    super.key,
    required this.state,
    required this.onUseLocation,
    required this.onOpenAppSettings,
    required this.onOpenLocationSettings,
  });

  final LocationControlState state;
  final VoidCallback onUseLocation;
  final VoidCallback onOpenAppSettings;
  final VoidCallback onOpenLocationSettings;

  String _note(AppStrings strings) {
    switch (state.stage) {
      case LocationStage.idle:
        return strings.t(L.locationIdleNote);
      case LocationStage.reading:
        return strings.t(L.locationReading);
      case LocationStage.fixed:
        final found = state.found;
        if (found == null) return strings.t(L.locationIdleNote);
        final place = found.nameKnown
            ? found.cityName!.trim()
            : strings.t(L.locationUnknownName);
        return '${strings.t(L.locationFixedNote)} · $place';
      case LocationStage.refused:
        switch (state.failure) {
          case LocationFailure.deniedForever:
            return strings.t(L.locationDeniedForeverNote);
          case LocationFailure.servicesDisabled:
            return strings.t(L.locationServicesOffNote);
          case LocationFailure.denied:
            return strings.t(L.locationDeniedNote);
          case LocationFailure.noAnswer:
            return strings.t(L.locationNoAnswerNote);
          case LocationFailure.readFailed:
          case null:
            return strings.t(L.locationFailedNote);
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final theme = Theme.of(context);
    final reading = state.isReading;
    final refused = state.stage == LocationStage.refused;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OutlinedButton.icon(
          onPressed: reading ? null : onUseLocation,
          icon: reading
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.my_location, size: 18),
          label: Text(
            reading ? strings.t(L.locationReading) : strings.t(L.useMyLocation),
          ),
        ),
        const SizedBox(height: Space.s),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              state.stage == LocationStage.fixed
                  ? Icons.check_circle_outline
                  : refused
                  ? Icons.info_outline
                  : Icons.explore_outlined,
              size: 14,
              color: refused
                  ? theme.colorScheme.error
                  : theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(width: Space.xs),
            Expanded(
              child: Text(
                _note(strings),
                style: theme.textTheme.bodySmall?.copyWith(
                  fontSize: 11,
                  color: refused
                      ? theme.colorScheme.error
                      : theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
        if (state.failure == LocationFailure.deniedForever ||
            state.failure == LocationFailure.noAnswer)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: onOpenAppSettings,
              icon: const Icon(Icons.settings_outlined, size: 16),
              label: Text(strings.t(L.openAppSettings)),
            ),
          ),
        if (state.failure == LocationFailure.servicesDisabled)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: onOpenLocationSettings,
              icon: const Icon(Icons.location_on_outlined, size: 16),
              label: Text(strings.t(L.openLocationSettings)),
            ),
          ),
      ],
    );
  }
}
