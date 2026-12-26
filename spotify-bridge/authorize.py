"""One-time local Spotify authorization. Run on your computer, not a public server."""
import json
import os
import secrets
import time
import webbrowser
from http.server import BaseHTTPRequestHandler, HTTPServer
from pathlib import Path
from urllib.parse import parse_qs, urlencode, urlsplit

from app import token_request

REDIRECT = "http://127.0.0.1:8888/callback"
state = secrets.token_urlsafe(32)
result = {}

class Callback(BaseHTTPRequestHandler):
    def log_message(self, *_):
        pass  # never log the authorization code

    def do_GET(self):
        parsed = urlsplit(self.path)
        if parsed.path != "/callback":
            self.send_error(404)
            return
        args = parse_qs(parsed.query)
        if args.get("state", [""])[0] != state:
            self.send_error(400, "Invalid state")
            return
        result["code"] = args.get("code", [None])[0]
        result["done"] = True
        self.send_response(200)
        self.send_header("Content-Type", "text/plain")
        self.end_headers()
        self.wfile.write(b"Authorization received. Return to your terminal.")

def main():
    client = "e7ac4849eb6046408eeebc528f376935" #os.environ["SPOTIFY_CLIENT_ID"]
    secret = "4144026bf978405ea69b5fec8ba3143f" # os.environ["SPOTIFY_CLIENT_SECRET"]
    path = "tokens.json"
    url = "https://accounts.spotify.com/authorize?" + urlencode({
        "client_id": client, "response_type": "code", "redirect_uri": REDIRECT,
        "scope": "user-modify-playback-state", "state": state,
        "show_dialog": "true",
    })
    with HTTPServer(("127.0.0.1", 8888), Callback) as server:
        server.timeout = 1
        print("Open the following URL if your browser does not open:\n" + url)
        webbrowser.open(url)
        deadline = time.monotonic() + 180
        while not result.get("done") and time.monotonic() < deadline:
            server.handle_request()
    if not result.get("code"):
        raise SystemExit("Authorization denied or timed out.")
    token = token_request(client, secret, {"grant_type": "authorization_code",
        "code": result["code"], "redirect_uri": REDIRECT})["refresh_token"]
    fd = os.open(path, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600)
    with os.fdopen(fd, "w") as out:
        json.dump({"refresh_token": token}, out)
    os.chmod(path, 0o600)
    print("Saved refresh token to", path)

if __name__ == "__main__":
    main()
