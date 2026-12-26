# Changelog

## Unreleased
- **Spotify commands:** The bridge now accepts all successful Spotify HTTP statuses instead of only 204 and reports the status for unexpected responses.
- **Spotify bridge:** Added a [Docker Compose deployment option](docs/spotify.md#docker-compose-alternative) for use behind the host HTTPS proxy.

- **Security:** The signing key file `developer_key` is no longer tracked, and `.gitignore` now excludes `developer_key`, `*.der`, `*.pem`, `.env`, and `tokens.json`. Untracking does not remove the file from Git history (it was added in `2e235a5`), so treat that key as exposed. Garmin expects updates to an app to be signed with the same key, so check the update implications for your install before rotating; this change does not rotate it.
- **Docs:** Headless SDK CLI build and memory-stats instructions, plus the recorded compile baseline in [testing](docs/testing.md).
- **Internal:** Trip A, grade, and climb logic moved from the view into `TripComputer`, with Connect IQ unit tests. Weather, county, and music phone requests moved into `WeatherRequest`, `CountyLookup`, and `MusicControl`. The saved-trip options and reset prompt now use one overlay state with shared button rectangles, and text formatting helpers moved to `HudFormat`. No intended behavior change, with one input edge case: holding or opening the menu while the reset confirmation is showing keeps the confirmation on screen and restarts its 10-second timer, as before. The next tap now acts on that visible confirmation (inside `TAP TO CONFIRM` resets, elsewhere cancels). Previously the tap went to the hidden options screen first, so it could pause or resume the trip, or leave the confirmation open. Input was not exercised in a simulator; rerun the [Trip Summary check](docs/trip-summary-check.md).
- **Trip C:** Tap Trip Summary to cycle A → B → C → A. A still tracks the current session, and B keeps its saved totals. C starts empty and works like B across app restarts. Hold B or C and confirm to reset only the selected counter. See the [trip guide](docs/trips.md).
- **Pause B and C:** Hold B or C to open an options screen with Pause/Resume and Reset. A paused trip stops counting time, distance, climb, and max elevation, and stays paused across restarts.

## v0.1.1 (2026-12-20)

- **Clock:** The main dashboard draws hour and minute hands across the whole screen like an analog clock, centered on the display and using the local time. The hands are gray and sit behind the text so the dashboard data stays readable.
- **Trip B:** Both trips now accumulate at the same time. Trip A starts over on app launch; Trip B saves distance, visible-session time, climb, and maximum elevation across launches. It stores no coordinates or route history. Road Grade shows climb for the selected trip.
- **Reset:** Hold the Trip B summary, release, then tap `TAP TO CONFIRM` to clear only B. An outside tap, Back, a page change, or a 10-second timeout cancels. The Trip B summary shows `TRIP B SAVE ERROR` if its totals cannot be saved.
- **Touch fix:** Tapping the Trip Summary face switches A/B once per tap. Previously the watch handled the tap as Select first, changing the theme or opening Spotify instead. Reset confirmation now receives the tap coordinates too. See the [simulator check](docs/trip-summary-check.md).

## v0.1.0 (2026-12-18)

The first recorded version is [commit `2e235a5`](https://github.com/apples723/mountain-hud/commit/2e235a580537e0acd70a35d6c8a3d7ca2ebe7c2d), titled `v0.1.0`. This baseline is a commit, not a tagged release. There is no `v1.0.0` tag.

- Dashboard for vívoactive 3 and vívoactive 3 Music with GPS speed, course, elevation, phone-backed Open-Meteo temperature, and day/night themes.
- GPS Heading, Road Grade, and a single in-memory trip summary with distance, elapsed time, average speed, and maximum elevation. Trip totals did not survive an app restart.
- Optional Spotify playback controls through a separate HTTPS bridge, gated on a fresh GPS fix and speed below 0.5 m/s.
