# Product

## Purpose

MountainHUD is a personal Garmin Connect IQ watch app that turns a 240×240 vívoactive 3-family watch into a glanceable automotive auxiliary display. It is informational only and does not replace vehicle instruments.

The manifest targets:

- Original vívoactive 3: `vivoactive3`
- vívoactive 3 Music: `vivoactive3m`

The app requests only Positioning and Communications permissions. It does not record workouts, log routes, or store coordinates. The only data it persists is the running totals for Trips B and C (distance, active seconds, climb, and maximum elevation) in `Application.Storage` under `trip_b` and `trip_c`, respectively.

## Core dashboard

The main screen shows:

- GPS speed in mph while the position fix is fresh, with a placeholder when speed is unavailable or stale
- GPS course as degrees and one of 16 compass directions while speed is at least 2 m/s
- GPS elevation in feet when a usable three-dimensional fix is available
- Estimated outdoor temperature from Open-Meteo through Garmin's phone-backed HTTPS path
- GPS and paired-phone connection status
- Day and night color themes

Weather is optional and enabled at compile time. It sends latitude and longitude rounded to four decimal places to Open-Meteo, refreshes after 15 minutes on success, and retries no faster than every 60 seconds. It is a model estimate, not a vehicle temperature sensor.

## Trip summary

Swipe up through Dashboard, GPS Heading, Road Grade, and Trip Summary; swipe down to go backward. From the dashboard, one downward swipe reaches Trip Summary. All three trips accumulate regardless of which one is visible. Trip A is selected at launch and has no reset control.

One face tap on Trip Summary cycles A → B → C → A without changing the theme or opening Spotify. The side button is not the trip switch. Hold the B or C summary (Menu behavior) and release. The prompt names the selected trip. Only a separate tap inside `TAP TO CONFIRM` clears that trip. Back, a page change, an outside tap, or 10 seconds cancels. Each saved trip’s clock runs only while the app is visible after the first usable fix. A failed save shows `TRIP B SAVE ERROR` or `TRIP C SAVE ERROR` on the affected trip’s summary. The Road Grade page climb column follows the selected trip.

## Optional Spotify controls

A second screen can send previous, next, play, and pause commands through a separately deployed Python HTTPS bridge to Spotify. This feature is disabled by default because `MUSIC_URL` and `MUSIC_TOKEN` are empty. It requires a paired phone with internet access, a private bridge deployment, Spotify Premium, and an active Spotify playback device.

The app exposes controls only with a fresh GPS fix and speed below 0.5 m/s, and returns to the dashboard when that gate closes. Low GPS speed does not prove that a vehicle is safely parked. Users must operate controls only while actually parked.

## Safety and privacy

- Treat course, elevation, and weather as informational. Test mounting outside driver sightlines and airbag deployment areas.
- The app keeps GPS, weather, theme, page, music, and Trip A state only in memory while it runs. Trips B and C each save their totals about every 60 seconds and when the app is hidden or stopped, and restore them on launch. No coordinates, routes, or samples are stored.
- Disable weather with `WEATHER_ENABLED = false` in `source/Config.mc` if coordinates must not be sent to Open-Meteo.
- Spotify receives commands but no location from the bridge.
- Keep Spotify client secrets and refresh tokens on the bridge host. Never put them in Monkey C or Git.
- The bridge bearer token is compiled into the PRG and may be recoverable. Rotate it after exposure.

## Verified status

An earlier build launched on a physical original vívoactive 3 (`vivoactive3`). SDK 9.3.1 builds of the Trip Summary fix passed the [face-tap and reset check](../../docs/trip-summary-check.md) on both target profiles in the SDK 9.3.0 simulator. Cancel preserved nonzero distance; confirm cleared only Trip B. The user also confirmed that screen presses work, without specifying a device model. Trip C input and reset, saved-trip restore across restarts, full dashboard behavior, physical vívoactive 3 Music compatibility, and end-to-end Spotify remain unconfirmed.
