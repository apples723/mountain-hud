# Technology

## Stack

- Garmin Connect IQ watch app written in Monkey C, requiring API 3.1.0.
- `monkey.jungle` maps `manifest.xml`, `source/`, and `resources/` into the build.
- Positioning supplies continuous GPS data. Communications uses Garmin's phone-backed HTTPS path for Open-Meteo and the optional Spotify bridge.
- The bridge is a Python 3.10+ standard-library WSGI application. Gunicorn is its only production dependency.
- Bridge tests use `unittest` and mock Spotify; Monkey C unit tests for `TripComputer` live in `test/` and are built with `test.jungle`.

## Build and test commands

Run Garmin commands from the repository root after installing the Connect IQ SDK and both relevant device profiles. Keep the signing key outside the repository.

```bash
export PATH="/absolute/path/to/connectiq-sdk/bin:$PATH"
export GARMIN_KEY="/absolute/path/to/developer_key.der"
./build.sh vivoactive3
./build.sh vivoactive3m
```

To read compiler memory use (keep the output name, since the data figure depends on the path length), and to list warnings:

```bash
monkeyc -f monkey.jungle -d vivoactive3 -y "$GARMIN_KEY" -o bin/MountainHUD-vivoactive3.prg --build-stats 0
monkeyc -f monkey.jungle -d vivoactive3 -y "$GARMIN_KEY" -o bin/MountainHUD-vivoactive3.prg -w
```

`build.sh` accepts only those two device IDs, allows `MONKEYC` to override the compiler executable, and writes `bin/MountainHUD-<target>.prg`. The VS Code alternatives are **Run Without Debugging** for a simulator and **Monkey C: Build for Device** for a signed physical-device build.

Compile the Monkey C unit tests, then run them in the simulator:

```bash
monkeyc -f "monkey.jungle;test.jungle" -d vivoactive3 -y "$GARMIN_KEY" -o bin/MountainHUD-vivoactive3-test.prg -t
connectiq &
monkeydo bin/MountainHUD-vivoactive3-test.prg vivoactive3 -t
```

Run the bridge tests from the repository root:

```bash
cd spotify-bridge && python3 -m unittest -v
```

The six tests cover bearer authentication, an accepted command, unknown commands, rate limiting, GET rejection, and propagation of an upstream 403. They do not call Spotify or test watch-to-phone networking, OAuth, TLS, or deployment.

For local bridge smoke testing, export all required environment variables and run `python3 app.py` inside `spotify-bridge/`. It binds to `127.0.0.1:8787` and is not a production server. The documented production process is:

```bash
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
gunicorn --workers 1 --threads 2 --bind 127.0.0.1:8787 'app:create_app()'
```

Use one worker because locking, rate limiting, and access-token caching are process-local. Put the service behind a trusted HTTPS reverse proxy reachable from the paired phone's network; never expose the plain HTTP backend publicly.

## Configuration and secrets

- Watch configuration is compile-time in `source/Config.mc`; changes require rebuilding and sideloading.
- `.env.example` documents `SPOTIFY_CLIENT_ID`, `SPOTIFY_CLIENT_SECRET`, `HUD_BRIDGE_TOKEN`, and `TOKEN_FILE`. The code does not load `.env`; export values or inject them through the process manager.
- `HUD_BRIDGE_TOKEN` must contain at least 32 characters. Use a strong random value.
- Keep `.env`, `tokens.json`, developer keys, Spotify secrets, and real tokens out of Git and logs. `.gitignore` excludes `developer_key`, `*.der`, `*.pem`, `.env`, and `tokens.json`. The root `developer_key` file was tracked before it was untracked; treat that key as exposed (see the [changelog](../../CHANGELOG.md)).
- Never read, print, copy, or commit `developer_key`, real `.env` files, token files, private keys, or authorization headers.
- `authorize.py` uses `http://127.0.0.1:8888/callback`, requests only `user-modify-playback-state`, and writes the refresh token to `TOKEN_FILE` with mode `0600`.

## Watch input and storage

Both target profiles map a face tap to Select before dispatching the raw tap. Keep `MountainHudDelegate.onSelect()` returning `false`: handling Select suppresses `onTap()` and loses the coordinates needed to switch trips and confirm or cancel a reset. Route coordinates to `MountainHudView.tap()` once. The saved-trip overlay is one `_overlay` state in the view, and its button rectangles are shared by drawing and hit tests. When changing input, run the [Trip Summary simulator check](../../docs/trip-summary-check.md) on both profiles using the face, not a direct call to the view.

Each `SavedTrip` instance owns a separate versioned dictionary (`trip_b` or `trip_c`) in `Application.Storage`. It stores `version`, `distance_m`, `active_s`, `climb_m`, and nullable `max_elevation_m`. Keep GPS anchors and the selected trip out of this record. A reset checkpoints only the selected saved trip immediately and leaves both other counters alone.

## Deployment and validation

A physical-device release is a signed PRG copied to `GARMIN/APPS/`. Build for the exact device ID and preserve the signing key across updates. An earlier build was sideloaded and launched on an original `vivoactive3`. The earlier A/B Trip Summary input checks passed on both simulators; that evidence does not establish physical `vivoactive3m` compatibility or end-to-end Spotify operation.

For Garmin changes, validate both target builds when the SDK and profiles are available, then exercise the relevant simulator and physical-device flows. Check GPS acquisition and loss, heading suppression below 2 m/s, elevation quality, phone disconnect/reconnect, weather caching and staleness, touch regions, themes, charging, and 240×240 readability.

For bridge changes, run the unit tests and test through the deployed HTTPS endpoint without logging secrets. End-to-end Spotify validation must include watch, phone-backed networking, TLS bridge, OAuth refresh, Premium account, active playback device, error responses, and automatic exit from the music screen when the motion gate closes.

Follow the existing direct style: small Monkey C classes (`TripComputer`, `WeatherRequest`, `CountyLookup`, `MusicControl`, `SavedTrip`) with the view handling input and drawing, one feature-specific class per phone request instead of a generic HTTP layer, compile-time constants in `HudConfig`, standard-library Python, JSON responses, narrow allowed command paths, and no unrelated dependencies or persistence.
