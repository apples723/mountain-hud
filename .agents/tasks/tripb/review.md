# Persistent Trip B with reset-isolated dual-trip tracking

Trip B now accumulates beside process-lifetime Trip A and persists one bounded aggregate record across app and watch restarts. Effective-time snapshots handle periodic saves, an anchor generation isolates reset distance, and a separate climb reference keeps Trip B reset from changing Trip A or shared grade calculations. **Confirmed:** the supplied verification records both supported builds and every runtime matrix row as unexecuted. The fail-closed gate therefore lacks evidence that the current source compiles and behaves correctly on the target profiles.

Watch for: **confirmed** missing `vivoactive3` and `vivoactive3m` build evidence; **confirmed** missing simulator and physical-device evidence for storage recovery, lifecycle timing, reset isolation, input delivery, 240×240 layout, and dashboard/music regressions.

**Verdict**: NEEDS_CHANGES

## High-level view

Trip B uses one dictionary under the string key `trip_b`. Restore requires the exact approved six-field schema; invalid state or storage exceptions produce an empty repair-pending record, and failed writes leave tracking in memory with `TRIP B SAVE ERROR` visible when Trip B is selected.

The timer opens at the first usable fix of each visible session and stays open through stops and GPS loss. Checkpoints include the open segment without finalizing it; hide or stop folds the segment once and then flushes, excluding hidden time without checkpoint or lifecycle double-counting.

Both trips consume the existing accepted-distance and stable-altitude pipeline. A shared anchor generation lets Trip A retain the event that began before a Trip B reset while Trip B skips it; an independent Trip B climb reference stops vertical gain from crossing restore, continuity, lifecycle, or reset boundaries.

Trip Summary touch selects A or B, and Road Grade uses the same selection for cumulative climb. Hold or Menu opens the in-view confirmation, raw hold arms release suppression, and only a later in-target tap confirms. Back, page movement, an outside tap, hide, or ten seconds cancels, while hardware Select keeps the theme/Spotify path.

The manifest remains at API 3.1.0 with only Positioning and Communications, and workspace inventory shows no changes to the manifest, configuration, resources, or Spotify bridge. **Confirmed:** verification has no current target compilation and marks every runtime row pending, leaving API/profile compatibility, callback ordering, font fit, storage failures, lifecycle behavior, and regressions unproved.

<details>
<summary>Issues (2)</summary>

1. **Target build evidence missing (confirmed)** — Neither supported profile has a current successful compilation. Run both documented builds with the SDK, target profiles, and an externally configured signing key, then retain the results.
2. **Required runtime evidence missing (confirmed)** — Every simulator and physical-watch matrix row is unexecuted, leaving persistence, timing, reset isolation, input ordering, round-screen fit, and regressions unverified. Execute and record the approved matrix on both simulators and the named original-watch checks.

</details>

<details>
<summary>Details</summary>

## Exact `trip_b` schema and recoverable storage failures

`restoreTripB()` runs before the first draw. Missing storage is an empty clean trip. A present record must contain only `"v"`, `"started"`, `"distance_m"`, `"active_s"`, `"climb_m"`, and `"max_elevation_m"`; validation enforces the exact schema version and Boolean flag, bounded nonnegative numeric distance and climb, bounded integral `Number` seconds, nullable bounded elevation, and zero/null aggregates when `started` is false. The range checks also reject non-finite values.

The caught write emits the same six fields. No coordinates, route points, samples, anchors, timestamps, filters, Trip A state, weather, UI state, music data, or secrets enter storage. Invalid data or a read exception becomes empty repair-pending state; a write exception retains current or reset in-memory values, keeps dirty/error state, and clears the warning only after a later successful write. Checkpoints use a 60-second gate while dirty, timing, or recovering; reset writes immediately, hide/stop flushes, and no sample or timer tick writes directly.

## Visible-session time without double-counting

`tripBActiveSecondsAt(at)` calculates finalized seconds plus the nonnegative open-segment delta without changing either term. Checkpoints store that effective total. Hide or stop folds the delta once and clears the start marker, so a later flush stores the same total and `onHide()` followed by `onStop()` cannot add the segment twice.

The first usable fix opens each visible segment before any initial GPS rebase. Stops, poor or missing fixes, and continuity gaps leave it open; hide and direct app stop close it. Show clears GPS continuity and waits for a new usable fix, and restored state has no runtime segment start, excluding relaunch and watch-restart downtime. Trip A still derives elapsed time from its process-lifetime `_tripStartAt`, including a temporary hide/show while that process survives.

## Shared movement and independent reset boundaries

The implementation retains one sample, anchor, plausibility, altitude-filter, grade, and ascent pipeline. Every accepted anchor event reaches Trip A. Trip B accepts it only when the event's starting generation is newer than `_tripBResetBoundaryGeneration`; reset records the current generation without moving the shared anchor. Trip A therefore receives a pending pre-reset segment, Trip B skips it, and the following generation becomes eligible.

