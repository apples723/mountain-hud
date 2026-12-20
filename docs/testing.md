# Testing and limitations

Verification status and known gaps. The simulator procedure is in [Trip Summary check](trip-summary-check.md).

## Check Trip Summary screen presses in the simulator

Before Trip C was added, both target simulators passed A/B switching and the two-step Trip B reset: tapping outside the box kept the recorded distance; tapping inside cleared B and left A intact. The [simulator procedure and results](trip-summary-check.md) include the expanded A/B/C checks, which have not yet been run. This does not verify physical-watch gestures, restore after a restart, or save-error recovery.

## Other checks

- A prior revision of the Garmin app was built successfully, sideloaded, and launched on a physical original vívoactive 3 (`vivoactive3`). The speed-display revision compiled successfully for both configured targets, and its dashboard footer was visually checked and confirmed readable. These prior results do not validate the added heading, grade, or trip pages, every dashboard behavior, physical vívoactive 3 Music (`vivoactive3m`) compatibility, or Spotify.
- The optional Spotify integration has not been tested end to end on the watch. Treat the watch controls, phone-backed request path, deployed bridge, OAuth flow, and real Spotify playback commands as unverified until tested together.
- Python bridge: run `cd spotify-bridge && python3 -m unittest -v` (standard library only). Tests mock Spotify, covering auth, allowed commands, rate limiting, HTTP method and error propagation. No real Spotify account was changed.
- Test GPS acquisition, moving heading, stationary heading suppression, GPS loss (e.g. tunnel), phone disconnect/reconnect, stale weather, theme changes, music command errors, and battery/charging before a permanent vehicle install. Verify layout readability by day and night.
- GPS readings and modeled temperatures are informational only. Do not use as a substitute for vehicle instruments. Mount clear of airbag deployment areas and driver sightlines; avoid direct sunlight/heat when parked.

[Back to README](../README.md)
