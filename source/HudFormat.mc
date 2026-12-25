module HudFormat {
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
}
