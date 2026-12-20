Implement the approved persistent Trip B feature in the live MountainHUD repository at /Users/gsiders/dev/MountainHUD. This is a substantial stateful Garmin feature spanning GPS aggregation, app/view lifecycle, persistent storage, touchscreen input, fixed-coordinate rendering, documentation, and regression safety. Use source-grounded planning, implementation, semantic review with correction if needed, and a final fail-closed validation gate. Work directly in the existing workspace: the repository has no committed baseline and visible project files may be untracked, so do not create a worktree, stage files, commit, reset, clean, or overwrite live work based on an empty git diff. Treat the current live source as authoritative. An obsolete page-only workflow was aborted; do not resume or rely on its runtime state.

CURRENT PRODUCT STATE TO PRESERVE
- The live source already contains the original speed dashboard plus GPS Heading, Road Grade, Trip Summary, and optional Spotify pages. Preserve all of them.
- Keep the existing dashboard appearance and behavior, page order/navigation, weather caching/staleness, GPS freshness and filtering, heading suppression below 2 m/s, themes, charging behavior, phone status, Spotify commands, the fresh-fix/below-0.5-m/s music gate, and automatic music exit.
- The current single trip implementation is Trip A. Preserve its calculations and lifecycle as closely as possible: it is memory-only, starts with the first usable GPS fix, resets only when Garmin restarts the app process, and may remain across temporary onHide/onShow while the process survives. Do not add a Trip A reset.

APPROVED FUNCTIONAL REQUIREMENTS
1. Add Trip B as a second accumulator that tracks concurrently with Trip A from the same accepted/filtered GPS data, whether or not Trip B is displayed.
2. Trip B persists aggregate data across app exits and watch restarts using Toybox.Application.Storage while keeping the minimum API at 3.1.0. It stores only: schema version; started flag; accepted distance in meters; accumulated active tracking seconds; cumulative climb in meters; maximum filtered elevation (nullable). Never persist coordinates, route points, GPS anchors, raw samples, weather, selected-page state, selected-trip state, confirmation state, secrets, or Spotify data.
3. Trip B time excludes time while MountainHUD is hidden/closed. For each visible session, wait for the first usable GPS fix, then count total active-session time including stops and temporary GPS loss until onHide/onStop. On the next visible session, wait for its first usable fix before resuming. Trip A keeps its existing timing semantics.
4. Save Trip B approximately every 60 seconds while dirty/actively timing, on normal onHide/onStop, and immediately after reset. A sudden crash/power loss may lose at most about the last checkpoint interval. Avoid writing every GPS sample or timer tick.
5. Restore Trip B before its first display. Missing storage means an empty Trip B. Validate schema/type/range/null values; malformed storage must not crash the app. Use string keys, not Symbols. Prefer one compact versioned dictionary value (well below the documented 32 KB per-value limit) to reduce torn multi-key state. Catch storage exceptions. Continue tracking in memory and show `TRIP B SAVE ERROR` until a later write succeeds.
6. On the Trip Summary page, a touchscreen tap toggles the displayed trip A <-> B and overrides the existing tap-to-toggle-theme action on that page only. Clearly label the page `TRIP A DISTANCE` or `TRIP B DISTANCE`. Both trips continue tracking regardless of selection. Default the selected trip to A after every process launch; do not persist selection. Hardware Select must retain its existing theme/Spotify behavior.
7. On the Road Grade page, live ROAD GRADE and ASCENT RATE remain shared. The cumulative climb column follows the selected trip and is explicitly labeled `TRIP A CLIMB` or `TRIP B CLIMB`. Ensure the longer labels fit the 240x240 circular safe area in both themes.
8. While Trip B is selected on the Trip Summary page, touch-and-hold opens a full-screen round-safe reset confirmation. A distinct later tap on an explicit confirmation control resets Trip B. The release following the original hold must not confirm, toggle trips, or toggle theme. Back, page navigation, or a 10-second timeout cancels confirmation. Long-hold on Trip A has no reset effect. Keep Trip B selected after reset.
9. Confirmed reset clears ALL Trip B data and in-memory boundaries: started flag, distance, accumulated active time, climb, maximum elevation, current timing segment, distance eligibility/reset boundary, and Trip B climb reference. It must not alter Trip A, shared grade/ascent, or existing filters. Save the cleared snapshot immediately. If save fails, retain the cleared in-memory values, display the save error, and retry later. If a fresh usable fix exists at reset, start the new Trip B timing segment at reset; otherwise wait for the next usable fix.
10. Hardware/touch behavior: Toybox.WatchUi.InputDelegate separates onTap/onHold/onRelease, but vivoactive3-family touch-and-hold can map through the BehaviorDelegate Menu behavior. Implement context-sensitive handling through onHold and onMenu as appropriate, consume the release after a handled hold, and return false outside the Trip-B reset context so existing/system behavior is preserved. Hardware Select remains unchanged. Back cancels reset confirmation before normal Back handling. Next/previous page cancel confirmation and then preserve normal navigation.

