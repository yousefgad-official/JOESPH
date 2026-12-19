# The location proof in CI

The "use my location" control reads the device once and calculates the prayer
times from that reading. When the read never answers, the screen says so:
«مقدرتش أقرا موقعك. المواقيت على المدينة اللي اخترتها.» That is the app
behaving correctly.

The emulator in CI has no position of its own, so a proof that only expects a
reading fails for a reason that has nothing to do with the app. The fix belongs
on the emulator side, not in the app.

## Give the emulator a position before the proof runs

```sh
adb emu geo fix 31.3785 31.0409          # Al Mansurah, longitude first
adb shell settings put secure location_mode 3
```

Run both before the granted case, after the app is installed, so the first
`getCurrentPosition` call has something to answer with.

## Install before granting

`flutter drive` installs the app itself. A clean install resets every permission
to "not asked", which wipes a `pm grant` made a moment earlier and leaves the
system dialog waiting for an answer nobody gives. Install the same-signature
build first, so the drive run is an update and the grant survives.

## When the environment cannot provide a position

The proof asserts both branches instead of accepting anything:

- a reading arrived → the times are calculated from the device's position;
- no reading → the fallback sentence is on screen.

Both are real outcomes the user can meet. "Anything passes" is not.

## Never

`skip`, deleting the assertion, or `expect(true)`. A test that accepts every
outcome is not a test.
