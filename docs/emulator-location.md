# The emulator and the location proof

The prayer screen reads the device position once, when the user presses
«استخدم موقعي». `integration_test/location_proof_test.dart` photographs that
press answered five different ways by the operating system. This note records
what the emulator needs, because a run that looks like an app failure is
usually one of these three.

## 1. A fresh fix has to exist

The emulator has no GPS of its own and no network location provider. A position
is planted with the console command:

```
adb emu geo fix 31.3785 31.0409     # longitude first, then latitude: Al Mansurah
```

`geo fix` feeds the **GPS** provider only. A request for balanced accuracy goes
to the network provider, which a fresh emulator does not have, so the read never
answers even though a position was planted. That is why the app asks for high
accuracy: it is the provider the planted position reaches, and the Qibla
direction is drawn from the same point anyway.

The proof repeats the planted position every two seconds while the pass runs,
because the emulator only answers a read while it has a recent fix.

## 2. The permission survives the install

`flutter drive` installs its own debug build, and a **fresh** install drops every
permission back to "not asked". A grant made before the run is then gone, the app
opens the system dialog, and nothing answers it.

Installing the same debug build once before the pass makes drive's install an
update over the same signature, so `pm grant`, `pm revoke` and
`pm set-permission-flags ... user-fixed` all survive it:

```
flutter build apk --debug
adb install -r build/app/outputs/flutter-apk/app-debug.apk
```

## 3. A stopped app leaves a port behind

`flutter drive` reads the VM service line out of logcat. A line left behind by an
app instance an earlier step stopped sends it to a closed port, and it retries
for ever (one run held the emulator step open for over an hour). Clear the log
and stop the old instance first:

```
adb logcat -c
adb shell am force-stop com.joesph.joesph
```

## The five states

| state | how the device is set up | what the screen has to say |
| --- | --- | --- |
| `granted` | permission granted, position planted | the times, worked out from the device position |
| `deniedForever` | `pm revoke` + `pm set-permission-flags ... user-fixed` | the permission is blocked, and the app settings button |
| `denied` | `pm revoke`, the dialog is answered by `tools/ci/deny-location-dialog.sh` | the permission was refused, the manual city still applies |
| `servicesOff` | `settings put secure location_mode 0` | location is off for the whole device, and the location settings button |
| `noFix` | permission granted, `appops set ... ignore` | the read failed, within the cap, instead of waiting for ever |

Location is on in every state that needs it: `adb shell settings put secure
location_mode 3`.
