using Toybox.Application.Storage;
using Toybox.Lang;
using Toybox.Test;

// Totals only. The saved trips use test-only storage keys so simulator data in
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
(:test)
function tripGpsGapExcludesGapSegment(logger as Test.Logger) as Lang.Boolean {
    TripTestKit.clean();
    var b = new SavedTrip(TripTestKit.KEY_B);
    var c = new SavedTrip(TripTestKit.KEY_C);
    var a = new TripComputer([b, c]);
    var expected = 0.0d;
    var previous = null;
    // 10 samples at 20 m/s, then a 10 s gap with the position 420 m further on.
    for (var i = 0; i < 10; i += 1) {
        var p = TripTestKit.point(20.0d * i, 0.0d);
        a.sample(p, 20.0, 1000.0, true, TripTestKit.START_AT + i);
        if (previous != null) { expected += TripTestKit.meters(previous, p); }
        previous = p;
    }
    previous = null;
    for (var j = 0; j < 10; j += 1) {
        var q = TripTestKit.point(600.0d + 20.0d * j, 0.0d);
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
