# Privacy and data

What the app stores and sends.

Trips B and C store only totals on the watch, never coordinates or routes. Weather requests send GPS latitude/longitude (rounded to four decimals) to Open-Meteo via the Garmin Connect phone proxy. Set `WEATHER_ENABLED = false` in source/Config.mc before building if you do not want this. There is no weather API key for the documented noncommercial endpoint; see Open-Meteo's terms and attribution requirements.

While the County page is visible, county lookup sends the current latitude and longitude rounded to four decimal places to `geo.fcc.gov` through Garmin Connect. The watch keeps the sampled point and response in memory only. Set `COUNTY_ENABLED = false` in `source/Config.mc` before building to disable these requests independently of weather.

Spotify bridge receives a command only, not location. It holds a Spotify OAuth refresh token on your server, not on the device. The device PRG includes the limited bridge bearer token, which should be treated as recoverable by anyone with access to the executable. Rotate it if exposed. Never put your Spotify client secret into Monkey C or commit tokens to Git.

[Back to README](../README.md)
