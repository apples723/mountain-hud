# GPS speed in the dashboard footer

The change replaces the dashboard tap instruction with rounded GPS speed in mph while preserving the dashboard’s existing theme and music interactions. It uses the established eight-second GPS freshness rule, so missing or stale speed renders as a placeholder rather than a retained measurement. The centered footer placement has now compiled for both configured targets and has been visually checked on the 240×240 dashboard. The documentation describes the behavior and keeps physical-device confirmation limited to the original vívoactive 3.

Watch for: No blocking concerns; **confirmed** validation covers compilation for both targets and the changed footer’s readability, while full dashboard behavior, physical vívoactive 3 Music compatibility, and Spotify remain explicitly unconfirmed.

**Verdict**: APPROVED

## High-level view

The display derives integer mph directly from Garmin’s meters-per-second speed using the required `2.236936` multiplier. The same `fresh()` predicate already used by the dashboard controls whether the measurement is shown, and a null speed or a fix older than eight seconds produces `-- MPH`.

The new label occupies the former instruction area at `(120, 198)` in `FONT_MEDIUM`, below the status line and divider. No input coordinates or routing methods changed, so the top theme tap, bottom theme/page action, music motion gate, music command regions, and automatic dashboard return retain their prior behavior.

The recorded builds succeeded for `vivoactive3` and `vivoactive3m`, and the user’s visual check found the footer readable without overlap or clipping. README language separates those current compile and visual results from the only confirmed physical build, sideload, and launch result, which remains the original `vivoactive3`; it does not claim physical `vivoactive3m` or Spotify validation.

<details>
<summary>Issues (0)</summary>

No actionable findings.

</details>

<details>
<summary>Details</summary>

## Shared GPS freshness prevents stale speed output

`drawDash()` formats speed only when `fresh()` is true and `_speed` is non-null. `fresh()` expires the current position after eight seconds, while invalid position updates reset `_fixAt` to zero, so GPS loss, an aged fix, and an unavailable speed all converge on `-- MPH`. The conversion multiplies `_speed` by `2.236936`, applies the existing integer-rounding helper, and adds the visible `MPH` unit, meeting the requested conversion without introducing a second freshness policy.

## Footer rendering remains separate from interaction routing

The speed label is centered at `y = 198`; the GPS/phone status remains at `y = 180` in `FONT_XTINY`, and the divider remains at `y = 174`. This confines the new content to the area freed by removing `TAP: THEME` / `TAP: MUSIC`, rather than displacing elevation, weather, or course content. Both target builds completed, and the recorded visual check of the updated 240×240 footer found no overlap or clipping.

Rendering the instruction was independent of input routing before the change. Dashboard taps at `y <= 85` still toggle the theme, taps at `y >= 175` still call `togglePage()`, and delegate page/select actions still use that same method. The existing `musicConfigured() && parked()` gate still controls entry to the music page, `tick()` still returns to the dashboard when `parked()` becomes false, and the music command touch regions are unchanged.

## Validation claims stay within the available evidence

The evidence records successful compilation for both configured device IDs, a successful simulator launch command, and a user visual check of the changed footer. The README retains the earlier physical original-vívoactive-3 build, sideload, and launch as the only hardware confirmation, and explicitly leaves physical `vivoactive3m`, Spotify, and broader dashboard behavior unverified.

No Monkey C automated suite exists, and none was added. The focused compile and visual evidence resolves the prior review’s only blocking concern without adding unrelated tests or refactoring.

</details>

<details>
<summary>File map</summary>

- `source/MountainHudView.mc` — replaces the footer instruction with fresh rounded mph or `-- MPH`.
- `README.md` — documents dashboard speed, volatile state, preserved interactions, and bounded validation status.
- `.kiro/steering/product.md` — adds speed and placeholder behavior to the dashboard contract.
- `.agents/tasks/speed-change-notes.md` — records before/after snippets, build results, layout evidence, and the visual check.

Git has no tracked baseline for a full diff. Review input came from the [change evidence](./speed-change-notes.md), live source, and edited documentation.

</details>
