using Toybox.Communications;
using Toybox.Lang;
using Toybox.Time;

// Outside temperature from Open-Meteo through the phone. Owns the request
// state, retry rules and response parsing. Never draws.
class WeatherRequest {
    var _temp = null;
    var _weatherAt = 0;
    var _attemptAt = 0;
    var _pending = false;
    var _message = "WAIT GPS";
    var _changed; // Called after a response so the view can redraw.

    function initialize(changed) {
        _changed = changed;
    }

    function temperature() { return _temp; }

    function tick(nowSeconds, fresh, phoneConnected, coords) {
        if (_pending && nowSeconds - _attemptAt > 90) {
            // Keep request serialized: late callback can still arrive.
            _message = "NET WAIT";
        }
        if (HudConfig.WEATHER_ENABLED && !_pending && phoneConnected &&
            fresh && coords != null &&
            nowSeconds - _attemptAt >= HudConfig.WEATHER_RETRY_SECONDS &&
            (_weatherAt == 0 || nowSeconds - _weatherAt >= HudConfig.WEATHER_SECONDS)) {
            request(nowSeconds, coords);
        }
    }

    function state(nowSeconds, phoneConnected) {
        var wx = _message;
        if (!HudConfig.WEATHER_ENABLED) { wx = "DISABLED"; }
        else if (!phoneConnected) { wx = _temp == null ? "OFFLINE" : "CACHED"; }
        else if (_temp != null && nowSeconds - _weatherAt >= 1800) { wx = "STALE"; }
        else if (_temp != null && !_pending && _message == "ONLINE") {
            wx = ((nowSeconds - _weatherAt) / 60).toNumber().format("%d") + "m AGO";
        }
        return wx;
    }

    function request(nowSeconds, coords) {
        _attemptAt = nowSeconds;
        _pending = true;
        _message = "FETCHING";
        var params = {
            "latitude" => coords[0].format("%.4f"),
            "longitude" => coords[1].format("%.4f"),
            "current" => "temperature_2m",
            "temperature_unit" => "fahrenheit",
            "forecast_days" => "1"
        };
        try {
            Communications.makeWebRequest(
                "https://api.open-meteo.com/v1/forecast", params,
                { :method => Communications.HTTP_REQUEST_METHOD_GET,
                  :responseType => Communications.HTTP_RESPONSE_CONTENT_TYPE_JSON },
                method(:onWeather));
        } catch (e) {
            _pending = false;
            _message = "NET ERROR";
        }
    }

    function onWeather(
        code as Lang.Number,
        data as Communications.ContentType or Null
    ) as Void {
        _pending = false;
        _message = "NET ERROR";
        if (code == 200 && data instanceof Lang.Dictionary) {
            var current = data["current"];
            if (current instanceof Lang.Dictionary && current["temperature_2m"] != null) {
                var value = current["temperature_2m"];
                if (value instanceof Lang.Number || value instanceof Lang.Float || value instanceof Lang.Double) {
                    _temp = value;
                    _weatherAt = Time.now().value();
                    _message = "ONLINE";
                }
            }
        }
        _changed.invoke();
    }
}
