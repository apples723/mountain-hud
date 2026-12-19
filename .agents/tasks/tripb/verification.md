# Trip B implementation verification

## Scope reviewed

The live workspace implementation was checked against `requirements.md` and `plan.md`. The scoped implementation consists of:

- `source/MountainHudView.mc`: Trip B restore/save logic, visible-session timing, shared distance fan-out, independent climb/reset boundaries, selectable Trip A/B rendering, reset confirmation, and input-facing view methods.
- `source/MountainHudApp.mc`: retained view reference, stop-time flush, and hold/release/Menu/Back routing.
- `README.md`: user controls, timing and persistence behavior, warning semantics, privacy boundary, and validation caveats.
- `.kiro/steering/product.md`: the precise Trip B persistence exception and lifecycle.
- `.kiro/steering/tech.md`: reviewed; no conflicting persistence statement required a change.

No manifest, configuration, resource, Spotify bridge, permission, or dependency change was made.

## Persisted schema and cadence

The sole storage value uses string key `trip_b` and schema version `1`. It is one dictionary containing exactly:

- `"v"`: `1`
- `"started"`: Boolean
- `"distance_m"`: nonnegative Number/Float, at most 1,000,000,000 m
- `"active_s"`: nonnegative integral Number, at most 1,000,000,000 s
- `"climb_m"`: nonnegative Number/Float, at most 500,000,000 m
- `"max_elevation_m"`: null or Number/Float from -1,000 through 20,000 m

Missing storage loads as a clean empty Trip B. Wrong schema, wrong/missing/extra fields, wrong types, non-finite or out-of-range values, and inconsistent `started == false` aggregates load as empty repair-pending state. Read and write exceptions are caught. No coordinates, route points, GPS samples/anchors, timestamps, weather, Trip A, selection, confirmation, page/theme state, music data, or secrets are stored.

While a visible timing segment is open, a checkpoint is attempted about every 60 seconds. The checkpoint snapshot includes the effective open-segment time without mutating the finalized base. Hide/stop folds the segment into the base once and clears its start before flushing, so `onHide` followed by `onStop` does not add the segment twice. Reset saves immediately. Failed writes retain cleared/current in-memory state, keep the dirty/error flags, and retry no faster than the checkpoint interval during normal ticking; a stop may retry a failed hide flush.

## Source-level review

### API 3.1 compatibility

