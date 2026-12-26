// Trip A, distance anchors, altitude filtering, grade, and climb. Pure logic:
// the view feeds GPS samples and timestamps, and reads totals back. It also
// forwards shared anchors and vertical samples to the saved trips.
class TripComputer {
    var _savedTrips;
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
    var _speed = null;

    // savedTrips is an Array of SavedTrip, fed in order.
    function initialize(savedTrips) {
        _savedTrips = savedTrips;
    }

    function started() { return _tripStartAt > 0; }
    function startAt() { return _tripStartAt; }
    function distance() { return _tripDistance; }
    function climb() { return _tripClimb; }
    function maxAltitude() { return _maxAlt; }
    function grade() { return _grade; }
    function ascentRate() { return _ascentRate; }
    function trend() { return _trend; }

    // True when the latest accepted altitude is from this fix and grade is ready.
    function gradeLive(fixAt) {
        return _filteredAltAt == fixAt && _altSamples >= 3 &&
            _grade != null && _ascentRate != null;
    }

    function absValue(n) { return n < 0 ? -n : n; }
    function maxValue(a, b) { return a > b ? a : b; }

    function breakContinuity() {
        _sampleCoords = null;
        _sampleAt = 0;
        _distanceCoords = null;
        _distanceAt = 0;
        _filteredAlt = null;
        _altSamples = 0;
        _filteredAltAt = 0;
        _climbAlt = null;
        breakSavedClimb();
        resetGrade();
    }

    function breakSavedClimb() {
        for (var i = 0; i < _savedTrips.size(); i += 1) { _savedTrips[i].breakClimb(); }
    }

    function advanceSavedAnchors(meters) {
        for (var i = 0; i < _savedTrips.size(); i += 1) { _savedTrips[i].advanceAnchor(meters); }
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

    // coords is [lat, lon] degrees, speed in m/s (or null), altitude in meters
    // (or null), usable is true for a usable-quality fix, sampleAt in seconds.
    function sample(coords, speed, altitude, usable, sampleAt) {
        _speed = speed;
        if (!usable || coords == null) {
            breakContinuity();
            return;
        }
        if (_tripStartAt == 0) { _tripStartAt = sampleAt; }
        for (var i = 0; i < _savedTrips.size(); i += 1) { _savedTrips[i].startClock(); }

        if (_sampleCoords == null) {
            rebaseTrip(coords, sampleAt);
            updateVertical(altitude, 0.0, sampleAt, false);
            return;
        }

        var elapsed = sampleAt - _sampleAt;
        var separation = Geo.distanceMeters(_sampleCoords, coords);
        if (elapsed <= 0 || elapsed > 8 || separation / elapsed > 75.0) {
            breakContinuity();
            rebaseTrip(coords, sampleAt);
            updateVertical(altitude, 0.0, sampleAt, false);
            return;
        }

        _sampleCoords = coords;
        _sampleAt = sampleAt;
        var acceptedMovement = false;
        if (_distanceCoords == null) {
            _distanceCoords = coords;
            _distanceAt = sampleAt;
            advanceSavedAnchors(0.0);
        } else {
            // A 5 m anchor prevents point-to-point GPS jitter from becoming distance.
            var anchorDistance = Geo.distanceMeters(_distanceCoords, coords);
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
                _distanceCoords = coords;
                _distanceAt = sampleAt;
            }
        }
        updateVertical(altitude, separation, sampleAt, acceptedMovement);
    }

    function updateVertical(rawAltitude, separation, sampleAt, acceptedMovement) {
        var stable = filterAltitude(rawAltitude, separation, sampleAt);
        if (!stable) {
            _climbAlt = null;
            breakSavedClimb();
            resetGrade();
            return;
        }

        if (_maxAlt == null || _filteredAlt > _maxAlt) { _maxAlt = _filteredAlt; }
        for (var i = 0; i < _savedTrips.size(); i += 1) {
            _savedTrips[i].vertical(_filteredAlt, acceptedMovement);
        }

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
}
