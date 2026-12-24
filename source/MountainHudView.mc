using Toybox.WatchUi;
using Toybox.Graphics;
using Toybox.Position;
using Toybox.Communications;
using Toybox.System;
using Toybox.Time;
using Toybox.Timer;
using Toybox.Math;
using Toybox.Lang;

class MountainHudView extends WatchUi.View {
    const DASH = 0;
    const GPS_HEADING = 1;
    const ROAD_GRADE = 2;
    const COUNTY = 3;
    const TRIP_SUMMARY = 4;
    const MUSIC = 5;

    var _timer;
    var _shown = false;
    var _page = DASH;
    var _light = false;
    var _heading = null;
    var _alt = null;
    var _speed = null;
    var _coords = null;
    var _fixAt = 0;
    var _quality = 0;
    var _temp = null;
    var _weatherAt = 0;
    var _attemptAt = 0;
    var _weatherPending = false;
    var _weatherMessage = "WAIT GPS";
    var _countyCoords = null; // Snapshot for the serialized request, never stored.
    var _countyName = null;
    var _countyState = null;
    var _countyAttemptAt = 0;
    var _countyPending = false;
    var _countyStatus = "Locating...";

    var _musicPending = false;
    var _musicMessage = "Parked use only";
    var _lastMusicAt = 0;

    var _tripStartAt = 0;
    var _tripDistance = 0.0;
    var _sampleCoords = null;
    var _sampleAt = 0;
    var _distanceCoords = null;
    var _distanceAt = 0;
    var _filteredAlt = null;
    var _altSamples = 0;
    var _filteredAltAt = 0;
    var _tripClimb = 0.0;
    var _climbAlt = null;
    var _climbDistance = 0.0;
    var _maxAlt = null;
    var _gradeAt = 0;
    var _gradeDistance = 0.0;
    var _gradeAlt = null;
    var _grade = null;
    var _ascentRate = null;
    var _trend = null;

    var _tripB;
    var _tripC;
    var _selectedSavedTrip = null; // null selects the session-only Trip A.
    var _resetConfirm = false;
    var _optionsOpen = false;
    var _resetConfirmAt = 0;
    var _holdArmed = false;

    function initialize() {
        View.initialize();
        _timer = new Timer.Timer();
        _tripB = new SavedTrip("trip_b");
        _tripC = new SavedTrip("trip_c");
    }

    function onShow() as Void {
        _shown = true;
        _fixAt = 0;
        breakTripContinuity();
        Position.enableLocationEvents(Position.LOCATION_CONTINUOUS, method(:onPosition));
        _timer.start(method(:tick), 1000, true);
    }

    function onHide() as Void {
        _shown = false;
        _timer.stop();
        Position.enableLocationEvents(Position.LOCATION_DISABLE, null);
        breakTripContinuity();
        _resetConfirm = false;
        _optionsOpen = false;
        _holdArmed = false;
        closeSession();
    }

    function closeSession() {
        _tripB.close();
        _tripC.close();
    }

    function now() { return Time.now().value(); }
    function phone() { return System.getDeviceSettings().phoneConnected; }
    function fresh() { return _fixAt > 0 && now() - _fixAt <= 8; }

    function onPosition(info as Position.Info) as Void {
        _quality = info.accuracy;
        if (info.position == null || _quality < Position.QUALITY_POOR) {
            _fixAt = 0;
            breakTripContinuity();
            return;
        }
        _fixAt = now();
        _coords = info.position.toDegrees();
        _speed = info.speed;
        _alt = null;
        if (_quality >= Position.QUALITY_USABLE && info.altitude != null) {
            _alt = info.altitude;
        }
        // GPS course is unreliable at a standstill. Do not imply a compass fix.
        _heading = null;
        if (_speed != null && _speed >= 2.0 && info.heading != null) {
            var angle = info.heading * 180.0 / Math.PI;
            while (angle < 0) { angle += 360.0; }
            while (angle >= 360.0) { angle -= 360.0; }
            _heading = angle;
        }
        updateTrip(info, _fixAt);
        if (_shown) { WatchUi.requestUpdate(); }
    }

    function tick() as Void {
        if (!_shown) { return; }
        if (_weatherPending && now() - _attemptAt > 90) {
            // Keep request serialized: late callback can still arrive.
            _weatherMessage = "NET WAIT";
        }
        if (HudConfig.WEATHER_ENABLED && !_weatherPending && phone() &&
            fresh() && _coords != null &&
            now() - _attemptAt >= HudConfig.WEATHER_RETRY_SECONDS &&
            (_weatherAt == 0 || now() - _weatherAt >= HudConfig.WEATHER_SECONDS)) {
            requestWeather();
        }
        if (_page == COUNTY) { updateCounty(); }
        if (_holdArmed && now() - _resetConfirmAt >= 2) { _holdArmed = false; }
        if ((_resetConfirm || _optionsOpen) && now() - _resetConfirmAt >= 10) {
            _resetConfirm = false;
            _optionsOpen = false;
        }
        var at = System.getTimer();
        _tripB.tick(at);
        _tripC.tick(at);
        // Return to gauge if vehicle starts moving with music screen visible.
        if (_page == MUSIC && !parked()) { _page = DASH; }
        WatchUi.requestUpdate();
    }

    function requestWeather() {
        _attemptAt = now();
        _weatherPending = true;
        _weatherMessage = "FETCHING";
        var params = {
            "latitude" => _coords[0].format("%.4f"),
            "longitude" => _coords[1].format("%.4f"),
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
            _weatherPending = false;
            _weatherMessage = "NET ERROR";
        }
    }

