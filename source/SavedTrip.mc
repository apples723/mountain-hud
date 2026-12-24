using Toybox.Application.Storage;
using Toybox.Lang;
using Toybox.System;

// Only the totals cross a process boundary. The view owns all GPS samples.
class SavedTrip {
    var _storageKey;
    var distance = 0.0d;
    var climb = 0.0d;
    var maximum = null;
    var saveError = false;
    var paused = false;

    var _seconds = 0;
    var _fractionMs = 0;
    var _clockAt = null;
    var _attemptAt;
    var _dirty = false;
    var _restorePending = true;
    var _distanceReady = false;
    var _climbAlt = null;
    var _climbDistance = 0.0d;

    function initialize(storageKey) {
        _storageKey = storageKey;
        _attemptAt = System.getTimer();
        restore();
    }

    function finite(n) {
        return (n instanceof Lang.Number || n instanceof Lang.Float || n instanceof Lang.Double) && n - n == 0;
    }

    function valid(r) {
        return r instanceof Lang.Dictionary && r["version"] instanceof Lang.Number && r["version"] == 1 &&
            finite(r["distance_m"]) && r["distance_m"] >= 0 && r["distance_m"] <= 1000000000 &&
            finite(r["climb_m"]) && r["climb_m"] >= 0 && r["climb_m"] <= 500000000 &&
            r["active_s"] instanceof Lang.Number && r["active_s"] >= 0 && r["active_s"] <= 1000000000 &&
            r.hasKey("max_elevation_m") && (r["max_elevation_m"] == null ||
                (finite(r["max_elevation_m"]) && r["max_elevation_m"] >= -1000 && r["max_elevation_m"] <= 20000));
    }

    function restore() {
        try {
            var r = Storage.getValue(_storageKey);
            if (r instanceof Lang.Dictionary && valid(r)) {
                distance += r["distance_m"];
                _climbDistance += r["distance_m"];
                climb += r["climb_m"];
                _seconds += r["active_s"];
                paused = r["paused"] == true;
                var alt = r["max_elevation_m"];
                if (alt != null && (maximum == null || alt > maximum)) { maximum = alt; }
            }
            _restorePending = false;
        } catch (e) {
            saveError = true;
        }
    }

    function started() {
        return _clockAt != null || _seconds > 0 || distance > 0.0 || climb > 0.0 || maximum != null;
    }

    function startClock() {
        if (!paused && _clockAt == null) { _clockAt = System.getTimer(); }
    }

    // Subtract nearby 32-bit timer readings before adding the remainder.
    function advanceClock(at) {
        if (_clockAt == null) { return; }
        var ms = (at - _clockAt) + _fractionMs;
        _clockAt = at;
        _seconds += ms / 1000;
        _fractionMs = ms % 1000;
        _dirty = true;
    }

    function seconds() {
        if (_clockAt == null) { return _seconds; }
        return _seconds + ((System.getTimer() - _clockAt) + _fractionMs) / 1000;
    }

    function tick(at) {
        advanceClock(at);
        if (at - _attemptAt >= 60000) { checkpoint(at); }
    }

    function close() {
        var at = System.getTimer();
        advanceClock(at);
        _clockAt = null;
        checkpoint(at);
    }

    // Pausing freezes time, distance, climb, and max elevation. Resuming
    // waits for the next usable fix and never credits the paused stretch.
    function setPaused(value, startNow) {
        if (value == paused) { return; }
        if (value) { advanceClock(System.getTimer()); _clockAt = null; }
        else if (startNow) { _clockAt = System.getTimer(); }
        paused = value;
        _climbAlt = null;
        _climbDistance = distance;
        _dirty = true;
        checkpoint(System.getTimer());
    }

    function checkpoint(at) {
        if (!_dirty && !saveError) { return; }
        _attemptAt = at;
        if (_restorePending) {
            restore();
            if (_restorePending) { return; }
        }
        try {
            Storage.setValue(_storageKey, {"version" => 1, "distance_m" => distance,
                "active_s" => _seconds, "climb_m" => climb, "max_elevation_m" => maximum,
                "paused" => paused});
            _dirty = false;
            saveError = false;
        } catch (e) {
            saveError = true;
        }
    }

    // Without a fresh usable fix the clock waits for the next one.
    function reset(startNow) {
        distance = 0.0d;
        climb = 0.0d;
        maximum = null;
        _seconds = 0;
        _fractionMs = 0;
        _clockAt = (startNow && !paused) ? System.getTimer() : null;
        _climbAlt = null;
        _climbDistance = 0.0d;
        _distanceReady = false;
        _restorePending = false;
        _dirty = true;
        checkpoint(System.getTimer());
    }

    // A reset between shared anchors must not credit the crossing segment.
    function advanceAnchor(meters) {
        if (_distanceReady && !paused) { distance += meters; }
        _distanceReady = true;
    }

    function breakClimb() { _climbAlt = null; }

    function vertical(alt, moving) {
        if (paused) { return; }
        if (maximum == null || alt > maximum) { maximum = alt; }
        if (!moving) { return; }
        if (_climbAlt != null) {
            if (distance - _climbDistance < 30.0) { return; }
            var rise = alt - _climbAlt;
            if (rise >= 3.0) { climb += rise; }
            else if (rise > -3.0) { return; }
        }
        _climbAlt = alt;
        _climbDistance = distance;
    }
}
