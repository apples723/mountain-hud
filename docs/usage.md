# Dashboard and data pages

Watch controls, page navigation, and how each data page computes its values. Trip A and Trip B have their own page: [Trip A and Trip B](trips.md).

## Dashboard usage

- Launch and wait for a GPS fix. Heading appears only while the fix is no more than eight seconds old, speed is at least 2 m/s (~4.5 mph), and GPS course is available.
- Swipe up on the face to cycle dashboard → GPS heading → road grade → county → trip summary → dashboard. Swipe down to move backward. The four dots represent only the GPS heading, road grade, county, and trip summary pages.
- Tap the top of the dashboard to change the day/night theme. Tapping the middle does nothing.
- Tap the bottom of the dashboard, or anywhere on GPS heading, road grade, or county, to open Spotify when its bridge is configured and the motion gate is open. Otherwise the tap changes the theme.
- Spotify is outside the data-page cycle. Back, a page gesture, or its existing top/bottom exit regions return to the dashboard. It also returns automatically if the fresh-fix, below-0.5-m/s motion gate closes.
- A connected iPhone with internet and Garmin Connect enables weather requests. Displayed weather is a model estimate from the coordinate sampled at the time of the request, not a thermometer reading.
- Leaving the app disables its continuous GPS and timer. Trip A values remain only while the app process remains alive, coordinate and elevation continuity restart on return, and Trip A elapsed time continues. Trip B stops its clock when the app is hidden or stopped and saves its totals. The watch screen is memory-in-pixel; test its backlight settings for evening use and test continuous operation while charging before mounting. Some Garmin device/USB combinations enter charging/transfer modes; this project can't override firmware behavior.

## Added-page metrics

- **GPS heading:** shows the same GPS course-over-ground rule as the dashboard. A stale fix shows `ACQUIRING`, movement below 2 m/s shows `STATIONARY`, and unavailable course shows `NO COURSE`; old angles are not retained as live values.
- **County:** shows the U.S. county name and state abbreviation above signed latitude and longitude in decimal degrees, speed in mph, GPS course, and local watch time (24-hour). The county comes from an FCC lookup through the connected phone. While this page is visible, the app checks again after moving 50 m or after five minutes, with at least 15 seconds between attempts. The name can lag near boundaries; it is hidden beyond 500 m from the sampled point. GPS readings and time still work when the lookup is offline or unavailable.
- **Road grade and ascent rate:** use only fresh, usable GPS samples and an altitude exponential moving average that must receive three accepted samples. Grade is calculated after at least 30 m of accepted horizontal travel and five seconds. Elevation changes smaller than 1.5 m in that window count as level. Windows beyond ±30% grade or ±3,000 ft/min are rejected, and accepted outputs are smoothed, so the display intentionally lags and shows placeholders when data or travel is insufficient.
- **Trip climb:** never decreases. It adds a filtered rise only after at least 3 m of rise over at least 30 m of accepted travel, and rebases after a fall meeting the same thresholds. This hysteresis prevents small elevation jitter from becoming climb.
- **Trip summary:** shows either Trip A or Trip B (see [Trip A and Trip B](trips.md)). Trip A starts at the first usable GPS fix. Distance uses 5 m anchors and accepts only plausible fresh-fix movement; samples separated by more than eight seconds or implying more than 75 m/s break continuity without adding a connecting segment. Elapsed time includes stops, average speed is accepted distance divided by all elapsed time, and maximum elevation uses stable filtered altitude. Trip A values are memory-only and reset when the app process restarts.

[Back to README](../README.md)
