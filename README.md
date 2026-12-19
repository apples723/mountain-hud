# MountainHUD — Garmin vívoactive 3 automotive auxiliary display

A personal 240×240 Connect IQ device app targeting API 3.1 and both the original vívoactive 3 (`vivoactive3`) and vívoactive 3 Music (`vivoactive3m`). No AWS, mobile companion application, Garmin Store publication, or workout recording is necessary for the GPS/weather dashboard.

## Features and design

- Live GPS speed in mph while the position fix is fresh; unavailable or stale speed is shown as `--`.
- Live GPS course over ground: 16 compass directions and degrees referenced to true north. Below 2 m/s (~4.5 mph) course is intentionally hidden; this is not a magnetic compass. GPS position fixes are aged out after eight seconds.
- Three additional data pages show GPS heading and status, filtered road grade/climbing, and a trip summary that shows Trip A or Trip B. The three position dots appear only on these added pages and do not include the dashboard or Spotify.
- GPS elevation in feet (only with a usable three-dimensional fix). Not a calibrated barometric altimeter.
- Estimated outdoor air temperature from Open-Meteo, through Garmin Connect's phone-backed HTTPS proxy. Refresh every 15 minutes after success, retry unsuccessful requests no faster than 60 seconds. Cached temperatures are identified as offline or stale. Temperature is not a live vehicle sensor and may differ substantially at elevation or after driving to a different area.
- Day/night color palettes; fixed round-screen layout.
- Optional previous, next, play and pause Spotify controls on a separate screen. Requires a configured HTTPS bridge and Spotify Premium. The app gates the screen on an apparently stationary vehicle, and exits it after movement or GPS loss; a stationary GPS speed does NOT establish that the car is safely parked. Use controls only when actually parked.
- No FIT permission or workout recordings. No GPS route logging and no stored coordinates or routes. Weather, dashboard, filtered climbing, and Trip A state remain in memory only and reset when the app process restarts. The one exception is Trip B, which stores only its running totals (see Trip A and Trip B below).

## Prerequisites