    function onWeather(
        code as Lang.Number,
        data as Communications.ContentType or Null
    ) as Void {
        _weatherPending = false;
        _weatherMessage = "NET ERROR";
        if (code == 200 && data instanceof Lang.Dictionary) {
            var current = data["current"];
            if (current instanceof Lang.Dictionary && current["temperature_2m"] != null) {
                var value = current["temperature_2m"];
                if (value instanceof Lang.Number || value instanceof Lang.Float || value instanceof Lang.Double) {
                    _temp = value;
                    _weatherAt = now();
                    _weatherMessage = "ONLINE";
                }
            }
        }
        if (_shown) { WatchUi.requestUpdate(); }
    }

    function nearCountySample() {
        return _countyCoords != null && _coords != null &&
            distanceMeters(_countyCoords, _coords) <= 500;
    }

    function updateCounty() {
        if (!HudConfig.COUNTY_ENABLED || _countyPending || !fresh() || !phone()) { return; }
        var age = now() - _countyAttemptAt;
        if (age >= 0 && age < 15) { return; }
        if (_countyName != null && nearCountySample() && age >= 0 && age < 300 &&
            distanceMeters(_countyCoords, _coords) < 50) { return; }
        _countyCoords = _coords;
        _countyAttemptAt = now();
        _countyName = null;
        _countyState = null;
        _countyPending = true;
        _countyStatus = "Looking up...";
        try {
            Communications.makeWebRequest("https://geo.fcc.gov/api/census/block/find",
                { "latitude" => _countyCoords[0].format("%.4f"),
                  "longitude" => _countyCoords[1].format("%.4f"), "format" => "json" },
                { :method => Communications.HTTP_REQUEST_METHOD_GET,
                  :responseType => Communications.HTTP_RESPONSE_CONTENT_TYPE_JSON },
                method(:onCounty));
        } catch (e) {
            _countyPending = false;
            _countyStatus = "Unavailable";
        }
    }

    function onCounty(code as Lang.Number, data as Communications.ContentType or Null) as Void {
        _countyPending = false;
        _countyStatus = "Unavailable";
        if (code == 200 && data instanceof Lang.Dictionary) {
            var county = data["County"];
            var state = data["State"];
            if (county instanceof Lang.Dictionary && state instanceof Lang.Dictionary &&
                county["name"] instanceof Lang.String && county["name"].length() > 0 &&
                state["code"] instanceof Lang.String && state["code"].length() == 2) {
                _countyName = county["name"];
                _countyState = state["code"];
            }
        }
        if (_shown && _page == COUNTY) { WatchUi.requestUpdate(); }
    }

    function cardinal(angle) {
        var points = ["N","NNE","NE","ENE","E","ESE","SE","SSE",
                      "S","SSW","SW","WSW","W","WNW","NW","NNW"];
        return points[((angle / 22.5 + 0.5).toNumber()) % 16];
    }

    function roundInt(n) {
        return (n >= 0 ? n + 0.5 : n - 0.5).toNumber();
    }

    function absValue(n) { return n < 0 ? -n : n; }
    function maxValue(a, b) { return a > b ? a : b; }

    function distanceMeters(a, b) {
        var lat1 = a[0] * Math.PI / 180.0;
        var lat2 = b[0] * Math.PI / 180.0;
        var dlat = lat2 - lat1;
        var dlonDegrees = b[1] - a[1];
        while (dlonDegrees > 180.0) { dlonDegrees -= 360.0; }
        while (dlonDegrees < -180.0) { dlonDegrees += 360.0; }
        var dlon = dlonDegrees * Math.PI / 180.0;
        var sinLat = Math.sin(dlat / 2.0);
        var sinLon = Math.sin(dlon / 2.0);
        var h = sinLat * sinLat + Math.cos(lat1) * Math.cos(lat2) * sinLon * sinLon;
        if (h < 0.0) { h = 0.0; }
        if (h > 1.0) { h = 1.0; }
        return 12742000.0 * Math.asin(Math.sqrt(h));
    }

    function breakTripContinuity() {
        _sampleCoords = null;
        _sampleAt = 0;
        _distanceCoords = null;
        _distanceAt = 0;
        _filteredAlt = null;
        _altSamples = 0;
        _filteredAltAt = 0;
        _climbAlt = null;
        _tripB.breakClimb();
        _tripC.breakClimb();
        resetGrade();
    }

    function advanceSavedAnchors(meters) {
        _tripB.advanceAnchor(meters);
        _tripC.advanceAnchor(meters);
    }

    function rebaseTrip(coords, sampleAt) {
        _sampleCoords = coords;
        _sampleAt = sampleAt;
        _distanceCoords = coords;
        _distanceAt = sampleAt;
        advanceSavedAnchors(0.0);
    }

    function resetGrade() {
        _gradeAt = 0;
        _gradeDistance = 0.0;
        _gradeAlt = null;
        _grade = null;
        _ascentRate = null;
        _trend = null;
    }

    function filterAltitude(rawAltitude, separation, sampleAt) {
        if (rawAltitude == null) {
            _altSamples = 0;
            _filteredAltAt = 0;
            return false;
        }
        if (_filteredAlt == null) {
            _filteredAlt = rawAltitude;
            _altSamples = 1;
            _filteredAltAt = sampleAt;
            return false;
        }
        // Reject a large one-sample altitude step, then smooth accepted data.
        var limit = maxValue(10.0, separation * 0.30);
        if (absValue(rawAltitude - _filteredAlt) > limit) {
            _altSamples = 0;
            _filteredAltAt = 0;
            return false;
        }
        _filteredAlt = _filteredAlt * 0.80 + rawAltitude * 0.20;
        _altSamples += 1;
        _filteredAltAt = sampleAt;
        return _altSamples >= 3;
    }

