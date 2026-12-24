# MountainHUD for Garmin vívoactive 3

MountainHUD turns a vívoactive 3 (`vivoactive3`) or vívoactive 3 Music (`vivoactive3m`) into a 240×240 automotive display for GPS speed, course, elevation, and weather. It targets Connect IQ API 3.1 and does not record workouts.

**Trip controls:** From the dashboard, swipe down to Trip Summary. Tap the face to cycle through the current session (A) and two independently resettable saved trips (B and C). All three keep counting regardless of which one you view. See [Trips A, B, and C](docs/trips.md) for timing and reset controls, or the [changelog](CHANGELOG.md) for changes since v0.1.0.

## Features and design

- Live GPS speed in mph while the position fix is fresh; unavailable or stale speed is shown as `--`.
- Live GPS course over ground: 16 compass directions and degrees referenced to true north. Below 2 m/s (~4.5 mph) course is intentionally hidden; this is not a magnetic compass. GPS position fixes are aged out after eight seconds.
- Four additional data pages show GPS heading and status, filtered road grade/climbing, U.S. county and state, and a trip summary that shows Trip A, B, or C. The four position dots appear only on these added pages and do not include the dashboard or Spotify.
- GPS elevation in feet (only with a usable three-dimensional fix). Not a calibrated barometric altimeter.
- Estimated outdoor air temperature from Open-Meteo, through Garmin Connect's phone-backed HTTPS proxy. Refresh every 15 minutes after success, retry unsuccessful requests no faster than 60 seconds. Cached temperatures are identified as offline or stale. Temperature is not a live vehicle sensor and may differ substantially at elevation or after driving to a different area.
- Day/night color palettes; fixed round-screen layout.
- Optional previous, next, play and pause Spotify controls on a separate screen. Requires a configured HTTPS bridge and Spotify Premium. The app gates the screen on an apparently stationary vehicle, and exits it after movement or GPS loss; a stationary GPS speed does NOT establish that the car is safely parked. Use controls only when actually parked.
- No FIT permission or workout recordings. No GPS route logging and no stored coordinates or routes. Weather, dashboard, filtered climbing, and Trip A state remain in memory only and reset when the app process restarts. Trips B and C store only their running totals (see [Trips A, B, and C](docs/trips.md)).

## Documentation

- [Setup, build, and sideload](docs/setup.md): prerequisites, simulator and CLI builds, installing the PRG.
- [Dashboard and data pages](docs/usage.md): gestures, page cycle, and how heading, grade, climb, and trip values are computed.
- [Trips A, B, and C](docs/trips.md): switching, saved trip storage, timer, saving, and reset.
- [Spotify controls](docs/spotify.md): optional bridge authorization, deployment, and watch configuration.
- [Privacy and data](docs/privacy.md): what is stored and what leaves the watch.
- [Testing and limitations](docs/testing.md): verified status and known gaps. See also the [Trip Summary simulator check](docs/trip-summary-check.md).
- [Changelog](CHANGELOG.md)

## Reference

- Garmin SDK: https://developer.garmin.com/connect-iq/sdk/
- Setup: https://developer.garmin.com/connect-iq/connect-iq-basics/getting-started/
- Sideload: https://developer.garmin.com/connect-iq/connect-iq-basics/your-first-app/
- Devices: https://developer.garmin.com/connect-iq/compatible-devices/
- GPS: https://developer.garmin.com/connect-iq/api-docs/Toybox/Position/Info.html
- HTTPS: https://developer.garmin.com/connect-iq/articles/core-topics/HTTPS.html
- Weather data: https://open-meteo.com/en/docs
- Spotify control: https://developer.spotify.com/personal/documentation/web-api/tutorials/control-playback
- Spotify authorization: https://developer.spotify.com/personal/documentation/web-api/concepts/authorization-code-flow
