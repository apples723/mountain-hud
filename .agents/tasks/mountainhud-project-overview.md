# MountainHUD project overview

## Summary answer

MountainHUD is a small, personal Garmin Connect IQ watch application that repurposes a Garmin vívoactive 3 or vívoactive 3 Music as a 240×240 automotive auxiliary display. Its main dashboard shows GPS course, GPS elevation, an Open-Meteo temperature estimate, and phone/GPS status. An optional second screen sends previous, next, play, and pause commands to Spotify through a separately hosted Python HTTPS bridge.

The Garmin app is intentionally self-contained for GPS and weather: it does not record workouts, routes, or persistent data, and it does not require the Spotify component. Weather and Spotify web requests depend on the paired phone, Garmin Connect, and internet access. Spotify control additionally depends on Spotify Premium, an active playback device, a private bridge deployment, and compile-time bridge settings in the watch app.

**Verified:** The manifest targets only `vivoactive3` and `vivoactive3m`, declares a Connect IQ `watch-app`, requires API 3.1.0, and requests only Positioning and Communications permissions (`manifest.xml`).

**Reasonable inference:** The intended physical use is a watch mounted or placed in a vehicle as a glanceable display. The code cannot establish that the vehicle is safely parked; its “parked” check is only a low-speed GPS gate, as both the source and README warn.

## Evidence and component responsibilities

### Garmin application structure

- `manifest.xml` defines application ID `e8e7e1361c934422a9266c307fb6c257`, entry class `MountainHudApp`, the two supported vívoactive 3 products, English-only resources, and Positioning/Communications permissions. There is no FIT permission.
- `monkey.jungle` points the Connect IQ compiler at `manifest.xml`, `source/`, and `resources/`. There are no additional source or resource variants.
- `source/MountainHudApp.mc` contains `MountainHudApp.getInitialView()`, which creates one `MountainHudView` and one `MountainHudDelegate`. The delegate maps select, next-page, previous-page, tap, and back events to that view.
- `source/Config.mc` is compile-time configuration. Weather is enabled by default; successful weather refreshes are configured for 900 seconds and retries for 60 seconds. `MUSIC_URL` and `MUSIC_TOKEN` are empty by default, so Spotify controls are disabled in an unmodified build.
- `source/MountainHudView.mc` contains almost all runtime behavior: location lifecycle, the one-second timer, weather requests, in-memory state, imperative drawing, theme/page transitions, touch hit areas, the motion gate, and music requests.
- `resources/strings/strings.xml` supplies only the application name. `resources/drawables/drawables.xml` registers `resources/drawables/launcher_icon.png`, a simple mountain launcher icon. The screens do not use XML layouts; `MountainHudView.drawDash()` and `drawMusic()` draw fixed coordinates for a 240×240 display.
- `build.sh` validates the target as `vivoactive3` or `vivoactive3m`, requires `GARMIN_KEY`, invokes `monkeyc` with `monkey.jungle`, and writes `bin/MountainHUD-<target>.prg`. `MONKEYC` can override the compiler executable.

### User-facing behavior and data flow

1. When the view appears, `MountainHudView.onShow()` enables continuous location events and starts a one-second repeating timer. `onHide()` stops both, so the app does not continue collecting GPS while hidden.
2. `onPosition()` accepts a fix at or above Garmin's poor-quality threshold. A fix is considered fresh for eight seconds. It records coordinates and speed, accepts altitude only for a usable-quality fix, and exposes course only at speeds of at least 2.0 m/s. Course is converted from radians to degrees and then to one of 16 compass labels.
3. `drawDash()` displays course/cardinal direction, elevation converted from meters to feet, rounded Fahrenheit temperature, weather cache state, GPS quality, and phone connection state. A fresh fix without usable course reads `STATIONARY` or `NO COURSE`; an old fix reads `ACQUIRING`/`NO FIX`.
4. `tick()` requests Open-Meteo data when weather is enabled, the phone reports connected, coordinates are present, the GPS fix is fresh, no request is pending, and the retry/refresh interval allows it. `requestWeather()` rounds latitude and longitude to four decimal places and requests current `temperature_2m` in Fahrenheit from `https://api.open-meteo.com/v1/forecast` through Connect IQ communications. The result and timestamps remain only in memory.
5. Tapping the top of the dashboard changes the black/white day/night palette. Tapping the lower area, selecting, or changing pages opens music controls only when the bridge is configured and `parked()` is true; otherwise the action changes the theme.
6. `parked()` requires a fresh GPS fix, a non-null speed, and speed below 0.5 m/s. The music screen presents four fixed touch regions for previous, next, play, and pause. The one-second timer returns to the dashboard as soon as this gate is no longer true, including when GPS becomes stale or unavailable. Back also returns to the dashboard.
7. `sendMusic()` requires the same motion gate, a configured bridge, a connected phone, no pending command, and at least two seconds since the last command. It sends an authenticated POST to `<MUSIC_URL>/v1/music/<command>` and displays either `COMMAND SENT` or the returned HTTP code.