    function updateTrip(info, sampleAt) {
        if (_quality < Position.QUALITY_USABLE || _coords == null) {
            breakTripContinuity();
            return;
        }
        if (_tripStartAt == 0) { _tripStartAt = sampleAt; }
        _tripB.startClock();
        _tripC.startClock();

        if (_sampleCoords == null) {
            rebaseTrip(_coords, sampleAt);
            updateVertical(info.altitude, 0.0, sampleAt, false);
            return;
        }

        var elapsed = sampleAt - _sampleAt;
        var separation = distanceMeters(_sampleCoords, _coords);
        if (elapsed <= 0 || elapsed > 8 || separation / elapsed > 75.0) {
            breakTripContinuity();
            rebaseTrip(_coords, sampleAt);
            updateVertical(info.altitude, 0.0, sampleAt, false);
            return;
        }

        _sampleCoords = _coords;
        _sampleAt = sampleAt;
        var acceptedMovement = false;
        if (_distanceCoords == null) {
            _distanceCoords = _coords;
            _distanceAt = sampleAt;
            advanceSavedAnchors(0.0);
        } else {
            // A 5 m anchor prevents point-to-point GPS jitter from becoming distance.
            var anchorDistance = distanceMeters(_distanceCoords, _coords);
            if (anchorDistance >= 5.0) {
                var anchorElapsed = sampleAt - _distanceAt;
                var anchorSpeed = anchorElapsed > 0 ? anchorDistance / anchorElapsed : 999.0;
                var plausible = anchorSpeed >= 1.0 && anchorSpeed <= 75.0;
                if (_speed != null && absValue(anchorSpeed - _speed) > 15.0) {
                    plausible = false;
                }
                if (plausible) {
                    _tripDistance += anchorDistance;
                    advanceSavedAnchors(anchorDistance);
                    acceptedMovement = true;
                } else {
                    advanceSavedAnchors(0.0);
                }
                _distanceCoords = _coords;
                _distanceAt = sampleAt;
            }
        }
        updateVertical(info.altitude, separation, sampleAt, acceptedMovement);
    }

    function updateVertical(rawAltitude, separation, sampleAt, acceptedMovement) {
        var stable = filterAltitude(rawAltitude, separation, sampleAt);
        if (!stable) {
            _climbAlt = null;
            _tripB.breakClimb();
            _tripC.breakClimb();
            resetGrade();
            return;
        }

        if (_maxAlt == null || _filteredAlt > _maxAlt) { _maxAlt = _filteredAlt; }
        _tripB.vertical(_filteredAlt, acceptedMovement);
        _tripC.vertical(_filteredAlt, acceptedMovement);

        if (_speed == null || _speed < 2.0) {
            resetGrade();
        } else {
            updateGrade(sampleAt);
        }

        if (acceptedMovement) { updateClimb(); }
    }

    function updateGrade(sampleAt) {
        if (_gradeAlt == null) {
            _gradeAt = sampleAt;
            _gradeDistance = _tripDistance;
            _gradeAlt = _filteredAlt;
            return;
        }
        var run = _tripDistance - _gradeDistance;
        var elapsed = sampleAt - _gradeAt;
        if (run < 30.0 || elapsed < 5) { return; }

        // Use a 30 m/5 s window and ignore less than 1.5 m of vertical noise.
        var rise = _filteredAlt - _gradeAlt;
        if (absValue(rise) < 1.5) { rise = 0.0; }
        var nextGrade = 100.0 * rise / run;
        var nextRate = rise / elapsed * 196.850394;
        if (absValue(nextGrade) > 30.0 || absValue(nextRate) > 3000.0) {
            _grade = null;
            _ascentRate = null;
            _trend = null;
        } else {
            _grade = _grade == null ? nextGrade : _grade * 0.75 + nextGrade * 0.25;
            _ascentRate = _ascentRate == null ? nextRate : _ascentRate * 0.75 + nextRate * 0.25;
            if (_ascentRate >= 30.0) { _trend = "ASCENDING"; }
            else if (_ascentRate <= -30.0) { _trend = "DESCENDING"; }
            else { _trend = "LEVEL"; }
        }
        _gradeAt = sampleAt;
        _gradeDistance = _tripDistance;
        _gradeAlt = _filteredAlt;
    }

    function updateClimb() {
        if (_climbAlt == null) {
            _climbAlt = _filteredAlt;
            _climbDistance = _tripDistance;
            return;
        }
        var run = _tripDistance - _climbDistance;
        if (run < 30.0) { return; }
        var rise = _filteredAlt - _climbAlt;
        // Three vertical meters over 30 m keeps small rises and falls from adding climb.
        if (rise >= 3.0) {
            _tripClimb += rise;
            _climbAlt = _filteredAlt;
            _climbDistance = _tripDistance;
        } else if (rise <= -3.0) {
            _climbAlt = _filteredAlt;
            _climbDistance = _tripDistance;
        }
    }

