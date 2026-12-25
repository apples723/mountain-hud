# Repository structure

## Garmin application

- `manifest.xml`: Connect IQ application metadata, API floor, entry point, device products, language, and Positioning/Communications permissions. Change device support or permissions here.
- `monkey.jungle`: Compiler paths for the manifest, Monkey C source, and resources. It does not include `test/`.
- `test.jungle`: Overlay that adds `test/` to the source path. Use it only with `monkeyc -f "monkey.jungle;test.jungle" ... -t` for unit tests.
- `build.sh`: CLI build entry point. It validates `vivoactive3` and `vivoactive3m`, requires `GARMIN_KEY`, and writes signed PRGs under `bin/`.
- `source/MountainHudApp.mc`: Application entry class and input delegate. Put top-level view creation and button/tap routing here.
- `source/Config.mc`: Compile-time weather intervals, weather enablement, bridge URL, and bridge bearer token. Do not commit real token values.
- `source/MountainHudView.mc`: The single `WatchUi.View`. Owns the GPS subscription, the 1 s timer, page selection, coordinate-based tap regions, the selected trip, and all drawing. One `_overlay` state (closed, options, or reset confirmation) plus a `_holdArmedAt` swallow timestamp drive the saved-trip prompts, and the named `PAUSE_BUTTON`, `RESET_BUTTON`, and `CONFIRM_BUTTON` rectangles are used for both drawing and tap hit tests. It receives GPS samples, passes them to `TripComputer`, draws the dashboard and data pages, and owns the parked gate that decides when music commands may be sent. It makes no web requests itself.
- `source/TripComputer.mc`: Plain Monkey C logic with no WatchUi, Graphics or Position dependency. Holds Trip A, the 5 m distance anchors, altitude filtering, grade, ascent rate, and climb. The view feeds it `[lat, lon]`, speed, altitude, a usable-fix flag, and a timestamp, and it forwards shared anchors and vertical samples to both `SavedTrip` instances.
- `source/WeatherRequest.mc`: Open-Meteo temperature request. Owns the pending flag, 60 s retry and 900 s refresh rules, `NET WAIT` timeout, response parsing, and the weather status label. Does not draw.
- `source/CountyLookup.mc`: FCC county request. Owns the pending flag, 15 s minimum gap, 300 s / 50 m reuse, 500 m near-sample check, and response parsing. Does not draw.
- `source/MusicControl.mc`: Spotify bridge command request. Owns the pending flag, 2 s cooldown, status message, and the configured check. `send()` rejects unless the caller passes `parked` as true. Does not draw.
- `source/HudFormat.mc`: `HudFormat` module of pure text and number formatting helpers (`cardinal`, `roundInt`, `absValue`, `maxValue`, `groupedWhole`, `signedWhole`, `signedGrade`, `elapsedText`). `TripComputer` reuses `absValue` and `maxValue`.
- `source/Geo.mc`: `Geo.distanceMeters`, the haversine distance used by `TripComputer` and the county code.
- `test/TripComputerTest.mc`: Connect IQ `(:test)` unit tests for `TripComputer` and `SavedTrip` totals. Not part of release builds.
- `source/SavedTrip.mc`: Shared implementation for Trip B and Trip C persistence and accumulation (totals, active-time clock, 60 second checkpoint, reset). `TripComputer` owns GPS samples and feeds both instances distance and altitude.
- `resources/strings/strings.xml`: Application name resource.
- `resources/drawables/drawables.xml`: Drawable declarations.
- `resources/drawables/launcher_icon.png`: MountainHUD launcher icon.
- `bin/`: Ignored generated PRGs. Do not treat existing artifacts as evidence of source revision, SDK, target profile, or signing provenance.

The UI has no XML layouts or per-device resource variants. Both targets use imperative fixed coordinates for a 240×240 screen.

## Spotify bridge

- `spotify-bridge/app.py`: Command-only WSGI service, Spotify token refresh and command client, bearer authentication, serialization, rate limiting, and local development server. Put bridge API or Spotify command behavior here.
- `spotify-bridge/authorize.py`: One-time localhost OAuth authorization flow and refresh-token file creation. Put authorization-flow changes here.
- `spotify-bridge/test_app.py`: `unittest` coverage for WSGI request handling with a mocked Spotify client. Add bridge request-behavior tests here.
- `spotify-bridge/requirements.txt`: Production-only Gunicorn dependency.
- `spotify-bridge/.env.example`: Placeholder names for required environment configuration. Keep placeholders only; real values belong outside Git.

## Project documentation and local files

- [README](../../README.md): Overview, feature summary, and index of the documents below. Keep detail out of it.
- [Setup](../../docs/setup.md): Prerequisites, simulator and CLI builds, sideloading.
- [Dashboard and data pages](../../docs/usage.md): Gestures, page cycle, and metric rules.
- [Trips A, B, and C](../../docs/trips.md): Trip Summary switching, saved-trip storage, timers, saving, and reset.
- [Spotify controls](../../docs/spotify.md): Bridge authorization, deployment, and watch configuration.
- [Privacy and data](../../docs/privacy.md): Stored and transmitted data.
- [Testing and limitations](../../docs/testing.md): Verification status and known gaps.
- [Trip Summary simulator check](../../docs/trip-summary-check.md): Reproducible face-tap and reset checks, with results for each target.
- [Changelog](../../CHANGELOG.md): User-visible changes since the initial `v0.1.0` commit. Keep changes without a release version under `Unreleased`.
- `.kiro/steering/product.md`: Product purpose, behavior, constraints, and verified status.
- `.kiro/steering/tech.md`: Stack, commands, security rules, deployment assumptions, and validation expectations.
- `.kiro/steering/structure.md`: This file; use it to locate responsibilities before editing.
- `.agents/tasks/mountainhud-project-overview.md`: Detailed repository investigation and evidence summary. Recheck live source before relying on it after future changes.
- `.gitignore`: Exclusions for `bin/`, signing keys (`developer_key`, `*.der`, `*.pem`), Python environments/cache, `.env`, and `tokens.json`.

Keep Garmin behavior in `source/`, display assets and user-visible resource strings in `resources/`, bridge runtime and tests in `spotify-bridge/`, and user instructions in `docs/`, indexed from `README.md`. When behavior changes, update the matching `docs/` page and `CHANGELOG.md`. Do not add secrets or generated PRGs to documentation or source control.
