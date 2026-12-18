# Product

## Purpose

MountainHUD is a personal Garmin Connect IQ watch app that turns a 240×240 vívoactive 3-family watch into a glanceable automotive auxiliary display. It is informational only and does not replace vehicle instruments.

The manifest targets:

- Original vívoactive 3: `vivoactive3`
- vívoactive 3 Music: `vivoactive3m`

The app requests only Positioning and Communications permissions. It does not record workouts, log routes, or persist dashboard data.

## Core dashboard

The main screen shows:

- GPS speed in mph while the position fix is fresh, with a placeholder when speed is unavailable or stale
- GPS course as degrees and one of 16 compass directions while speed is at least 2 m/s
- GPS elevation in feet when a usable three-dimensional fix is available
- Estimated outdoor temperature from Open-Meteo through Garmin's phone-backed HTTPS path
- GPS and paired-phone connection status
- Day and night color themes

Weather is optional and enabled at compile time. It sends latitude and longitude rounded to four decimal places to Open-Meteo, refreshes after 15 minutes on success, and retries no faster than every 60 seconds. It is a model estimate, not a vehicle temperature sensor.

## Optional Spotify controls

A second screen can send previous, next, play, and pause commands through a separately deployed Python HTTPS bridge to Spotify. This feature is disabled by default because `MUSIC_URL` and `MUSIC_TOKEN` are empty. It requires a paired phone with internet access, a private bridge deployment, Spotify Premium, and an active Spotify playback device.

The app exposes controls only with a fresh GPS fix and speed below 0.5 m/s, and returns to the dashboard when that gate closes. Low GPS speed does not prove that a vehicle is safely parked. Users must operate controls only while actually parked.

## Safety and privacy

- Treat course, elevation, and weather as informational. Test mounting outside driver sightlines and airbag deployment areas.
- The app keeps GPS, weather, theme, page, and music state only in memory while it runs.
- Disable weather with `WEATHER_ENABLED = false` in `source/Config.mc` if coordinates must not be sent to Open-Meteo.
- Spotify receives commands but no location from the bridge.
- Keep Spotify client secrets and refresh tokens on the bridge host. Never put them in Monkey C or Git.
- The bridge bearer token is compiled into the PRG and may be recoverable. Rotate it after exposure.

## Verified status

The Garmin app has been successfully built, sideloaded, and launched on a physical original vívoactive 3 (`vivoactive3`). This confirms basic build and launch on that model only. Full dashboard behavior, vívoactive 3 Music (`vivoactive3m`) compatibility, and the end-to-end Spotify integration remain unconfirmed.