No route, weather, theme, page, or music state is persisted. Restarting the app starts with the dark dashboard and empty GPS/weather state (`source/MountainHudView.mc`, class fields and lifecycle methods).

### Spotify bridge and authentication

- `spotify-bridge/authorize.py` performs a one-time OAuth authorization-code flow on localhost. It uses the exact redirect URI `http://127.0.0.1:8888/callback`, generates and verifies a random state, requests only `user-modify-playback-state`, suppresses callback logging, waits up to 180 seconds, and writes only the refresh token to `TOKEN_FILE` with mode `0600`.
- `spotify-bridge/app.py` is a command-only WSGI service. `create_app()` requires `HUD_BRIDGE_TOKEN` to be at least 32 characters and compares the request's complete `Authorization: Bearer ...` value with `hmac.compare_digest()`.
- The bridge accepts only POST requests under `/v1/music/` and only the four named commands. It maps previous/next to Spotify POST calls and play/pause to Spotify PUT calls against `/v1/me/player/<action>`.
- The `Spotify` class reads the refresh token from disk, exchanges it using `SPOTIFY_CLIENT_ID` and `SPOTIFY_CLIENT_SECRET`, caches access tokens in memory until 60 seconds before expiry, atomically replaces a rotated refresh token, and retries once when Spotify explicitly rejects an access token with 401.
- The WSGI app serializes commands and rate-limits them to one per second in memory. Spotify success status 204 becomes bridge status 200 with `{"ok": true}`; Spotify 401/403/404/429 statuses are propagated with a small JSON error body, and network or malformed-token failures become 502.
- `.env.example` documents the four required values, but the code does not load `.env` files. They must be exported or supplied by a process manager. `.gitignore` excludes `.env`, `tokens.json`, private-key formats, virtual environments, and build output.
- `spotify-bridge/requirements.txt` contains only `gunicorn>=23,<25`. Authorization, the development server, HTTP calls, and tests otherwise use the Python standard library.

The end-to-end command path is therefore: watch touch → Connect IQ phone-backed HTTPS request with the static bridge bearer token → private WSGI bridge → OAuth access-token refresh if needed → Spotify Web API → status shown on the watch. The refresh token and Spotify client secret stay on the bridge host; the bridge token is compiled into the PRG (`source/Config.mc`, `MountainHudView.sendMusic()`, `spotify-bridge/app.py`).

## Build, run, and test procedures supported by the repository

### Garmin app

Repository documentation calls for Garmin Connect IQ SDK Manager, the relevant device profiles, VS Code with Garmin's Monkey C extension, Java prerequisites required by that toolchain, and a developer signing key stored outside the project (`README.md`, “Prerequisites”).

Supported workflows are:

- Simulator: open a `.mc` file in VS Code, choose **Run Without Debugging**, select one of the supported watches, and provide simulated GPS or a recorded FIT route.
- Device build: use **Monkey C: Build for Device**, selecting the exact watch and signing key.
- CLI build on macOS/Linux:

  ```bash
  export PATH="/absolute/path/to/connectiq-sdk/bin:$PATH"
  export GARMIN_KEY="developer_key.der"
  ./build.sh vivoactive3
  ./build.sh vivoactive3m
  ```

- Sideload: copy the signed PRG to the mounted watch's `GARMIN/APPS/` directory, eject it, and launch MountainHUD from the application list.

The README says the project was authored against public API documentation but was not compiled in its authoring environment. This workspace does contain generated files under `bin/`, including `bin/MountainHUD.prg`, but `bin/` is ignored and there is no Git metadata in this workspace. Those artifacts do not establish which source revision, SDK, device profile, or signing key produced them. No Garmin automated test suite exists in the repository.

### Spotify bridge

Use Python 3.10+ according to the README. For first-time authorization, export `SPOTIFY_CLIENT_ID`, `SPOTIFY_CLIENT_SECRET`, and an absolute `TOKEN_FILE`, then run `python3 authorize.py` from `spotify-bridge/`. The Spotify developer application must register the exact localhost redirect URI.

For local smoke testing, supply all required environment variables and run `python3 app.py`; it binds only to `127.0.0.1:8787` using the standard-library development server. For deployment, the documented command is:

```bash
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
gunicorn --workers 1 --threads 2 --bind 127.0.0.1:8787 'app:create_app()'
```

