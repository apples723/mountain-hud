using Toybox.Communications;
using Toybox.Lang;

// Spotify bridge commands through the phone. Owns the pending flag, status
// message and cooldown. Never draws.
class MusicControl {
    var _pending = false;
    var _message = "Parked use only";
    var _lastAt = 0;
    var _changed; // Called after a response so the view can redraw.

    function initialize(changed) {
        _changed = changed;
    }

    function message() { return _message; }

    function configured() {
        return HudConfig.MUSIC_URL.length() > 0 && HudConfig.MUSIC_TOKEN.length() > 0;
    }

    // `parked` is the caller's conservative motion gate, evaluated at call time.
    function send(command, parked, phoneConnected, nowSeconds) {
        if (!parked || !configured() || _pending) { return; }
        if (!phoneConnected) { _message = "PHONE OFF"; return; }
        if (nowSeconds - _lastAt < 2) { return; }
        _lastAt = nowSeconds;
        _pending = true;
        _message = "SENDING";
        try {
            Communications.makeWebRequest(
                HudConfig.MUSIC_URL + "/v1/music/" + command, {},
                { :method => Communications.HTTP_REQUEST_METHOD_POST,
                  :headers => {"Authorization" => "Bearer " + HudConfig.MUSIC_TOKEN},
                  :responseType => Communications.HTTP_RESPONSE_CONTENT_TYPE_JSON },
                method(:onMusicResponse));
        } catch (e) {
            _pending = false;
            _message = "NET ERROR";
        }
    }

    function onMusicResponse(
        code as Lang.Number,
        data as Communications.ContentType or Null
    ) as Void {
        _pending = false;
        _message = code == 200 ? "COMMAND SENT" : "ERROR " + code.format("%d");
        _changed.invoke();
    }
}