1. Garmin vívoactive 3 or vívoactive 3 Music, updated to its latest available firmware; pair with Garmin Connect on iPhone/Android.
2. USB data-capable Garmin charging cable.
3. Install [Garmin Connect IQ SDK Manager](https://developer.garmin.com/connect-iq/sdk/). Sign in if required; download an SDK and the relevant device profile(s). Select the installed SDK as active.
4. Install VS Code and [Garmin's Monkey C extension](https://marketplace.visualstudio.com/items?itemName=garmin.monkey-c). Follow SDK Manager / extension instructions for any Java prerequisites.
5. In VS Code, open this MountainHUD folder (the one containing monkey.jungle). Command Palette > **Monkey C: Generate a Developer Key**. Keep the generated key outside the project, back it up and set the extension's Developer Key Path if necessary. Sign future builds with the same key.

## Build and simulate

Open a .mc file, choose Run > Run Without Debugging (Cmd+F5 on Mac, Ctrl+F5 elsewhere), and choose the target watch. Use simulated GPS locations or a recorded FIT route in the simulator's simulation menus. If the extension asks for SDK/device downloads, install them in SDK Manager and retry.

Use **Monkey C: Build for Device** for a physical watch. Choose your exact watch model and an output directory; the extension produces a signed .prg.

CLI alternative (macOS/Linux, after installing SDK and device profiles):

```bash
export PATH="/absolute/path/to/connectiq-sdk/bin:$PATH"
export GARMIN_KEY="developer_key.der"
./build.sh vivoactive3
# For the Music model:
./build.sh vivoactive3m
```

Use the actual SDK path configured in SDK Manager. On Windows, the VS Code procedure is easiest, or use the SDK's monkeyc command directly with the same options from build.sh.

## Sideload to the device

1. Connect the watch to your computer; stop any active workouts.
2. Open the mounted Garmin device in Finder / File Explorer. If the device is using MTP and Finder cannot browse it, use a compatible MTP file-transfer utility or Windows. You may need to quit Garmin Express if it holds the connection.
3. Copy the built PRG into the watch's `GARMIN/APPS/` directory. Do not copy source files or the developer key.
4. Safely eject/disconnect. Press the watch's physical key and find MountainHUD in the application list. Select it and allow GPS to acquire outdoors.
5. To update, exit the app, reconnect USB and replace the previous PRG with an updated build for the same device/application ID. Do not leave multiple builds with the same app ID.
6. To uninstall, exit the app and remove the corresponding sideloaded PRG from the device (or use the device/app management interface if it lists the app).

## Dashboard usage

- Launch and wait for a GPS fix. Heading appears only while the fix is no more than eight seconds old, speed is at least 2 m/s (~4.5 mph), and GPS course is available.
- Swipe up on the face to cycle dashboard → GPS heading → road grade → trip summary → dashboard. Swipe down to move backward. The three dots represent only the GPS heading, road grade, and trip summary pages.
- Tap the top of the dashboard to change the day/night theme. Tapping the middle does nothing.
- Tap the bottom of the dashboard, or anywhere on GPS heading or road grade, to open Spotify when its bridge is configured and the motion gate is open. Otherwise the tap changes the theme.
- Spotify is outside the data-page cycle. Back, a page gesture, or its existing top/bottom exit regions return to the dashboard. It also returns automatically if the fresh-fix, below-0.5-m/s motion gate closes.
- A connected iPhone with internet and Garmin Connect enables weather requests. Displayed weather is a model estimate from the coordinate sampled at the time of the request, not a thermometer reading.
- Leaving the app disables its continuous GPS and timer. Trip A values remain only while the app process remains alive, coordinate and elevation continuity restart on return, and Trip A elapsed time continues. Trip B stops its clock when the app is hidden or stopped and saves its totals. The watch screen is memory-in-pixel; test its backlight settings for evening use and test continuous operation while charging before mounting. Some Garmin device/USB combinations enter charging/transfer modes; this project can't override firmware behavior.

### Added-page metrics

- **GPS heading:** shows the same GPS course-over-ground rule as the dashboard. A stale fix shows `ACQUIRING`, movement below 2 m/s shows `STATIONARY`, and unavailable course shows `NO COURSE`; old angles are not retained as live values.
- **Road grade and ascent rate:** use only fresh, usable GPS samples and an altitude exponential moving average that must receive three accepted samples. Grade is calculated after at least 30 m of accepted horizontal travel and five seconds. Elevation changes smaller than 1.5 m in that window count as level. Windows beyond ±30% grade or ±3,000 ft/min are rejected, and accepted outputs are smoothed, so the display intentionally lags and shows placeholders when data or travel is insufficient.
- **Trip climb:** never decreases. It adds a filtered rise only after at least 3 m of rise over at least 30 m of accepted travel, and rebases after a fall meeting the same thresholds. This hysteresis prevents small elevation jitter from becoming climb.
- **Trip summary:** shows either Trip A or Trip B (see below). Trip A starts at the first usable GPS fix. Distance uses 5 m anchors and accepts only plausible fresh-fix movement; samples separated by more than eight seconds or implying more than 75 m/s break continuity without adding a connecting segment. Elapsed time includes stops, average speed is accepted distance divided by all elapsed time, and maximum elevation uses stable filtered altitude. Trip A values are memory-only and reset when the app process restarts.

### Trip A and Trip B

The Trip Summary page shows one trip at a time, labeled `TRIP A DISTANCE` or `TRIP B DISTANCE`. The app opens on Trip A each launch. The selection is not saved.

- **Switch trips:** tap the Trip Summary face once to switch trips. The title changes between `TRIP A DISTANCE` and `TRIP B DISTANCE`; the theme stays the same. The side button is not the trip switch.
- **Road grade page:** the climb column is labeled `TRIP A CLIMB` or `TRIP B CLIMB` and follows the trip selected on the Trip Summary page. Road grade and ascent rate are not affected.
- **Trip A:** memory-only, as described above. It has no reset control and starts over when the app process restarts.
- **Trip B:** uses the same distance, climb, and maximum elevation rules as Trip A, but its totals survive app restarts. Only these aggregates are stored (in Connect IQ `Application.Storage`, key `trip_b`): a format version, distance, active seconds, climb, and maximum elevation (empty until known). No coordinates, routes, or per-sample data are stored. A stored record that fails validation is ignored.
- **Trip B timer:** counts only while the app is visible, and starts at the first usable GPS fix after the app is shown. Unlike Trip A, it does not count time while the app is hidden. Distance is not credited across a gap or restart.
- **Saving:** Trip B checkpoints about every 60 seconds while the app runs, and again when the app is hidden or stopped. If a save fails, the selected Trip B summary replaces the `MAX ELEV` line with `TRIP B SAVE ERROR`, and the app retries at the next checkpoint. The warning clears after a successful save.
- **Reset Trip B:** touch and hold the Trip B summary (or press Menu) to open the `RESET TRIP B?` confirmation, then tap inside the `TAP TO CONFIRM` box to zero Trip B. Back, changing page, tapping outside the box, or waiting 10 seconds cancels without resetting. Holding on Trip A does nothing. If no fresh usable GPS fix is available at reset, the Trip B timer waits for the next fix.

## Privacy and data

Trip B stores only totals on the watch, never coordinates or routes. Weather requests send GPS latitude/longitude (rounded to four decimals) to Open-Meteo via the Garmin Connect phone proxy. Set `WEATHER_ENABLED = false` in source/Config.mc before building if you do not want this. There is no weather API key for the documented noncommercial endpoint; see Open-Meteo's terms and attribution requirements. Spotify bridge receives a command only, not location. It holds a Spotify OAuth refresh token on your server, not on the device. The device PRG includes the limited bridge bearer token, which should be treated as recoverable by anyone with access to the executable. Rotate it if exposed. Never put your Spotify client secret into Monkey C or commit tokens to Git.

## Optional Spotify controls

You can skip this entire section and still use GPS and weather. Native general-purpose Garmin music widget functionality is not exposed inside a regular Connect IQ watch app. This integration is specifically for Spotify, and targets the currently active Spotify playback device, which may not be your car if music is playing elsewhere.

Requirements: Python 3.10+, Spotify Premium, access to Spotify's developer dashboard and an app that is authorized to control your account. Spotify developer mode access restrictions may apply. Use a personal app and follow Spotify's terms.

### Authorize on your Mac

1. In [Spotify Developer Dashboard](https://developer.spotify.com/dashboard), create or reuse your personal app. Register this exact redirect URI: `http://127.0.0.1:8888/callback`.
2. From the project's spotify-bridge folder, set environment variables in a private shell; the client ID and secret come from Spotify. Avoid placing secrets in shell history (use the shell's read command / secret manager instead).

```bash
cd spotify-bridge
export SPOTIFY_CLIENT_ID="your-client-id"
read -s SPOTIFY_CLIENT_SECRET; export SPOTIFY_CLIENT_SECRET
export TOKEN_FILE="$PWD/tokens.json"
python3 authorize.py
```

The script opens the authorization page, verifies the callback's random state, requests only `user-modify-playback-state`, and stores the refresh token in a private tokens.json file. Start a track on Spotify on your iPhone before trying controls.

### Deploy the bridge

The included bridge needs no AWS; use an existing trusted server (e.g. a homelab VM). For local tests, `python3 app.py` runs a development server bound to localhost. For persistent deployment on Linux, use a production WSGI server (one worker because rate limiting and token refresh are in memory), behind a TLS reverse proxy.

Securely transfer tokens.json and the server files to the host. On that host, set the same SPOTIFY_CLIENT_ID and SPOTIFY_CLIENT_SECRET, set TOKEN_FILE to its absolute path, and set HUD_BRIDGE_TOKEN to a strong random secret:

```bash
python3 -c 'import secrets; print(secrets.token_urlsafe(48))'
# Save that generated value as HUD_BRIDGE_TOKEN via your secret manager.
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
gunicorn --workers 1 --threads 2 --bind 127.0.0.1:8787 'app:create_app()'
```

Example Caddy configuration (only if Caddy runs on that same host; otherwise use a private reachable upstream with firewall restrictions):

```caddyfile
hud.example.com {
    reverse_proxy 127.0.0.1:8787
}
```

Configure your existing Caddy/DNS/firewall to provide a trusted HTTPS endpoint reachable by the phone's network, whether via a securely configured public reverse proxy or your VPN. Do not expose the plain HTTP backend publicly. Use a dedicated hostname and do not log Authorization headers. Configure process supervision and secret storage for production.

Test from the phone-accessible network with Spotify playing and the car parked:

```bash
curl -X POST https://hud.example.com/v1/music/pause \
  -H "Authorization: Bearer ${HUD_BRIDGE_TOKEN}"
```

Expected response: `{"ok": true}`. The bridge sends commands to Spotify, refreshes access tokens automatically, and does not accept arbitrary API paths. Authentication failures and Spotify's 403/404/429 responses appear as error codes on the watch. A 404 can indicate an inactive Spotify playback device; 403 may indicate missing permission, Premium, or app access.

### Enable on the Garmin

Edit source/Config.mc:

```monkeyc
const MUSIC_URL = "https://hud.example.com";
const MUSIC_TOKEN = "your-long-random-bridge-token";
```

Rebuild and sideload. Use music controls only when safely parked. The dashboard returns when you begin moving. Music controls are not a native Bluetooth media remote; they require the phone internet connection, the bridge, and Spotify's API. There is no automatic generic Apple Music control.

## Testing and limitations

### Check Trip Summary screen presses in the simulator

Run the app as described under **Build and simulate**, once per watch model. Leave Spotify unconfigured. Use disposable simulator trip data: the confirmation step clears Trip B.

1. Drag **down** on the dashboard face. Check for `TRIP A DISTANCE`. Click the center of the **face** once: the title should change to `TRIP B DISTANCE` without changing the theme or leaving the page. Click again for A, then again for B.
2. In **Settings > Set GPS Quality**, select **Usable**. Open **Simulation > Activity Data**, select **Data Simulation** and press the play triangle. Let distance accumulate (about a minute), then pause playback, close the dialog and wait 10 seconds for the fix to go stale. Note the nonzero Trip B distance.
3. Hold the center of the face for about a second and release. `RESET TRIP B?` should remain on screen. Within 10 seconds, click **above** the confirmation box. Check that B is still selected and its distance is unchanged.
4. Hold and release again, then click **inside** `TAP TO CONFIRM`. B should now show `--` for distance with no fresh fix. Click once more: A should still show its accumulated distance. Drag **up** to return to the dashboard.

Both device profiles map a face tap to `onSelect` and a hold to `onMenu`. Garmin's [BehaviorDelegate documentation](https://developer.garmin.com/connect-iq/api-docs/Toybox/WatchUi/BehaviorDelegate.html) explains that returning `true` suppresses the corresponding raw input. Previously `onSelect` changed the theme or opened Spotify before `onTap` could see the coordinates. It now returns `false` so `onTap` handles the press once.

The SDK 9.3.1 builds passed this check in the SDK 9.3.0 simulator for both `vivoactive3` (API 3.1.6) and `vivoactive3m` (API 3.2.0). The outside tap preserved 0.3 mi and 0.4 mi respectively; the inside tap cleared B without clearing A. The simulated side button did not change the selected trip or theme. These checks did not test either physical watch, restoring Trip B after a restart, recovery from a save error, or live Spotify controls.

### Other checks

- A prior revision of the Garmin app was built successfully, sideloaded, and launched on a physical original vívoactive 3 (`vivoactive3`). The speed-display revision compiled successfully for both configured targets, and its dashboard footer was visually checked and confirmed readable. These prior results do not validate the added heading, grade, or trip pages, every dashboard behavior, physical vívoactive 3 Music (`vivoactive3m`) compatibility, or Spotify.
- The optional Spotify integration has not been tested end to end on the watch. Treat the watch controls, phone-backed request path, deployed bridge, OAuth flow, and real Spotify playback commands as unverified until tested together.
- Python bridge: run `cd spotify-bridge && python3 -m unittest -v` (standard library only). Tests mock Spotify, covering auth, allowed commands, rate limiting, HTTP method and error propagation. No real Spotify account was changed.
- Test GPS acquisition, moving heading, stationary heading suppression, GPS loss (e.g. tunnel), phone disconnect/reconnect, stale weather, theme changes, music command errors, and battery/charging before a permanent vehicle install. Verify layout readability by day and night.
- GPS readings and modeled temperatures are informational only. Do not use as a substitute for vehicle instruments. Mount clear of airbag deployment areas and driver sightlines; avoid direct sunlight/heat when parked.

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
