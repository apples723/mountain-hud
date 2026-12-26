import json
import unittest
from unittest.mock import Mock
from app import create_app

TOKEN = "x" * 48

class BridgeTests(unittest.TestCase):
    def setUp(self):
        self.spotify = Mock()
        self.spotify.command.return_value = 204
        self.app = create_app(self.spotify, TOKEN)

    def call(self, action, auth=True, method="POST"):
        env = {"PATH_INFO": "/v1/music/" + action, "REQUEST_METHOD": method}
        if auth:
            env["HTTP_AUTHORIZATION"] = "Bearer " + TOKEN
        received = {}
        def start_response(status, headers):
            received["status"] = int(status.split()[0])
        body = b"".join(self.app(env, start_response))
        return received["status"], json.loads(body)

    def test_unauthorized(self):
        self.assertEqual(self.call("play", auth=False)[0], 401)
        self.spotify.command.assert_not_called()
    def test_command(self):
        self.assertEqual(self.call("next"), (200, {"ok": True}))
        self.spotify.command.assert_called_once_with("next")
    def test_pause_success_with_200(self):
        self.spotify.command.return_value = 200
        self.assertEqual(self.call("pause"), (200, {"ok": True}))
        self.spotify.command.assert_called_once_with("pause")
    def test_unexpected_status(self):
        self.spotify.command.return_value = 503
        self.assertEqual(self.call("pause"), (502, {
            "error": "unexpected spotify response", "spotify_status": 503}))
    def test_unknown(self):
        self.assertEqual(self.call("delete")[0], 404)
    def test_rate_limit(self):
        self.call("play")
        self.assertEqual(self.call("pause")[0], 429)
        self.spotify.command.assert_called_once()
    def test_upstream_error(self):
        self.spotify.command.return_value = 403
        self.assertEqual(self.call("play")[0], 403)
    def test_get_not_supported(self):
        self.assertEqual(self.call("play", method="GET")[0], 405)

if __name__ == "__main__":
    unittest.main()