CALCULATION AND RESET-BOUNDARY REQUIREMENTS
- Keep one existing GPS plausibility/distance/altitude filter; do not independently recalculate raw routes for each trip.
- Fan accepted distance increments and stable filtered altitude into both trip accumulators.
- A Trip B reset must not let a distance segment whose anchor began before reset leak into the new Trip B, and must not rebase or lose pending Trip A distance. Use an event start timestamp/generation/eligibility boundary or equivalent clean design.
- Trip B needs its own in-memory climb reference/hysteresis so it can reset independently without changing Trip A. Do not persist climb anchors. Rebase it after continuity breaks, hide/show, restore, and reset so no vertical segment crosses those boundaries.
- Update Trip B maximum only from the same stable filtered altitude accepted by the current implementation. After reset it is null until a qualifying post-reset altitude.
- Trip B average speed is accepted Trip B distance divided by accumulated Trip B active-session time. Once a session timing segment starts, stops and temporary GPS loss count. Closed/hidden time does not.
- On a periodic checkpoint, include the currently active timing segment without double-counting it later. onHide followed by onStop must be idempotent.
- For long-term values, use existing fitted-text behavior. Reduce Trip B distance precision at large magnitudes before allowing truncation; never display a false magnitude. Preserve Trip A formatting unless needed for shared helpers.

RESET CONFIRMATION UX
- Draw an in-view overlay using existing graphics primitives; do not add a permission, native-menu dependency, or bitmap asset.
- Include `RESET TRIP B?`, an explicit `TAP TO CONFIRM` target, and `BACK TO CANCEL`.
- Keep confirmation and hold-release state in memory only.
- Cancel on Back, next/previous page input, or 10-second timeout. A fresh tap after release must hit the confirmation target; taps elsewhere should cancel or remain safe, never reset accidentally.
- After success remain on Trip B summary showing cleared values. A short nonintrusive success indication is acceptable only if it fits existing style; do not add unrelated UI.

LIKELY FILES AND RESPONSIBILITIES
- source/MountainHudView.mc: current trip state/filter integration, Trip B state/storage helpers, session timing, checkpointing, reset boundaries, selected-trip display, grade climb selection, confirmation drawing and state, timeout, save warning.
- source/MountainHudApp.mc: retain the created view if needed for onStop flushing; delegate onTap/onHold/onRelease/onMenu/onBack/onNextPage/onPreviousPage routing while preserving onSelect semantics.
- README.md: Trip A/B lifecycle, controls, persistence/checkpoint behavior, warning semantics, reset, privacy, and validation status.
- .kiro/steering/product.md: replace broad statements that no dashboard state persists with the precise Trip B aggregate exception; retain no-route/no-coordinate language.
- .kiro/steering/tech.md only if its blanket persistence statement must be narrowed.
- Do not change manifest.xml, source/Config.mc, resources, or spotify-bridge unless live-source inspection proves a necessary scoped reason. No new permissions or dependencies.

IMPLEMENTATION STYLE AND STORAGE SAFETY
- Follow the existing direct Monkey C style, most behavior in MountainHudView, minimum API 3.1.0, 240x240 fixed drawing, targets only vivoactive3 and vivoactive3m.
- Use a small schema version and string storage key. Validate nonnegative distance/time/climb, nullable plausible numeric elevation, and reject malformed/unknown snapshots safely. Do not use Symbols as persisted keys/values.
- Application.Storage.setValue can throw; handle exceptions without crashing or silently claiming persistence.
- Do not print or persist coordinates, storage contents, secrets, authorization headers, tokens, or keys.
- Never read, print, copy, modify, or commit /Users/gsiders/dev/MountainHUD/developer_key, real .env files, token files, private keys, authorization headers, or generated PRGs.
- Do not introduce an automated Monkey C test framework.
- Do not refactor unrelated code or alter bridge behavior.

REQUIRED EDGE CASES
- Empty first launch; normal restore; malformed/wrong-version/wrong-type snapshot; nullable max elevation; failed write and successful retry.
- No usable GPS after launch; first usable fix; stops; brief GPS loss; continuity gap; hide/show; onHide then onStop; app relaunch; watch restart.
- Trip B reset between distance anchors and during a climb window without affecting Trip A.
- Long hold/release; long hold on A; confirm tap; tap outside confirmation; Back cancel; timeout; page navigation cancel.
- Touch tap toggles trips without changing theme; hardware Select preserves its exact old behavior.
- Large persistent distance/time/climb values fit and remain accurate.
- Existing dashboard, page ring, weather, themes, phone status, music entry/commands/gate/auto-exit all remain intact.

VALIDATION
- Inspect live source first, including any partial changes from the aborted workflow. Do not rely on git history or an empty diff.
- Perform source-level review for API 3.1 compatibility, type/null safety, timing double-counting, storage exception handling, write frequency, no pre-reset segment leakage, input event ordering, and 240x240 text fit.
- If Connect IQ SDK, both device profiles, MONKEYC, and an EXTERNALLY configured GARMIN_KEY are available, run from repository root: ./build.sh vivoactive3 and ./build.sh vivoactive3m. Never use or inspect the repository developer_key. If prerequisites are unavailable, report that clearly and do not claim build validation. Existing ignored PRGs are not evidence.
- Do not run unrelated Spotify bridge tests unless bridge code is unexpectedly changed.
- Provide an exact manual matrix covering persistence across close/relaunch and watch restart, hidden-time exclusion, periodic recovery, tap/hold/release/Menu mapping, reset isolation, themes, GPS loss, weather, and Spotify regression.
- Semantic review must check every approved requirement and require correction before approval. Final output must state files changed, storage schema, save cadence, interaction behavior, validation actually performed, and remaining physical-device checks. Do not claim vivoactive3m or end-to-end Spotify validation without evidence.