    function colorFg() { return _light ? Graphics.COLOR_BLACK : Graphics.COLOR_WHITE; }
    function colorBg() { return _light ? Graphics.COLOR_WHITE : Graphics.COLOR_BLACK; }
    function accent() { return _light ? Graphics.COLOR_DK_BLUE : Graphics.COLOR_BLUE; }
    function mint() { return _light ? Graphics.COLOR_DK_GREEN : 0x55FFAA; }
    function dividerColor() { return _light ? Graphics.COLOR_LT_GRAY : 0x005555; }
    function silhouetteColor() { return _light ? Graphics.COLOR_DK_GRAY : 0x777777; }
    function label(dc, x, y, font, s, color) {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y, font, s, Graphics.TEXT_JUSTIFY_CENTER);
    }
    function fitLabel(dc, x, y, width, font, smallerFont, s, color) {
        var selectedFont = font;
        var dimensions = dc.getTextDimensions(s, font);
        if (dimensions[0] > width) { selectedFont = smallerFont; }
        label(dc, x, y, selectedFont, s, color);
    }
    function fitLabel3(dc, x, y, width, font, smallerFont, smallestFont, s, color) {
        var selectedFont = font;
        if (dc.getTextDimensions(s, font)[0] > width) {
            selectedFont = smallerFont;
            if (dc.getTextDimensions(s, smallerFont)[0] > width) { selectedFont = smallestFont; }
        }
        label(dc, x, y, selectedFont, s, color);
    }
    // Trip A keeps the two-step fit. Saved trip strings can be much longer.
    function fitTripText(dc, x, y, width, font, smallerFont, s, color) {
        if (_selectedSavedTrip != null) {
            fitLabel3(dc, x, y, width, font, smallerFont, Graphics.FONT_XTINY, s, color);
        } else {
            fitLabel(dc, x, y, width, font, smallerFont, s, color);
        }
    }
    function line(dc, x1, y1, x2, y2) {
        dc.setColor(accent(), Graphics.COLOR_TRANSPARENT);
        dc.drawLine(x1, y1, x2, y2);
    }
    function groupedWhole(value) {
        var number = roundInt(value);
        var prefix = "";
        if (number < 0) {
            prefix = "-";
            number = -number;
        }
        var raw = number.format("%d");
        var first = raw.length() % 3;
        if (first == 0) { first = 3; }
        var result = raw.substring(0, first);
        for (var i = first; i < raw.length(); i += 3) {
            result += "," + raw.substring(i, i + 3);
        }
        return prefix + result;
    }
    function signedWhole(value) {
        var number = roundInt(value);
        return (number < 0 ? "-" : "+") + groupedWhole(absValue(number));
    }
    function signedGrade(value) {
        var tenths = roundInt(value * 10.0);
        if (tenths == 0) { tenths = 0; }
        var magnitude = absValue(tenths);
        return (tenths < 0 ? "-" : "+") +
            (magnitude / 10).toNumber().format("%d") + "." +
            (magnitude % 10).format("%d");
    }
    function elapsedText(seconds) {
        var hours = (seconds / 3600).toNumber();
        var minutes = ((seconds % 3600) / 60).toNumber();
        return hours.format("%d") + ":" + minutes.format("%02d");
    }
    function weatherState() {
        var wx = _weatherMessage;
        if (!HudConfig.WEATHER_ENABLED) { wx = "DISABLED"; }
        else if (!phone()) { wx = _temp == null ? "OFFLINE" : "CACHED"; }
        else if (_temp != null && now() - _weatherAt >= 1800) { wx = "STALE"; }
        else if (_temp != null && !_weatherPending && _weatherMessage == "ONLINE") {
            wx = ((now() - _weatherAt) / 60).toNumber().format("%d") + "m AGO";
        }
        return wx;
    }
    function gpsStatus() {
        return !fresh() ? "GPS WAIT" :
            (_quality >= Position.QUALITY_USABLE ? "GPS OK" : "GPS LOW");
    }
    function liveGrade() {
        return fresh() && _quality >= Position.QUALITY_USABLE &&
            _speed != null && _speed >= 2.0 &&
            _filteredAltAt == _fixAt && _altSamples >= 3 &&
            _grade != null && _ascentRate != null;
    }
    function drawDots(dc, selected) {
        dc.setColor(mint(), Graphics.COLOR_TRANSPARENT);
        for (var i = 0; i < 4; i += 1) {
            var x = 105 + i * 10;
            if (i == selected) { dc.fillCircle(x, 225, 3); }
            else { dc.drawCircle(x, 225, 3); }
        }
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        dc.setColor(colorFg(), colorBg());
        dc.clear();
        if (_resetConfirm) {
            drawSavedTripResetConfirmation(dc);
            return;
        }
        if (_optionsOpen) {
            drawSavedTripOptions(dc);
            return;
        }
        if (_page == GPS_HEADING) { drawHeadingPage(dc); }
        else if (_page == ROAD_GRADE) { drawGradePage(dc); }
        else if (_page == COUNTY) { drawCountyPage(dc); }
        else if (_page == TRIP_SUMMARY) { drawTripPage(dc); }
        else if (_page == MUSIC) { drawMusic(dc); }
        else { drawDash(dc); }
    }

    function drawDash(dc) {
        var fg = colorFg();
        var ac = accent();
        // Fixed coordinates for both 240 x 240 supported devices.
        dc.setColor(ac, Graphics.COLOR_TRANSPARENT);
        for (var i = 0; i < 48; i += 1) {
            var a = i * Math.PI / 24.0;
            var inner = (i % 4 == 0) ? 107 : 112;
            dc.drawLine((120 + Math.sin(a)*inner).toNumber(),
                        (120 - Math.cos(a)*inner).toNumber(),
                        (120 + Math.sin(a)*116).toNumber(),
                        (120 - Math.cos(a)*116).toNumber());
        }
        // Hands go under the text so the dashboard data stays readable.
        drawClock(dc);
        label(dc, 120, 18, Graphics.FONT_XTINY, "GPS COURSE", ac);
        var h = "--";
        var deg = fresh() ? "STATIONARY" : "ACQUIRING";
        if (fresh() && _heading != null) {
            h = cardinal(_heading);
            deg = (roundInt(_heading) % 360).format("%03d") + " DEG";
        } else if (fresh() && _speed == null) {
            deg = "NO COURSE";
        }
        label(dc, 120, 36, Graphics.FONT_LARGE, h, fg);
        label(dc, 120, 75, Graphics.FONT_SMALL, deg, ac);
        line(dc, 28, 100, 212, 100);
        label(dc, 72, 105, Graphics.FONT_XTINY, "ELEV FT", ac);
        label(dc, 170, 105, Graphics.FONT_XTINY, "OUTSIDE F", ac);
        var elev = (fresh() && _alt != null) ? roundInt(_alt * 3.28084).format("%d") : "--";
        var temp = (_temp != null) ? roundInt(_temp).format("%d") : "--";
        label(dc, 72, 124, Graphics.FONT_MEDIUM, elev, fg);
        label(dc, 170, 124, Graphics.FONT_MEDIUM, temp, fg);
        var wx = _weatherMessage;
        if (!HudConfig.WEATHER_ENABLED) { wx = "DISABLED"; }
        else if (!phone()) { wx = _temp == null ? "OFFLINE" : "CACHED"; }
        else if (_temp != null && now() - _weatherAt >= 1800) { wx = "STALE"; }
        else if (_temp != null && !_weatherPending && _weatherMessage == "ONLINE") {
            wx = ((now() - _weatherAt) / 60).toNumber().format("%d") + "m AGO";
        }
        label(dc, 170, 154, Graphics.FONT_XTINY, wx, ac);
        label(dc, 72, 154, Graphics.FONT_XTINY, fresh() ? "GPS" : "NO FIX", ac);
        line(dc, 36, 174, 204, 174);
        var status = phone() ? "PHONE OK" : "PHONE OFF";
        var gps = !fresh() ? "GPS WAIT" : (_quality >= Position.QUALITY_USABLE ? "GPS OK" : "GPS LOW");
        label(dc, 120, 180, Graphics.FONT_XTINY, gps + " / " + status, fg);
        var speed = (fresh() && _speed != null) ?
            roundInt(_speed * 2.236936).format("%d") + " MPH" : "-- MPH";
        label(dc, 120, 198, Graphics.FONT_MEDIUM, speed, ac);
    }

    // Full-screen analog clock hands centered on the 240 x 240 display,
    // driven by the local time and drawn in a muted color behind the data.
    function drawClock(dc) {
        var time = System.getClockTime();
        var minute = time.min;
        var minuteAngle = minute * Math.PI / 30.0;
        var hourAngle = ((time.hour % 12) + minute / 60.0) * Math.PI / 6.0;
        var color = silhouetteColor();
        drawHand(dc, 120, 120, hourAngle, 70, 6, color);
        drawHand(dc, 120, 120, minuteAngle, 104, 4, color);
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(120, 120, 6);
    }
    function drawHand(dc, cx, cy, angle, length, width, color) {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(width);
        dc.drawLine(cx, cy,
                    (cx + Math.sin(angle) * length).toNumber(),
                    (cy - Math.cos(angle) * length).toNumber());
        dc.setPenWidth(1);
    }

    function drawHeadingPage(dc) {
        var fg = colorFg();
        var ac = accent();
        fitLabel(dc, 120, 12, 104, Graphics.FONT_XTINY, Graphics.FONT_XTINY,
                 "GPS HEADING", ac);
        var direction = "--";
        var course = fresh() ? "NO COURSE" : "ACQUIRING";
        if (fresh() && _speed != null && _speed < 2.0) {
            course = "STATIONARY";
        } else if (fresh() && _heading != null) {
            direction = cardinal(_heading);
            course = (roundInt(_heading) % 360).format("%03d") + "°";
        }
        fitLabel(dc, 120, 31, 176, Graphics.FONT_LARGE, Graphics.FONT_MEDIUM,
                 direction, fg);
        fitLabel(dc, 120, 76, 176, Graphics.FONT_SMALL, Graphics.FONT_XTINY,
                 course, ac);
        dc.setColor(dividerColor(), Graphics.COLOR_TRANSPARENT);
        dc.drawLine(30, 128, 210, 128);
        fitLabel(dc, 72, 136, 104, Graphics.FONT_XTINY, Graphics.FONT_XTINY,
                 "ELEVATION", ac);
        fitLabel(dc, 168, 136, 104, Graphics.FONT_XTINY, Graphics.FONT_XTINY,
                 "OUTSIDE", ac);
        var elevation = fresh() && _alt != null ? groupedWhole(_alt * 3.28084) : "--";
        var temperature = _temp != null ? groupedWhole(_temp) + "°F" : "--";
        fitLabel(dc, 72, 151, 82, Graphics.FONT_MEDIUM, Graphics.FONT_SMALL,
                 elevation, fg);
        fitLabel(dc, 168, 151, 82, Graphics.FONT_MEDIUM, Graphics.FONT_SMALL,
                 temperature, fg);
        fitLabel(dc, 72, 181, 82, Graphics.FONT_XTINY, Graphics.FONT_XTINY,
                 "FT", ac);
        fitLabel(dc, 168, 181, 82, Graphics.FONT_XTINY, Graphics.FONT_XTINY,
                 weatherState(), ac);
        var status = gpsStatus() + " • " + (phone() ? "PHONE OK" : "PHONE OFF");
        fitLabel(dc, 120, 200, 170, Graphics.FONT_XTINY, Graphics.FONT_XTINY,
                 status, mint());
        drawDots(dc, 0);
    }

    function drawCountyPage(dc) {
        var live = fresh() && _coords != null;
        var name = _countyStatus;
        var title = "COUNTY";
        if (!HudConfig.COUNTY_ENABLED) { name = "Lookup off"; }
        else if (!live) { name = "Waiting for GPS"; }
        else if (!phone()) { name = "Phone offline"; }
        else if (_countyName != null) {
            name = "Updating...";
            if (nearCountySample()) {
                name = _countyName;
                title += " / " + _countyState;
            }
        }
        label(dc, 120, 12, Graphics.FONT_XTINY, title, accent());
        var font = Graphics.FONT_SMALL;
        if (dc.getTextDimensions(name, font)[0] > 180) {
            font = Graphics.FONT_XTINY;
            var fullName = name;
            var end = name.length();
            while (end > 0 && dc.getTextDimensions(name, font)[0] > 180) {
                end -= 1;
                name = fullName.substring(0, end) + "...";
            }
        }
        label(dc, 120, 39, font, name, colorFg());
        label(dc, 120, 74, Graphics.FONT_SMALL,
              "Lat  " + (live ? _coords[0].format("%.4f") : "--"), colorFg());
        label(dc, 120, 101, Graphics.FONT_SMALL,
              "Lon  " + (live ? _coords[1].format("%.4f") : "--"), colorFg());
        var speed = live && _speed != null ? roundInt(_speed * 2.236936).format("%d") : "--";
        var heading = live && _heading != null ? cardinal(_heading) + " " +
            (roundInt(_heading) % 360).format("%03d") + "°" : "--";
        fitLabel(dc, 120, 142, 212, Graphics.FONT_SMALL, Graphics.FONT_XTINY,
                 speed + " MPH  /  " + heading, mint());
        var time = System.getClockTime();
        label(dc, 120, 178, Graphics.FONT_MEDIUM,
              time.hour.format("%02d") + ":" + time.min.format("%02d"), colorFg());
        drawDots(dc, 2);
    }

    function drawVehicle(dc) {
        dc.setColor(silhouetteColor(), Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(91, 100, 58, 10);
        dc.drawLine(100, 100, 108, 89);
        dc.drawLine(108, 89, 132, 89);
        dc.drawLine(132, 89, 141, 100);
        dc.drawLine(114, 90, 114, 99);
        dc.drawLine(128, 90, 128, 99);
        dc.fillCircle(104, 112, 3);
        dc.fillCircle(137, 112, 3);
    }

    function drawGradeValue(dc, value) {
        var tenths = roundInt(value * 10.0);
        if (tenths == 0) { tenths = 0; }
        var sign = tenths < 0 ? "-" : "+";
        var magnitude = absValue(tenths);
        var number = (magnitude / 10).toNumber().format("%d") + "." +
            (magnitude % 10).format("%d");
        var signSize = dc.getTextDimensions(sign, Graphics.FONT_LARGE);
        var numberSize = dc.getTextDimensions(number, Graphics.FONT_NUMBER_MEDIUM);
        var percentSize = dc.getTextDimensions("%", Graphics.FONT_LARGE);
        var totalWidth = signSize[0] + numberSize[0] + percentSize[0];
        if (totalWidth > 184) {
            label(dc, 120, 29, Graphics.FONT_LARGE, signedGrade(value) + "%", colorFg());
            return;
        }
        var height = maxValue(numberSize[1], maxValue(signSize[1], percentSize[1]));
        var x = ((240 - totalWidth) / 2).toNumber();
        dc.setColor(colorFg(), Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, 29 + ((height - signSize[1]) / 2).toNumber(),
                    Graphics.FONT_LARGE, sign, Graphics.TEXT_JUSTIFY_LEFT);
        x += signSize[0];
        dc.drawText(x, 29 + ((height - numberSize[1]) / 2).toNumber(),
                    Graphics.FONT_NUMBER_MEDIUM, number, Graphics.TEXT_JUSTIFY_LEFT);
        x += numberSize[0];
        dc.drawText(x, 29 + ((height - percentSize[1]) / 2).toNumber(),
                    Graphics.FONT_LARGE, "%", Graphics.TEXT_JUSTIFY_LEFT);
    }

    function drawGradePage(dc) {
        var fg = colorFg();
        var ac = accent();
        var available = liveGrade();
        fitLabel(dc, 120, 10, 104, Graphics.FONT_XTINY, Graphics.FONT_XTINY,
                 "ROAD GRADE", ac);
        if (available) { drawGradeValue(dc, _grade); }
        else { label(dc, 120, 29, Graphics.FONT_LARGE, "--%", fg); }

        dc.setColor(silhouetteColor(), Graphics.COLOR_TRANSPARENT);
        for (var x = 42; x <= 198; x += 8) { dc.fillCircle(x, 116, 1); }
        if (available) {
            var visualGrade = _grade;
            if (visualGrade > 15.0) { visualGrade = 15.0; }
            if (visualGrade < -15.0) { visualGrade = -15.0; }
            var visualRise = visualGrade * 1.2;
            dc.setColor(mint(), Graphics.COLOR_TRANSPARENT);
            dc.drawLine(48, roundInt(116.0 + visualRise / 2.0),
                        192, roundInt(116.0 - visualRise / 2.0));
        } else {
            dc.setColor(silhouetteColor(), Graphics.COLOR_TRANSPARENT);
            dc.drawLine(48, 116, 192, 116);
        }
        drawVehicle(dc);

        fitLabel(dc, 72, 137, 104, Graphics.FONT_XTINY, Graphics.FONT_XTINY,
                 "ASCENT RATE", ac);
        fitLabel(dc, 168, 137, 104, Graphics.FONT_XTINY, Graphics.FONT_XTINY,
                 selectedTripLabel() + " CLIMB", ac);
        var ascent = available ? signedWhole(_ascentRate) : "--";
        var climb = _tripStartAt > 0 ? groupedWhole(_tripClimb * 3.28084) : "--";
        if (_selectedSavedTrip != null) {
            climb = _selectedSavedTrip.started() ? groupedWhole(_selectedSavedTrip.climb * 3.28084) : "--";
        }
        fitLabel(dc, 72, 154, 82, Graphics.FONT_MEDIUM, Graphics.FONT_SMALL,
                 ascent, fg);
        fitTripText(dc, 168, 154, 82, Graphics.FONT_MEDIUM, Graphics.FONT_SMALL,
                    climb, fg);
        fitLabel(dc, 72, 181, 82, Graphics.FONT_XTINY, Graphics.FONT_XTINY,
                 "FT/MIN", ac);
        fitLabel(dc, 168, 181, 82, Graphics.FONT_XTINY, Graphics.FONT_XTINY,
                 "FT", ac);
        var trend = available && _trend != null ? _trend : "NO TREND";
        fitLabel(dc, 120, 201, 170, Graphics.FONT_XTINY, Graphics.FONT_XTINY,
                 trend, mint());
        drawDots(dc, 1);
    }

    function selectedTripLabel() {
        if (_selectedSavedTrip == null) { return "TRIP A"; }
        return _selectedSavedTrip == _tripB ? "TRIP B" : "TRIP C";
    }

    function drawTripPage(dc) {
        var fg = colorFg();
        var ac = accent();
        fitLabel(dc, 120, 12, 104, Graphics.FONT_XTINY, Graphics.FONT_XTINY,
                 selectedTripLabel() + (_selectedSavedTrip != null && _selectedSavedTrip.paused ?
                     " PAUSED" : " DISTANCE"), ac);
        var distance = _tripStartAt > 0 ?
            (_tripDistance / 1609.344).format("%.1f") : "--";
        var elapsed = 0;
        var timeText = "--";
        var average = "--";
        var maxAlt = _maxAlt;
        if (_selectedSavedTrip != null) {
            distance = "--";
            if (_selectedSavedTrip.started()) {
                var miles = _selectedSavedTrip.distance / 1609.344;
                distance = miles >= 1000.0 ? groupedWhole(miles) : miles.format("%.1f");
                elapsed = _selectedSavedTrip.seconds();
                timeText = elapsedText(elapsed);
                if (elapsed > 0) {
                    average = (_selectedSavedTrip.distance / elapsed * 2.236936).format("%.1f");
                }
            }
            maxAlt = _selectedSavedTrip.maximum;
        }
        if (_selectedSavedTrip != null && distance.find(",") != null) {
            fitLabel3(dc, 120, 33, 176, Graphics.FONT_LARGE, Graphics.FONT_MEDIUM,
                      Graphics.FONT_SMALL, distance, fg);
        } else {
            fitLabel(dc, 120, 33, 176, Graphics.FONT_NUMBER_MEDIUM, Graphics.FONT_LARGE,
                     distance, fg);
        }
        fitLabel(dc, 120, 82, 104, Graphics.FONT_XTINY, Graphics.FONT_XTINY,
                 "MILES", ac);
        dc.setColor(dividerColor(), Graphics.COLOR_TRANSPARENT);
        dc.drawLine(30, 116, 210, 116);
        fitLabel(dc, 72, 128, 104, Graphics.FONT_XTINY, Graphics.FONT_XTINY,
                 "TRIP TIME", ac);
        fitLabel(dc, 168, 128, 104, Graphics.FONT_XTINY, Graphics.FONT_XTINY,
                 "AVG SPEED", ac);

        if (_selectedSavedTrip == null && _tripStartAt > 0) {
            elapsed = now() - _tripStartAt;
            if (elapsed < 0) { elapsed = 0; }
            timeText = elapsedText(elapsed);
            if (elapsed > 0) {
                average = (_tripDistance / elapsed * 2.236936).format("%.1f");
            }
        }
        fitTripText(dc, 72, 148, 82, Graphics.FONT_MEDIUM, Graphics.FONT_SMALL,
                    timeText, fg);
        fitTripText(dc, 168, 148, 82, Graphics.FONT_MEDIUM, Graphics.FONT_SMALL,
                    average, fg);
        fitLabel(dc, 168, 178, 82, Graphics.FONT_XTINY, Graphics.FONT_XTINY,
                 "MPH", ac);
        var maximum = maxAlt == null ? "MAX ELEV: -- FT" :
            "MAX ELEV: " + groupedWhole(maxAlt * 3.28084) + " FT";
        if (_selectedSavedTrip != null && _selectedSavedTrip.saveError) { maximum = selectedTripLabel() + " SAVE ERROR"; }
        fitLabel(dc, 120, 201, 170, Graphics.FONT_XTINY, Graphics.FONT_XTINY,
                 maximum, mint());
        drawDots(dc, 3);
    }

    function drawSavedTripOptions(dc) {
        fitLabel(dc, 120, 30, 150, Graphics.FONT_MEDIUM, Graphics.FONT_SMALL,
                 selectedTripLabel(), colorFg());
        dc.setColor(accent(), Graphics.COLOR_TRANSPARENT);
        dc.drawRectangle(42, 64, 156, 52);
        dc.drawRectangle(42, 126, 156, 52);
        fitLabel(dc, 120, 78, 140, Graphics.FONT_SMALL, Graphics.FONT_XTINY,
                 _selectedSavedTrip.paused ? "RESUME" : "PAUSE", colorFg());
        fitLabel(dc, 120, 140, 140, Graphics.FONT_SMALL, Graphics.FONT_XTINY,
                 "RESET", colorFg());
        label(dc, 120, 196, Graphics.FONT_XTINY, "BACK TO CANCEL", accent());
    }

    function drawSavedTripResetConfirmation(dc) {
        fitLabel(dc, 120, 34, 150, Graphics.FONT_MEDIUM, Graphics.FONT_SMALL,
                 "RESET " + selectedTripLabel() + "?", colorFg());
        dc.setColor(accent(), Graphics.COLOR_TRANSPARENT);
        dc.drawRectangle(42, 88, 156, 62);
        fitLabel(dc, 120, 106, 140, Graphics.FONT_SMALL, Graphics.FONT_XTINY,
                 "TAP TO CONFIRM", colorFg());
        label(dc, 120, 178, Graphics.FONT_XTINY, "BACK TO CANCEL", accent());
    }

    function musicConfigured() {
        return HudConfig.MUSIC_URL.length() > 0 && HudConfig.MUSIC_TOKEN.length() > 0;
    }
    function parked() {
        // This is only a conservative motion gate, NOT proof the vehicle is parked.
        return fresh() && _speed != null && _speed < 0.5;
    }
    function isMusicPage() { return _page == MUSIC; }
    function isTripPage() { return _page == TRIP_SUMMARY; }
    function savedTripContext() { return _page == TRIP_SUMMARY && _selectedSavedTrip != null; }
    function holdTrip() {
        if (!savedTripContext()) { return false; }
        _optionsOpen = true;
        _resetConfirmAt = now();
        _holdArmed = true;
        WatchUi.requestUpdate();
        return true;
    }
    function menuTrip() {
        if (!savedTripContext()) { return false; }
        _optionsOpen = true;
        _resetConfirmAt = now();
        WatchUi.requestUpdate();
        return true;
    }
    function releaseTrip() {
        if (!_holdArmed) { return false; }
        _holdArmed = false;
        return true;
    }
    function cancelReset() {
        if (!_resetConfirm && !_optionsOpen) { return false; }
        _resetConfirm = false;
        _optionsOpen = false;
        WatchUi.requestUpdate();
        return true;
    }
    function confirmSavedTripReset() {
        _selectedSavedTrip.reset(fresh() && _quality >= Position.QUALITY_USABLE && _coords != null);
        _resetConfirm = false;
        WatchUi.requestUpdate();
    }
    function togglePage() {
        cancelReset();
        if (_page == MUSIC) { _page = DASH; }
        else if (musicConfigured() && parked()) { _page = MUSIC; }
        else { _light = !_light; }
        WatchUi.requestUpdate();
    }
    function nextDataPage() {
        cancelReset();
        if (_page == MUSIC || _page == TRIP_SUMMARY) { _page = DASH; }
        else { _page += 1; }
        WatchUi.requestUpdate();
    }
    function previousDataPage() {
        cancelReset();
        if (_page == MUSIC) { _page = DASH; }
        else if (_page == DASH) { _page = TRIP_SUMMARY; }
        else { _page -= 1; }
        WatchUi.requestUpdate();
    }
    function tap(x, y) {
        if (_holdArmed) {
            // Swallow the stray tap that can follow a hold release.
            WatchUi.requestUpdate();
            return;
        }
        if (_optionsOpen) {
            if (x >= 42 && x <= 198 && y >= 64 && y <= 116) {
                _selectedSavedTrip.setPaused(!_selectedSavedTrip.paused,
                    fresh() && _quality >= Position.QUALITY_USABLE && _coords != null);
                _optionsOpen = false;
            } else if (x >= 42 && x <= 198 && y >= 126 && y <= 178) {
                _optionsOpen = false;
                _resetConfirm = true;
                _resetConfirmAt = now();
            } else { _optionsOpen = false; }
            WatchUi.requestUpdate();
            return;
        }
        if (_resetConfirm) {
            if (x >= 42 && x <= 198 && y >= 88 && y <= 150) { confirmSavedTripReset(); }
            else { _resetConfirm = false; }
            WatchUi.requestUpdate();
            return;
        }
        if (_page == DASH) {
            if (y >= 175) { togglePage(); }
            else if (y <= 85) { _light = !_light; }
        } else if (_page == MUSIC) {
            if (y >= 182 || y < 55) { _page = DASH; }
            else if (parked() && y >= 58 && y < 110) {
                sendMusic(x < 120 ? "previous" : "next");
            } else if (parked() && y >= 118 && y < 170) {
                sendMusic(x < 120 ? "play" : "pause");
            }
        } else if (_page == TRIP_SUMMARY) {
            if (_selectedSavedTrip == null) { _selectedSavedTrip = _tripB; }
            else if (_selectedSavedTrip == _tripB) { _selectedSavedTrip = _tripC; }
            else { _selectedSavedTrip = null; }
        } else if (_page == GPS_HEADING || _page == ROAD_GRADE || _page == COUNTY) {
            togglePage();
        }
        WatchUi.requestUpdate();
    }
    function drawMusic(dc) {
        label(dc, 120, 22, Graphics.FONT_SMALL, "SPOTIFY", accent());
        button(dc, 30, 58, "PREV");
        button(dc, 124, 58, "NEXT");
        button(dc, 30, 118, "PLAY");
        button(dc, 124, 118, "PAUSE");
        label(dc, 120, 174, Graphics.FONT_XTINY, _musicMessage, colorFg());
        label(dc, 120, 199, Graphics.FONT_XTINY, "BACK TO HUD", accent());
    }
    function button(dc, x, y, name) {
        dc.setColor(accent(), Graphics.COLOR_TRANSPARENT);
        dc.drawRectangle(x, y, 86, 50);
        label(dc, x + 43, y + 12, Graphics.FONT_SMALL, name, colorFg());
    }
    function sendMusic(command) {
        if (!parked() || !musicConfigured() || _musicPending) { return; }
        if (!phone()) { _musicMessage = "PHONE OFF"; return; }
        if (now() - _lastMusicAt < 2) { return; }
        _lastMusicAt = now();
        _musicPending = true;
        _musicMessage = "SENDING";
        try {
            Communications.makeWebRequest(
                HudConfig.MUSIC_URL + "/v1/music/" + command, {},
                { :method => Communications.HTTP_REQUEST_METHOD_POST,
                  :headers => {"Authorization" => "Bearer " + HudConfig.MUSIC_TOKEN},
                  :responseType => Communications.HTTP_RESPONSE_CONTENT_TYPE_JSON },
                method(:onMusicResponse));
        } catch (e) {
            _musicPending = false;
            _musicMessage = "NET ERROR";
        }
    }
    function onMusicResponse(
        code as Lang.Number,
        data as Communications.ContentType or Null
    ) as Void {
        _musicPending = false;
        _musicMessage = code == 200 ? "COMMAND SENT" : "ERROR " + code.format("%d");
        if (_shown) { WatchUi.requestUpdate(); }
    }
}