Trip B maximum uses the same stable filtered-altitude event as Trip A. Its separate 3 m rise/fall over 30 m climb reference is not persisted and clears on unstable altitude, continuity breaks, hide/show, restore, and reset, preventing gain across those boundaries without changing Trip A climb or live grade/ascent.

Confirmed reset clears Trip B's started flag, distance, finalized and open time, climb, maximum, climb references, and distance eligibility boundary. It does not alter Trip A, the shared distance anchor, filters, grade, or ascent. A fresh usable fix starts a new zero-time B segment at reset; otherwise B waits for the next usable fix. Maximum elevation remains null until a later stable altitude, selection remains B, and the cleared/new snapshot is written immediately even when that write fails.

## Trip selection, long values, and confirmation ordering

The memory-only selection defaults to A and controls both `TRIP A/B DISTANCE` and `TRIP A/B CLIMB`; accumulation is independent of selection. Trip B average speed divides accepted B distance by finalized plus open active seconds. B keeps one decimal below 1,000 miles, changes to grouped whole miles above that threshold, and falls through to `FONT_XTINY` for long distance, time, climb, and maximum strings without slicing magnitude digits. Trip A keeps one-decimal distance formatting.

Raw hold works only on selected Trip B and arms release suppression; its release clears and consumes that state. Menu opens the overlay without raw-release state. The explicit confirmation target is inclusive x=42..198/y=88..150, and outside touch cancels. Back cancels before normal Back handling, page inputs cancel before preserving ring navigation, timeout cancels after ten seconds, Select dismisses the overlay before its existing theme/Spotify action, and hide clears overlay and hold state. The overlay contains `RESET TRIP B?`, `TAP TO CONFIRM`, and `BACK TO CANCEL` at the planned fixed geometry. Summary touch switches trips without changing theme; Heading and Road Grade touch still toggles theme.

## API, documentation, and change scope

The live manifest declares `minApiLevel="3.1.0"`, both approved products, and no added permission. New persistence code uses `Lang.Number`, `Lang.Float`, `Lang.Boolean`, `Lang.Dictionary`, string keys, and `Application.Storage`; it adds no `Long`, `Double`, native menu, asset, dependency, or other persistence surface. The retained view reference supplies the stop-time flush, and the delegate routes hold, release, Menu, Back, page, tap, and Select behavior.

Workspace status lists modifications only in `source/MountainHudView.mc`, `source/MountainHudApp.mc`, `README.md`, `.kiro/steering/product.md`, and Trip B task artifacts. The documentation covers Trip A's process lifetime, Trip B's visible-session timing and aggregate-only persistence, checkpoint recovery window, save warning, reset controls and cancellations, privacy exception, and validation limits. No manifest, `source/Config.mc`, resource, bridge, permission, or dependency change appears in the live inventory.

## Current target compilation is not established

**Confirmed.** `.agents/tasks/tripb/verification.md` says `monkeyc` and an external signing key were unavailable, so neither `./build.sh vivoactive3` nor `./build.sh vivoactive3m` ran. Source inspection cannot establish that the Storage, delegate, lifecycle, type, and graphics calls compile against API 3.1 and both profiles. Run both documented builds with the SDK, target profiles, and an external signing key; existing PRGs are not evidence.

## Required runtime and layout behavior remains unexecuted

**Confirmed.** Every manual-matrix row is pending. Evidence is absent for empty, valid, malformed, or wrong-version restore; nullable maximum handling; write failure/retry; checkpoint cadence; no-fix/start/stop/GPS-loss timing; hide/show exclusion; hide/stop idempotence; relaunch, restart, and crash recovery; both reset-boundary cases; fresh/stale reset; hold/release/Menu delivery; all cancellation paths; and bounded-value fit on either 240×240 profile in both themes.

The unexecuted matrix also leaves concurrent A/B tracking, Trip A reset isolation, page/theme/Select behavior, GPS/weather/phone/charging regressions, and Spotify entry, commands, gate, and automatic exit unverified. Run the approved simulator matrix on both profiles and the named touch, lifecycle, layout, reset, GPS/weather, and charging checks on the original vívoactive 3. Keep vívoactive 3 Music hardware and real HTTPS/OAuth/Spotify explicitly unverified unless exercised. This pass did not rerun builds or tests, as requested.

</details>

<details>
<summary>File map</summary>

- `source/MountainHudView.mc` — Trip B storage, timing, shared GPS fan-out, reset isolation, rendering, and confirmation.
- `source/MountainHudApp.mc` — stop-time flush and input routing.
- `README.md` — lifecycle, controls, warning, privacy, and validation guidance.
- `.kiro/steering/product.md` — Trip B persistence exception and reset behavior.
- `.agents/tasks/tripb/verification.md` — source audit, unavailable build prerequisites, and pending runtime matrix.

No usable committed change baseline exists. The full review basis is the authoritative live files, `requirements.md`, `plan.md`, prior review artifacts, workspace inventory, and coder verification evidence.

</details>
