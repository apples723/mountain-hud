# Check Trip Summary screen presses

Use the Garmin simulator to test the full input path. Calling `MountainHudView.tap()` directly skips the device's gesture mapping, which caused the original regression. Both supported profiles map a face tap to Select and a hold to Menu. As Garmin's [BehaviorDelegate reference](https://developer.garmin.com/connect-iq/api-docs/Toybox/WatchUi/BehaviorDelegate.html) explains, handling the mapped behavior suppresses the raw input callback. `MountainHudDelegate.onSelect()` returns `false` so `onTap()` receives the coordinates once.

## Procedure

[Build and launch the app](setup.md#build-and-simulate) once for `vivoactive3` and once for `vivoactive3m`. Leave Spotify unconfigured. Use disposable simulator trip data: these checks clear both saved trips.

1. From the dashboard, drag **down** on the face to reach `TRIP A DISTANCE`. Click the center of the **face**, not the side button. Check that the title changes to `TRIP B DISTANCE` without changing the theme or leaving the page. Click again for C, then A, then B.
2. Under **Settings > Set GPS Quality**, choose **Usable**. Open **Simulation > Activity Data**, choose **Data Simulation**, and press play. Once all three trips have accumulated distance (about a minute), pause playback, close the dialog, and wait 10 seconds for the fix to go stale. Note the nonzero B distance so an accidental reset will be visible.
3. Hold the center of the face for about a second and release. `RESET TRIP B?` should stay on screen after release. Within 10 seconds, click **above** `TAP TO CONFIRM`. The prompt should close with B still selected and its distance unchanged.
4. Hold and release again. This time click **inside** `TAP TO CONFIRM`. B should show `--` for distance with no fresh fix. Tap through C and A. Both should retain their accumulated distance.
5. Resume movement until B has accumulated distance again. Pause and wait for the fix to go stale. Select C, open `RESET TRIP C?`, and confirm. Verify C clears while A and B retain their distance. On Road Grade, check the climb label matches the selected trip.
6. Resume movement until C has a nonzero distance distinct from B. Note both totals, stop simulated GPS, then exit and relaunch without clearing storage. Verify A starts fresh and B and C each restore their own totals.

## Recorded result

For the earlier A/B-only procedure at `e91f0d4`, builds made with SDK 9.3.1 passed this check in the SDK 9.3.0 simulator. The outside tap preserved 0.3 mi on `vivoactive3` (API 3.1.6) and 0.4 mi on `vivoactive3m` (API 3.2.0). The inside tap cleared only B. The simulated side button did not change the selected trip or theme.

The expanded A/B/C procedure has not yet been run. When running it, also hold (or press Menu) while `TAP TO CONFIRM` is showing: the confirmation should stay and its 10-second timer restart, and a tap shortly after the hold release is ignored for about 2 seconds. A later tap inside the box should reset and a tap outside should cancel, with no pause or resume side effect. The overlay state and button hit-test code was refactored after that, so the A/B/C procedure must be rerun on both profiles. It has not been run for this refactor. For everyday controls and storage behavior, see [Trips A, B, and C](trips.md).

[Back to README](../README.md)
