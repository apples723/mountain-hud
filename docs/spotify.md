# Optional Spotify controls

You can skip this. GPS and weather work without it.

You can skip this entire section and still use GPS and weather. Native general-purpose Garmin music widget functionality is not exposed inside a regular Connect IQ watch app. This integration is specifically for Spotify, and targets the currently active Spotify playback device, which may not be your car if music is playing elsewhere.

Requirements: Python 3.10+, Spotify Premium, access to Spotify's developer dashboard and an app that is authorized to control your account. Spotify developer mode access restrictions may apply. Use a personal app and follow Spotify's terms.

## Authorize on your Mac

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

## Deploy the bridge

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

### Docker Compose alternative
From `spotify-bridge/` on the Docker host, supply `SPOTIFY_CLIENT_ID`, `SPOTIFY_CLIENT_SECRET`, and `HUD_BRIDGE_TOKEN` through the shell environment or a private `.env` file (mode `0600`). Use a strong random bridge token of at least 32 characters. Credentials are not part of the image.

Compose stores the token at `spotify-bridge/data/tokens.json`. From `spotify-bridge/`, run `mkdir -p -m 700 data` and place your authorized `tokens.json` inside it before the first start. If you do not have a token yet, complete the authorization step above first. Keep the file mode `0600`. The volume maps `./data` to `/data` so the bridge can replace the file when Spotify rotates the token.

Start the service as the file owner so it can read and update the private token:

```bash
BRIDGE_UID="$(id -u)" BRIDGE_GID="$(id -g)" docker compose up --build -d
```

For plain `docker compose up -d` on later starts, set `BRIDGE_UID` and `BRIDGE_GID` once in `.env` to the numeric output of `id -u` and `id -g`. `docker compose down` leaves `data/` in place. The bridge publishes only `127.0.0.1:8787`; configure the host HTTPS proxy below for phone access.

### HTTPS proxy and playback check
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

Any Spotify 2xx response returns `{"ok": true}` from the bridge. If the bridge reports `unexpected spotify response`, `spotify_status` identifies the upstream HTTP status. The bridge sends commands to Spotify, refreshes access tokens automatically, and does not accept arbitrary API paths. Authentication failures and Spotify's 403/404/429 responses appear as error codes on the watch. A 404 can indicate an inactive Spotify playback device; 403 may indicate missing permission, Premium, or app access.

## Enable on the Garmin

Edit source/Config.mc:

```monkeyc
const MUSIC_URL = "https://hud.example.com";
const MUSIC_TOKEN = "your-long-random-bridge-token";
```

Rebuild and sideload. Use music controls only when safely parked. The dashboard returns when you begin moving. Music controls are not a native Bluetooth media remote; they require the phone internet connection, the bridge, and Spotify's API. There is no automatic generic Apple Music control.

[Back to README](../README.md)
