"""Single-user, command-only Spotify WSGI bridge. Deploy behind HTTPS."""
import base64
import hmac
import json
import os
import threading
import time
from pathlib import Path
from urllib.error import HTTPError, URLError
from urllib.parse import urlencode
from urllib.request import Request, urlopen
from wsgiref.simple_server import make_server

COMMANDS = {"previous": "POST", "next": "POST", "play": "PUT", "pause": "PUT"}
STATUSES = {200:"OK", 401:"Unauthorized", 403:"Forbidden", 404:"Not Found",
            405:"Method Not Allowed", 429:"Too Many Requests", 502:"Bad Gateway"}

def token_request(client, secret, params):
    encoded = base64.b64encode((client + ":" + secret).encode()).decode()
    req = Request("https://accounts.spotify.com/api/token",
        data=urlencode(params).encode(), headers={
            "Authorization": "Basic " + encoded,
            "Content-Type": "application/x-www-form-urlencoded"}, method="POST")
    with urlopen(req, timeout=10) as response:
        return json.load(response)

class Spotify:
    def __init__(self, client_id, client_secret, token_file):
        self.client_id = client_id
        self.client_secret = client_secret
        self.token_file = Path(token_file)
        self.access_token = None
        self.expires_at = 0
        self.lock = threading.Lock()

    def token(self):
        if self.access_token and time.monotonic() < self.expires_at:
            return self.access_token
        data = json.loads(self.token_file.read_text())
        refresh = data["refresh_token"]
        body = token_request(self.client_id, self.client_secret,
                             {"grant_type":"refresh_token", "refresh_token":refresh})
        if body.get("refresh_token") and body["refresh_token"] != refresh:
            temp = self.token_file.with_suffix(".tmp")
            fd = os.open(temp, os.O_CREAT | os.O_WRONLY | os.O_TRUNC, 0o600)
            with os.fdopen(fd, "w") as stream:
                json.dump({"refresh_token":body["refresh_token"]}, stream)
            os.replace(temp, self.token_file)
        self.access_token = body["access_token"]
        self.expires_at = time.monotonic() + max(0, body.get("expires_in", 3600) - 60)
        return self.access_token

    def command(self, action):
        with self.lock:
            # Retry only an explicitly rejected access token, never a timeout.
            for _ in range(2):
                req = Request("https://api.spotify.com/v1/me/player/" + action,
                    data=b"", method=COMMANDS[action],
                    headers={"Authorization": "Bearer " + self.token()})
                try:
                    with urlopen(req, timeout=10) as response:
                        return response.status
                except HTTPError as e:
                    status = e.code
                    e.close()
                    if status != 401:
                        return status
                    self.access_token = None
            return 401

def create_app(spotify=None, bridge_token=None):
    bridge_token = bridge_token or os.environ["HUD_BRIDGE_TOKEN"]
    if len(bridge_token) < 32:
        raise ValueError("HUD_BRIDGE_TOKEN must have at least 32 characters")
    if spotify is None:
        spotify = Spotify(os.environ["SPOTIFY_CLIENT_ID"],
                          os.environ["SPOTIFY_CLIENT_SECRET"],
                          os.getenv("TOKEN_FILE", "tokens.json"))
    gate = threading.Lock()
    last = -100.0

    def app(environ, start_response):
        nonlocal last
        def respond(status, **data):
            body = json.dumps(data).encode()
            start_response(f"{status} {STATUSES[status]}", [
                ("Content-Type","application/json"), ("Content-Length",str(len(body))),
                ("Cache-Control","no-store")])
            return [body]

        prefix = "/v1/music/"
        path = environ.get("PATH_INFO", "")
        if not path.startswith(prefix):
            return respond(404, error="not found")
        if environ.get("REQUEST_METHOD") != "POST":
            return respond(405, error="POST required")
        supplied = environ.get("HTTP_AUTHORIZATION", "")
        if not hmac.compare_digest(supplied.encode(), ("Bearer " + bridge_token).encode()):
            return respond(401, error="unauthorized")
        action = path[len(prefix):]
        if action not in COMMANDS:
            return respond(404, error="unknown command")
        if not gate.acquire(blocking=False):
            return respond(429, error="busy")
        try:
            if time.monotonic() - last < 1:
                return respond(429, error="rate limited")
            last = time.monotonic()
            try:
                status = spotify.command(action)
            except (URLError, OSError, ValueError, KeyError):
                return respond(502, error="spotify unavailable")
            if 200 <= status < 300:
                return respond(200, ok=True)
            if status in (401,403,404,429):
                return respond(status, error="spotify rejected command", spotify_status=status)
            return respond(502, error="unexpected spotify response", spotify_status=status)
        finally:
            gate.release()
    return app

if __name__ == "__main__":
    # Local smoke testing only. For deployment use a production WSGI server.
    with make_server("127.0.0.1", 8787, create_app()) as server:
        print("Serving localhost:8787")
        server.serve_forever()
