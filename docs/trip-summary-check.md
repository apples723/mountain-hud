# Check Trip Summary screen presses

Use the Garmin simulator to test the full input path. Calling `MountainHudView.tap()` directly skips the device's gesture mapping, which caused the original regression. Both supported profiles map a face tap to Select and a hold to Menu. As Garmin's [BehaviorDelegate reference](https://developer.garmin.com/connect-iq/api-docs/Toybox/WatchUi/BehaviorDelegate.html) explains, handling the mapped behavior suppresses the raw input callback. `MountainHudDelegate.onSelect()` returns `false` so `onTap()` receives the coordinates once.

## Procedure

[Build and launch the app](../README.md#build-and-simulate) once for `vivoactive3` and once for `vivoactive3m`. Leave Spotify unconfigured. Use disposable simulator trip data: step 4 clears Trip B.

1. From the dashboard, drag **down** on the face to reach `TRIP A DISTANCE`. Click the center of the **face**, not the side button. Check that the title changes to `TRIP B DISTANCE` without changing the theme or leaving the page. Click again for A, then again for B.
2. Under **Settings > Set GPS Quality**, choose **Usable**. Open **Simulation > Activity Data**, choose **Data Simulation**, and press play. Once both trips have accumulated distance (about a minute), pause playback, close the dialog, and wait 10 seconds for the fix to go stale. Note the nonzero B distance so an accidental reset will be visible.
3. Hold the center of the face for about a second and release. `RESET TRIP B?` should stay on screen after release. Within 10 seconds, click **above** `TAP TO CONFIRM`. The prompt should close with B still selected and its distance unchanged.
4. Hold and release again. This time click **inside** `TAP TO CONFIRM`. B should show `--` for distance with no fresh fix. Click once to switch to A and check that A still shows its accumulated distance. Drag **up** to return to the dashboard.

## Recorded result

At `e91f0d4`, builds made with SDK 9.3.1 passed this check in the SDK 9.3.0 simulator. The outside tap preserved 0.3 mi on `vivoactive3` (API 3.1.6) and 0.4 mi on `vivoactive3m` (API 3.2.0). The inside tap cleared only B. The simulated side button did not change the selected trip or theme.

This check does not cover physical-watch input, Trip B restore after a restart, recovery from a save error, or live Spotify playback. For everyday controls and storage behavior, see [Trip A and Trip B](../README.md#trip-a-and-trip-b).

[Back to README](../README.md)
