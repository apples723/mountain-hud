# Trips A, B, and C

Swipe down from the dashboard to Trip Summary. Tap the face to cycle **A → B → C → A**. All three keep counting regardless of which one you view. The Road Grade page shows climb for the selected trip; switching trips does not change road grade or ascent rate. Each launch starts with A selected.

- **Trip A** is the current session. Its timer starts at the first usable GPS fix. It has no manual reset and starts over when the app process restarts.
- **Trips B and C** each keep distance, active time, climb, and maximum elevation across restarts. Their clocks start at the first usable fix after the app is shown and pause while it is hidden. Neither credits distance across a gap or restart. Both use the same GPS and elevation rules as A.
For example, reset B at the start of each day and C at the start of a road trip. Reopening the app starts a new A session without losing the day or road-trip totals.

- **Trip options (B or C):** Hold the selected trip's summary (or press Menu) to open the options screen with `PAUSE` (or `RESUME`) and `RESET`. Tapping outside the boxes, Back, changing page, or waiting 10 seconds closes it.
- **Pause B or C:** Tap `PAUSE` to freeze that trip's time, distance, climb, and maximum elevation. The title changes to `TRIP B PAUSED` or `TRIP C PAUSED`. The other trips keep counting. The paused state is saved, so it survives app restarts. `RESUME` restarts the timer at the next usable fix, and the paused stretch is not credited. Reset keeps the trip paused.
- **Reset B or C:** Tap `RESET` on the options screen, check the trip letter in the prompt, then tap inside `TAP TO CONFIRM`. Only that trip resets. Back, changing page, tapping outside the box, or waiting 10 seconds cancels. Without a fresh usable fix, the reset trip's timer waits for the next one.
- **Storage:** B keeps its existing `trip_b` record. C starts empty and uses `trip_c`. Each record contains only a format version and the totals, never coordinates or routes. An invalid record is ignored. Each trip saves about every 60 seconds and when hidden or stopped. If saving fails, the affected trip’s summary shows `SAVE ERROR` in place of maximum elevation until a checkpoint succeeds.

[Back to README](../README.md)