- `Toybox.Application.Storage` is documented from API 2.4, below the manifest floor of 3.1. The implementation uses only string storage keys and a compact dictionary value.
- `BehaviorDelegate` inherits the basic touch callbacks from `InputDelegate`; the implementation routes `onTap`, `onHold`, and `onRelease`, plus behavior-level `onMenu`, without adding a menu API or permission.
- New numeric storage checks use `Lang.Number` and `Lang.Float`; no new `Lang.Long` or `Lang.Double` dependency was introduced. The pre-existing weather response check remains unchanged.
- Storage and input references: [Application.Storage](https://developer.garmin.com/connect-iq/api-docs/Toybox/Application/Storage.html), [InputDelegate](https://developer.garmin.com/connect-iq/api-docs/Toybox/WatchUi/InputDelegate.html), and [BehaviorDelegate](https://developer.garmin.com/connect-iq/api-docs/Toybox/WatchUi/BehaviorDelegate.html).

Content was rephrased for compliance with licensing restrictions.

### Null and type safety

- Restore checks dictionary type and exact field set before indexing values.
- Nullable maximum elevation is handled without numeric operations until non-null.
- Trip B time, distance, average speed, climb, and maximum displays retain placeholders before the first usable fix or when a value is unavailable.
- A reset with a fresh usable fix opens a new zero-time segment; a stale/missing fix leaves Trip B unstarted until the next usable fix.
- Storage failures never replace the current in-memory accumulator with stale stored data.

### Timing and reset isolation

- `tripBActiveSecondsAt(at)` computes finalized seconds plus the nonnegative current segment delta but does not alter either field.
- `finishTripBSession(at)` folds and clears the segment exactly once. A later stop sees no open segment.
- Stops and temporary GPS loss leave the visible timing segment open. Hide/stop closes it, and show waits for a new usable fix.
- The shared distance-anchor generation is captured before anchor advancement. Reset records the current generation, so Trip A receives a pending pre-reset segment while Trip B skips it; the following accepted generation is eligible.
- Trip B has its own climb altitude/distance reference. Continuity breaks, hide/show, restore, and reset rebase that reference without changing Trip A or shared grade/ascent state.
- Trip B maximum elevation is updated only from the stable filtered altitude and remains null immediately after reset until a later qualifying sample.

### Input ordering and layout

- Trip Summary taps switch A/B and do not change the theme. Hardware Select still follows the existing theme/Spotify path.
- Raw hold arms release suppression; the following release is consumed. Menu behavior opens the same confirmation without raw-release state. Both return false outside the Trip B summary context.
- Confirmation requires a later tap inside inclusive coordinates x=42..198 and y=88..150. Outside taps, Back, page navigation, hide, or a 10-second timeout cancel safely.
- Confirmation geometry and labels use the 240×240 round-safe coordinates from the plan. Trip labels use fitted text. Trip B removes fractional distance at 1,000 miles and uses a third `FONT_XTINY` fallback for long values without slicing digits.

## Commands and results

- Garmin prerequisite check: **compiler unavailable** (`monkeyc` was not on `PATH` and `MONKEYC` was not configured); **external signing key unavailable** (`GARMIN_KEY` was not configured to an existing path outside the repository).
- `./build.sh vivoactive3`: **not run; prerequisites unavailable**.
- `./build.sh vivoactive3m`: **not run; prerequisites unavailable**.
- `git diff --check -- source/MountainHudView.mc source/MountainHudApp.mc README.md .kiro/steering/product.md .kiro/steering/tech.md`: **passed**, no whitespace errors.
- Spotify bridge tests: **not run**, because no bridge file changed.

No existing PRG was used as build evidence. Neither current `vivoactive3m` compatibility nor end-to-end Spotify behavior is claimed as validated.

## Manual test matrix

All runtime rows remain pending because the Connect IQ compiler/profiles, simulator run, and physical-device run were unavailable in this environment. Execute simulator rows on both 240×240 targets where possible and repeat touch/layout/lifecycle-critical rows on the original physical vívoactive 3.

| Scenario | Exact action | Expected result | Status |
|---|---|---|---|
| Empty first launch/no fix | Clear only the app simulator object store, launch, and inspect/select Trip B before any usable fix. | Selection starts on A; B shows placeholders with zero aggregates untimed; missing storage causes no warning or crash. | Pending simulator/device |
| First usable fix and stop | Obtain a usable fix, then remain stationary for at least two minutes. | A and B start together; B time advances through the stop; filtered distance stays stable; writes occur about once per 60 seconds, not per sample/tick. | Pending simulator/device |
| Brief and extended GPS loss | After timing starts, remove GPS for less than and then more than eight seconds; restore it without hiding. | B time continues; stale live fields hide; no distance/climb bridges the continuity gap; grade/ascent reacquire normally. | Pending simulator/device |
| Hide/show exclusion | Note B time, hide for a measured interval, show, and wait before supplying a usable fix. | Hide finalizes/saves; hidden and pre-fix time is excluded from B; B resumes at first usable fix; A retains process-lifetime elapsed semantics. | Pending simulator/device |
| Hide then stop idempotence | Hide and then terminate normally without showing again; relaunch. | Stored B time contains the visible segment once, with no hidden interval or double count. | Pending simulator/device |
| Normal relaunch | Accumulate all B metrics, close normally, and relaunch. | B aggregates restore; A and selection reset to A; B climb/max runtime anchors are not restored and rebase before additions. | Pending simulator/device |
| Watch restart | Save B, restart the watch, launch, and reacquire GPS. | Aggregates restore; closed/reboot time is excluded; a new segment starts only at first usable fix. | Pending physical device |
| Periodic crash recovery | Track for more than one checkpoint, then terminate or power-cycle without normal hide/stop. | Restore loses no more than about the latest 60-second interval; the one-value schema is intact. | Pending simulator/device |
| Malformed snapshots | In simulator-only storage, seed missing/extra keys, wrong version/container/value types, negatives, NaN/out-of-range values, false-with-nonzero values, and valid null maximum one at a time. | Invalid records never crash, load empty with repair warning pending, and are replaced by exactly six valid fields on a successful save; valid null maximum restores. | Pending simulator |
| Write failure/retry | Force a full/unwritable simulator store, trigger a save, restore writes, and wait one retry interval. | In-memory B continues; selected B summary shows `TRIP B SAVE ERROR`; retries are rate-limited; later success clears the warning without losing current aggregates. | Pending simulator |
| Reset between anchors | Move less than the shared 5 m anchor threshold, reset B, complete that anchor, then complete one later accepted anchor. | A receives the pending segment; B skips the segment whose anchor began before reset and accepts the following generation. | Pending simulator/device |
| Reset during climb window | Build a partial B climb window, reset, then continue uphill. | A climb/hysteresis remains unchanged; B does not count rise across reset and rebases its own 3 m/30 m window. | Pending simulator/device |
| Reset with/without fresh fix | Confirm once with a fresh usable fix and once after fix staleness/loss. | Fresh reset starts B immediately at zero with null maximum; stale reset waits for the next usable fix; both attempt an immediate save. | Pending simulator/device |
| Trip selection | Tap Trip Summary repeatedly, then navigate to Road Grade in both themes. | A/B labels and values switch together; both accumulate in the background; summary tap does not change theme; labels fit. | Pending simulator/device |
| Touch hold/release | Select B, hold, and release over the confirmation rectangle. | Overlay opens; release is consumed; no reset, trip toggle, or theme toggle occurs. | Pending simulator and physical device |
| Menu-mapped hold | Trigger Menu behavior on selected B summary and on every other page/A selection. | B summary opens confirmation; every other context returns false/preserves system behavior and does not reset. | Pending simulator and physical device |
| Long hold on A | Hold/release and invoke Menu while A is selected. | No confirmation or reset; later normal controls behave as before. | Pending simulator/device |
| Confirm target/outside tap | Open confirmation and tap outside; reopen, release, then tap inside x=42..198/y=88..150. | Outside tap cancels; distinct inside tap clears all B aggregates/boundaries, keeps B selected, saves immediately, and leaves A/grade/filter state unchanged. | Pending simulator/device |
| Back/page/timeout cancellation | Open confirmation separately, then use Back, next page, previous page, and wait 10 seconds. | Each cancels without reset; Back stops there; next goes Trip Summary→Dashboard; previous goes Trip Summary→Road Grade; timeout returns to B summary. | Pending simulator/device |
| Hardware Select | With overlay closed/open, test unconfigured music, configured+parked music, and a closed motion gate. | Overlay is safely dismissed; the existing path remains: theme changes when music cannot open, and Spotify opens only when configured and parked. | Pending simulator/device |
| Large values/layout | Seed 999.9/1,000/12,345/621,371 miles, 9:59/10,000:59/277,777:59, and large valid climb/maximum values; inspect both themes on both profiles. | Complete values retain their magnitude; B drops fractional miles before clipping; fitted fallback works; A/B distance/climb and confirmation geometry remain round-safe. | Pending both simulators/device |
| Dashboard regression | Exercise acquisition, 2 m/s course threshold, elevation, themes, phone disconnect/reconnect, weather success/cache/stale/retry, and charging. | Existing dashboard appearance, freshness/filtering, weather cadence/status, phone status, themes, and charging behavior remain unchanged. | Pending simulator/device |
| Page/music regression | Traverse Dashboard→Heading→Grade→Trip→Dashboard both ways; enter Spotify while parked, send four commands, lose GPS/start moving, and use Back/touch exits. | Page ring/dots remain correct; music stays outside the ring; command hit regions remain unchanged; motion gate and automatic exit still work. | Pending simulator/device and deployed HTTPS/OAuth/Spotify |

## Remaining release checks

Before release, both signed target builds must pass with an external developer key. The relevant simulator flows must then pass on `vivoactive3` and `vivoactive3m`. Touch hold/Menu mapping, release suppression, reset isolation, lifecycle saves, hidden-time exclusion, and round-screen readability need physical original vívoactive 3 testing. Physical vívoactive 3 Music and real watch-to-phone HTTPS/OAuth/Spotify remain unverified unless separately exercised.
