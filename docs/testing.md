# Testing and limitations

Verification status and known gaps. The simulator procedure is in [Trip Summary check](trip-summary-check.md).

## Check Trip Summary screen presses in the simulator

Before Trip C was added, both target simulators passed A/B switching and the two-step Trip B reset: tapping outside the box kept the recorded distance; tapping inside cleared B and left A intact. The [simulator procedure and results](trip-summary-check.md) include the expanded A/B/C checks, which have not yet been run. This does not verify physical-watch gestures, restore after a restart, or save-error recovery.

## Check the County screen

On each target, swipe up from Road Grade to County (third dot), then up to Trip Summary. Reverse the gestures. With a connected phone and a simulated fix at `39.7392, -104.9903`, expect `Denver County` and `CO`. Move to a fix more than 500 m away: the old county should disappear before the next result. At `51.5074, -0.1278` (outside the U.S.), expect `Unavailable` after the request finishes.

Disconnect the phone: the county should read `Phone offline`, while coordinates, speed and watch time continue. Stop GPS updates for more than eight seconds: coordinates, speed and heading should become `--`, with time still visible. With fresh updates but speed below 2 m/s, only heading should be suppressed. Verify that long county names fit in both themes.

## Recorded build baseline

On 2026-12-25, the SDK 9.3.1 command-line compiler built the unmodified app (commit `0f29a66`) for both `vivoactive3` and `vivoactive3m`. The compiler reported foreground memory of 25,261 bytes (code 20,053, data 5,208) of 131,072 bytes, and a PRG size of 135,628 bytes. The build produced 20 warnings: 19 "Cannot determine if container access is using container type" in `MountainHudView.mc` and one launcher icon scaled from 40x33 to 40x40. The Python bridge tests (6) passed.

These builds used hand-written, compile-only device profiles, because the official profiles require a Garmin login. They check syntax, types and API symbols, but not real memory limits, fonts or firmware behavior.

The simulator could not run in that environment (glibc 2.38 and the GTK/WebKit libraries were missing, and there were no device simulator files). The Trip Summary A/B/C procedure, the County checks and `monkeydo` were therefore not run, and no runtime memory was measured.

## Footprint after the refactor

After the TripComputer, phone request, overlay and HudFormat refactor, the same SDK 9.3.1 compiler and compile-only profiles report foreground memory of 27,496 bytes (code 21,184, data 6,312) of 131,072 bytes for both targets, up 2,235 bytes from the baseline above, with a PRG size of 139,020 bytes. The default `-w` build reports 26 warnings, up from 20. All are the same "Cannot determine if container access is using container type" category plus the launcher icon, now also in `TripComputer.mc`, `Geo.mc`, `WeatherRequest.mc` and `CountyLookup.mc`. These are compiler figures, not runtime measurements.

## Unit tests

`test/TripComputerTest.mc` holds Connect IQ unit tests for `TripComputer` and `SavedTrip`. They assert totals only (distance, climb, maximum altitude, and one grade range), and use the storage keys `test_trip_b` and `test_trip_c`, so simulator data in `trip_b` and `trip_c` is not touched. Release builds use `monkey.jungle` alone and do not include them. Compile and run them with:

```bash
monkeyc -f "monkey.jungle;test.jungle" -d vivoactive3 -y "$GARMIN_KEY" -o bin/MountainHUD-vivoactive3-test.prg -t
connectiq &
monkeydo bin/MountainHUD-vivoactive3-test.prg vivoactive3 -t
```

The tests cover:

- Stationary jitter of about 1 m for 60 seconds adds no distance to Trip A, B or C.
- A GPS gap longer than 8 seconds is excluded. The segment across the gap is 200 m in 10 seconds at a reported 20 m/s, so only the elapsed-time rule rejects it.
- A 100 m jump in 1 second (above 75 m/s) is excluded. Its anchor speed matches the reported speed, so only the jump rule rejects it.
- Resetting B between two distance anchors drops the segment that crossed the reset while C keeps counting and matches Trip A.
- 1 m altitude noise on a flat road adds no climb to Trip A, B or C, and the maximum altitude stays within the noise.
- A steady 10% ascent adds climb within a wide range, Trip B and C climb equal Trip A climb, and the maximum altitude and grade fall in expected ranges.
- A single 50 m altitude spike is rejected by the altitude step filter, so the maximum stays at 1000 m.

The 3-sample stability gate and the exact 3 m climb threshold are not asserted individually. The ranges above are derived by hand from the code, not from a run.

On 2026-12-25 the tests compiled for both targets but were not executed, because the simulator could not run in that environment.

## Other checks

- A prior revision of the Garmin app was built successfully, sideloaded, and launched on a physical original vívoactive 3 (`vivoactive3`). The speed-display revision compiled successfully for both configured targets, and its dashboard footer was visually checked and confirmed readable. These prior results do not validate the added heading, grade, or trip pages, every dashboard behavior, physical vívoactive 3 Music (`vivoactive3m`) compatibility, or Spotify.
- The optional Spotify integration has not been tested end to end on the watch. Treat the watch controls, phone-backed request path, deployed bridge, OAuth flow, and real Spotify playback commands as unverified until tested together.
- Python bridge: run `cd spotify-bridge && python3 -m unittest -v` (standard library only). Tests mock Spotify, covering auth, allowed commands, rate limiting, HTTP method and error propagation. No real Spotify account was changed.
- Test GPS acquisition, moving heading, stationary heading suppression, GPS loss (e.g. tunnel), phone disconnect/reconnect, stale weather, theme changes, music command errors, and battery/charging before a permanent vehicle install. Verify layout readability by day and night.
- GPS readings and modeled temperatures are informational only. Do not use as a substitute for vehicle instruments. Mount clear of airbag deployment areas and driver sightlines; avoid direct sunlight/heat when parked.

[Back to README](../README.md)
