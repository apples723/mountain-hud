using Toybox.Communications;
using Toybox.Lang;

// County name from the FCC block API through the phone. Owns the request
// state, reuse rules and response parsing. Never draws.
class CountyLookup {
    var _coords = null; // Snapshot for the serialized request, never stored.
    var _name = null;
    var _state = null;
    var _attemptAt = 0;
    var _pending = false;
    var _status = "Locating...";
    var _changed; // Called after a response so the view can redraw.

    function initialize(changed) {
        _changed = changed;
    }

    function status() { return _status; }
    function name() { return _name; }
    function stateCode() { return _state; }

    function nearSample(coords) {
        return _coords != null && coords != null &&
            Geo.distanceMeters(_coords, coords) <= 500;
    }

    function update(nowSeconds, fresh, phoneConnected, coords) {
        if (!HudConfig.COUNTY_ENABLED || _pending || !fresh || !phoneConnected) { return; }
        var age = nowSeconds - _attemptAt;
        if (age >= 0 && age < 15) { return; }
        if (_name != null && nearSample(coords) && age >= 0 && age < 300 &&
            Geo.distanceMeters(_coords, coords) < 50) { return; }
        _coords = coords;
        _attemptAt = nowSeconds;
        _name = null;
        _state = null;
        _pending = true;
        _status = "Looking up...";
        try {
            Communications.makeWebRequest("https://geo.fcc.gov/api/census/block/find",
                { "latitude" => _coords[0].format("%.4f"),
                  "longitude" => _coords[1].format("%.4f"), "format" => "json" },
                { :method => Communications.HTTP_REQUEST_METHOD_GET,
                  :responseType => Communications.HTTP_RESPONSE_CONTENT_TYPE_JSON },
                method(:onCounty));
        } catch (e) {
            _pending = false;
            _status = "Unavailable";
        }
    }

    function onCounty(code as Lang.Number, data as Communications.ContentType or Null) as Void {
        _pending = false;
        _status = "Unavailable";
        if (code == 200 && data instanceof Lang.Dictionary) {
            var county = data["County"];
            var state = data["State"];
            if (county instanceof Lang.Dictionary && state instanceof Lang.Dictionary &&
                county["name"] instanceof Lang.String && county["name"].length() > 0 &&
                state["code"] instanceof Lang.String && state["code"].length() == 2) {
                _name = county["name"];
                _state = state["code"];
            }
        }
        _changed.invoke();
    }
}
