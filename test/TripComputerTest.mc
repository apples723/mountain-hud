using Toybox.Application.Storage;
using Toybox.Lang;
using Toybox.Test;

// Distance, climb and altitude totals only. The saved trips use test-only storage keys so simulator data in
// trip_b and trip_c is never touched.
module TripTestKit {
    const KEY_B = "test_trip_b";
    const KEY_C = "test_trip_c";
    const METERS_PER_DEGREE = 111194.93d;
    const START_AT = 1000;

    function clean() {
        Storage.deleteValue(KEY_B);
        Storage.deleteValue(KEY_C);
    }

    // [lat, lon] degrees as Position.Location.toDegrees() returns, Doubles.
    function point(northMeters, eastDegrees) {
        return [40.0d + northMeters / METERS_PER_DEGREE, -105.0d + eastDegrees];
    }

    function meters(a, b) { return Geo.distanceMeters(a, b); }

    function near(actual, expected) {
        var diff = actual - expected;
        return (diff < 0 ? -diff : diff) < 0.01;
    }
}

// Roughly 1 m of jitter around one point at a near-zero speed adds no distance.
(:test)
function tripStationaryJitterAddsNoDistance(logger as Test.Logger) as Lang.Boolean {
    TripTestKit.clean();
    var b = new SavedTrip(TripTestKit.KEY_B);
    var c = new SavedTrip(TripTestKit.KEY_C);
    var a = new TripComputer([b, c]);
    var lat = [0.00001d, 0.0d, -0.00001d, 0.0d];
    var lon = [0.0d, 0.00001d, 0.0d, -0.00001d];
    var base = TripTestKit.point(0.0d, 0.0d);
    for (var i = 0; i < 60; i += 1) {
        var p = [base[0] + lat[i % 4], base[1] + lon[i % 4]];
        a.sample(p, 0.3, 1000.0, true, TripTestKit.START_AT + i);
    }
    var ok = a.distance() == 0.0 && b.distance == 0.0 && c.distance == 0.0;
    TripTestKit.clean();
    Test.assertMessage(ok, "Jitter produced distance A=" + a.distance() + " B=" + b.distance +
                       " C=" + c.distance);
    return true;
}

// A gap longer than 8 s breaks continuity, so the segment across it is not counted.
// The crossing segment is 200 m in 10 s (20 m/s, matching the reported speed), so
// only the elapsed > 8 rule excludes it.
(:test)
function tripGpsGapExcludesGapSegment(logger as Test.Logger) as Lang.Boolean {
    TripTestKit.clean();
    var b = new SavedTrip(TripTestKit.KEY_B);
    var c = new SavedTrip(TripTestKit.KEY_C);
    var a = new TripComputer([b, c]);
    var expected = 0.0d;
    var previous = null;
    // 10 samples at 20 m/s, then a 10 s gap with the position 200 m further on.
    for (var i = 0; i < 10; i += 1) {
        var p = TripTestKit.point(20.0d * i, 0.0d);
        a.sample(p, 20.0, 1000.0, true, TripTestKit.START_AT + i);
        if (previous != null) { expected += TripTestKit.meters(previous, p); }
        previous = p;
    }
    previous = null;
    for (var j = 0; j < 10; j += 1) {
        var q = TripTestKit.point(380.0d + 20.0d * j, 0.0d);
        a.sample(q, 20.0, 1000.0, true, TripTestKit.START_AT + 19 + j);
        if (previous != null) { expected += TripTestKit.meters(previous, q); }
        previous = q;
    }
    var ok = TripTestKit.near(a.distance(), expected) && TripTestKit.near(b.distance, expected) &&
        TripTestKit.near(c.distance, expected);
    var gapped = a.distance();
    TripTestKit.clean();
    Test.assertMessage(ok, "Gap total " + gapped + " expected " + expected);
    return true;
}

// A 100 m jump in 1 s (above 75 m/s) breaks continuity. Over the 2 s since the
// anchor it averages 50.5 m/s and matches the reported 50 m/s, so only the
// separation / elapsed > 75 rule excludes it.
(:test)
function tripImpossibleJumpExcludesSegment(logger as Test.Logger) as Lang.Boolean {
    TripTestKit.clean();
    var b = new SavedTrip(TripTestKit.KEY_B);
    var c = new SavedTrip(TripTestKit.KEY_C);
    var a = new TripComputer([b, c]);
    a.sample(TripTestKit.point(0.0d, 0.0d), 50.0, 1000.0, true, TripTestKit.START_AT);
    a.sample(TripTestKit.point(1.0d, 0.0d), 50.0, 1000.0, true, TripTestKit.START_AT + 1);
    var jump = TripTestKit.point(101.0d, 0.0d);
    a.sample(jump, 50.0, 1000.0, true, TripTestKit.START_AT + 2);
    var p3 = TripTestKit.point(151.0d, 0.0d);
    var p4 = TripTestKit.point(201.0d, 0.0d);
    a.sample(p3, 50.0, 1000.0, true, TripTestKit.START_AT + 3);
    a.sample(p4, 50.0, 1000.0, true, TripTestKit.START_AT + 4);
    var expected = TripTestKit.meters(jump, p3) + TripTestKit.meters(p3, p4);
    var ok = TripTestKit.near(a.distance(), expected) && TripTestKit.near(b.distance, expected) &&
        TripTestKit.near(c.distance, expected);
    var message = "Jump total A=" + a.distance() + " B=" + b.distance + " C=" + c.distance +
        " expected " + expected;
    TripTestKit.clean();
    Test.assertMessage(ok, message);
    return true;
}