The README requires a trusted HTTPS reverse proxy in front of that localhost service and an endpoint reachable from the paired phone's network. It suggests Caddy but does not include deployable service-manager, DNS, firewall, or certificate configuration.

Bridge tests run with:

```bash
cd spotify-bridge && python3 -m unittest -v
```

During this read-only investigation, the equivalent no-bytecode command ran all six tests successfully. The tests cover missing bearer authentication, one accepted command, an unknown command, rate limiting, an upstream 403, and rejection of GET (`spotify-bridge/test_app.py`). They mock the `Spotify` object, so they do not test OAuth, token-file handling, real Spotify behavior, TLS, Gunicorn, or watch-to-phone networking.

## Conclusions, limitations, and recommendations

### Noteworthy limitations and operational dependencies

- **Hardware validation remains the largest unknown.** The README explicitly says compilation, font layout, weather proxy behavior, GPS behavior, and music UI still need confirmation on a real watch. Fixed pixel coordinates and device/API age make simulator and device checks important.
- **Weather can become permanently stuck pending.** After 90 seconds, `tick()` changes the label to `NET WAIT` but deliberately leaves `_weatherPending` true. If Connect IQ never invokes the callback, no later request can start, and hide/show does not reset that flag (`MountainHudView.tick()`, `requestWeather()`, and `onShow()`).
- **The motion gate is not a safety system.** GPS speed below 0.5 m/s can occur in unsafe situations, and the code does not know whether the vehicle is parked. The README correctly tells users to operate controls only when actually parked.
- **Weather is an estimate, not a sensor.** It reflects the rounded coordinate at request time, refreshes every 15 minutes after success, and may be cached or stale. It requires phone connectivity, Garmin Connect proxy behavior, Open-Meteo availability, and internet access.
- **Spotify has several external dependencies.** It needs Premium, developer-app authorization, an active Spotify playback device, phone internet, a reachable HTTPS bridge, valid server secrets, and a supervised one-worker deployment. Commands affect the account's currently active playback device, which might not be the car.
- **Bridge process state is local and ephemeral.** Rate limiting, access-token caching, and locking are in memory. Multiple worker processes would each have independent limits and caches; the README therefore specifies one worker.
- **Testing is narrow.** There are no Monkey C tests. Bridge tests do not exercise refresh-token rotation, 401 retry, malformed token files, network exceptions, concurrency, or deployment behavior.
- **Configuration requires rebuilding.** Weather enablement, bridge URL, and the watch-side bearer token are source constants rather than user settings.

### Security and privacy

- Weather sends rounded GPS latitude/longitude to Open-Meteo through Garmin's phone-backed communications path. Setting `WEATHER_ENABLED = false` before building is the only included opt-out.
- The watch's bridge bearer token is embedded in the PRG. Anyone who obtains and inspects the executable should be assumed able to recover it and issue playback commands. Rotation requires changing `MUSIC_TOKEN`, changing the server secret, rebuilding, and reinstalling the app.
- The Spotify client secret and refresh token correctly remain off the watch. The authorization callback binds to localhost, validates state, avoids logging the authorization code, and stores the refresh token with restrictive permissions.
- The bridge must not be exposed as plain HTTP. TLS, firewalling, secret injection, log hygiene, DNS, process supervision, updates, and backups are deployment responsibilities not implemented by this repository.
- The bridge has no nonce or replay protection beyond TLS, a static bearer token, serialization, and rate limiting. Its narrow four-command API limits impact, but the token should still be long, private, and rotated after exposure.

### Recommended next steps

1. Compile both targets with an installed Connect IQ SDK, run them in both device simulators, and then test a signed PRG on the actual watch. Record the SDK version and verify every manual scenario listed in the README, especially GPS loss, phone loss, stale weather, touch regions, fonts, charging behavior, and automatic exit from music controls.
2. Make weather recovery bounded. Preserve request serialization, but add a safe way to invalidate an abandoned request and permit a later retry, including after hide/show, without allowing an old callback to overwrite newer state.
3. Keep Spotify disabled until a production HTTPS endpoint and secret-management process exist. Use a dedicated hostname, one Gunicorn worker, process supervision, restricted firewall rules, no authorization-header logging, and a documented token-rotation procedure.
4. Expand bridge tests around token refresh and rotation, 401 retry, network/JSON/file failures, concurrent requests, and status mappings. Add the smallest feasible Monkey C test coverage, while retaining real-device tests for APIs and rendering that simulators cannot prove.
5. Reconcile build provenance after successful validation: document the exact SDK/device profile used and avoid distributing ambiguous files from ignored `bin/` output.
