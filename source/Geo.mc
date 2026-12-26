using Toybox.Math;

module Geo {
    // Haversine distance in meters between two [lat, lon] degree arrays.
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
}