// Resetting B between anchors drops the segment that crossed the reset. C keeps counting.
(:test)
function tripResetBetweenAnchorsSkipsCrossingSegment(logger as Test.Logger) as Lang.Boolean {
    TripTestKit.clean();
    var b = new SavedTrip(TripTestKit.KEY_B);
    var c = new SavedTrip(TripTestKit.KEY_C);
    var a = new TripComputer([b, c]);
    var all = 0.0d;
    var afterCrossing = 0.0d;
    var previous = null;
    for (var i = 0; i < 10; i += 1) {
        if (i == 5) { b.reset(false); }
        var p = TripTestKit.point(20.0d * i, 0.0d);
        a.sample(p, 20.0, 1000.0, true, TripTestKit.START_AT + i);
        if (previous != null) {
            var d = TripTestKit.meters(previous, p);
            all += d;
            // Segment 4 to 5 crossed the reset. Segments 5 to 6 and later count for B.
            if (i >= 6) { afterCrossing += d; }
        }
        previous = p;
    }
    var ok = TripTestKit.near(a.distance(), all) && TripTestKit.near(c.distance, a.distance()) &&
        TripTestKit.near(b.distance, afterCrossing) && b.distance < c.distance;
    var message = "A=" + a.distance() + " B=" + b.distance + " C=" + c.distance +
        " expected all=" + all + " B=" + afterCrossing;
    TripTestKit.clean();
    Test.assertMessage(ok, message);
    return true;
}

// Altitude noise of 1 m on a flat road adds no climb, and the maximum stays inside the noise.
(:test)
function tripFlatRoadNoiseAddsNoClimb(logger as Test.Logger) as Lang.Boolean {
    TripTestKit.clean();
    var b = new SavedTrip(TripTestKit.KEY_B);
    var c = new SavedTrip(TripTestKit.KEY_C);
    var a = new TripComputer([b, c]);
    for (var i = 0; i < 60; i += 1) {
        var alt = (i % 2 == 0) ? 1000.0 : 1001.0;
        a.sample(TripTestKit.point(20.0d * i, 0.0d), 20.0, alt, true, TripTestKit.START_AT + i);
    }
    var maxAlt = a.maxAltitude();
    var ok = a.distance() > 1000.0 && a.climb() == 0.0 && b.climb == 0.0 && c.climb == 0.0 &&
        maxAlt != null && maxAlt >= 999.99 && maxAlt <= 1001.01;
    var message = "Flat climb A=" + a.climb() + " B=" + b.climb + " C=" + c.climb + " max=" + maxAlt;
    TripTestKit.clean();
    Test.assertMessage(ok, message);
    return true;
}

// A steady 10% ascent (2 m per 20 m) accumulates climb. The filtered altitude lags
// the raw 1118 m final reading by about 8 m, so the ranges below are wide.
(:test)
function tripSteadyAscentAccumulatesClimb(logger as Test.Logger) as Lang.Boolean {
    TripTestKit.clean();
    var b = new SavedTrip(TripTestKit.KEY_B);
    var c = new SavedTrip(TripTestKit.KEY_C);
    var a = new TripComputer([b, c]);
    var lastAt = TripTestKit.START_AT;
    for (var i = 0; i < 60; i += 1) {
        lastAt = TripTestKit.START_AT + i;
        a.sample(TripTestKit.point(20.0d * i, 0.0d), 20.0, 1000.0 + 2.0 * i, true, lastAt);
    }
    var grade = a.grade();
    var maxAlt = a.maxAltitude();
    var ok = a.climb() >= 80.0 && a.climb() <= 118.0 &&
        TripTestKit.near(b.climb, a.climb()) && TripTestKit.near(c.climb, a.climb()) &&
        maxAlt != null && maxAlt >= 1100.0 && maxAlt <= 1118.0 &&
        grade != null && grade >= 7.0 && grade <= 11.0 && a.gradeLive(lastAt);
    var message = "Ascent climb A=" + a.climb() + " B=" + b.climb + " C=" + c.climb +
        " max=" + maxAlt + " grade=" + grade;
    TripTestKit.clean();
    Test.assertMessage(ok, message);
    return true;
}

// One 50 m altitude spike is rejected (limit is 10 m), so the maximum stays at 1000 m.
(:test)
function tripAltitudeSpikeIsRejected(logger as Test.Logger) as Lang.Boolean {
    TripTestKit.clean();
    var b = new SavedTrip(TripTestKit.KEY_B);
    var c = new SavedTrip(TripTestKit.KEY_C);
    var a = new TripComputer([b, c]);
    for (var i = 0; i < 20; i += 1) {
        var alt = (i == 8) ? 1050.0 : 1000.0;
        a.sample(TripTestKit.point(20.0d * i, 0.0d), 20.0, alt, true, TripTestKit.START_AT + i);
    }
    var maxAlt = a.maxAltitude();
    var ok = maxAlt != null && maxAlt >= 999.99 && maxAlt <= 1000.01 &&
        b.maximum != null && b.maximum <= 1000.01 && a.climb() == 0.0;
    var message = "Spike max A=" + maxAlt + " B=" + b.maximum + " climb=" + a.climb();
    TripTestKit.clean();
    Test.assertMessage(ok, message);
    return true;
}
