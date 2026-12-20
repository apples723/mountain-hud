# Trip A and Trip B

Trip Summary behavior, Trip B persistence, saving, and reset. Page navigation is covered in [Dashboard and data pages](usage.md).

The Trip Summary page shows one trip at a time, labeled `TRIP A DISTANCE` or `TRIP B DISTANCE`. The app opens on Trip A each launch. The selection is not saved.

- **Switch trips:** tap the Trip Summary face once to switch trips. The title changes between `TRIP A DISTANCE` and `TRIP B DISTANCE`; the theme stays the same. The side button is not the trip switch.
- **Road grade page:** the climb column is labeled `TRIP A CLIMB` or `TRIP B CLIMB` and follows the trip selected on the Trip Summary page. Road grade and ascent rate are not affected.
- **Trip A:** memory-only, as described in [Dashboard and data pages](usage.md). It has no reset control and starts over when the app process restarts.
- **Trip B:** uses the same distance, climb, and maximum elevation rules as Trip A, but its totals survive app restarts. Only these aggregates are stored (in Connect IQ `Application.Storage`, key `trip_b`): a format version, distance, active seconds, climb, and maximum elevation (empty until known). No coordinates, routes, or per-sample data are stored. A stored record that fails validation is ignored.
- **Trip B timer:** counts only while the app is visible, and starts at the first usable GPS fix after the app is shown. Unlike Trip A, it does not count time while the app is hidden. Distance is not credited across a gap or restart.
- **Saving:** Trip B checkpoints about every 60 seconds while the app runs, and again when the app is hidden or stopped. If a save fails, the selected Trip B summary replaces the `MAX ELEV` line with `TRIP B SAVE ERROR`, and the app retries at the next checkpoint. The warning clears after a successful save.
- **Reset Trip B:** touch and hold the Trip B summary (or press Menu) to open the `RESET TRIP B?` confirmation, then tap inside the `TAP TO CONFIRM` box to zero Trip B. Back, changing page, tapping outside the box, or waiting 10 seconds cancels without resetting. Holding on Trip A does nothing. If no fresh usable GPS fix is available at reset, the Trip B timer waits for the next fix.

[Back to README](../README.md)
