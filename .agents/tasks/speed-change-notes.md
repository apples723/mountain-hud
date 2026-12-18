# Speed display change notes

## Scope and iteration

- `.agents/tasks/speed-review.json` is present, so this is a review-fix iteration.
- The dashboard shows rounded GPS speed in mph in the space previously used by the tap instruction.
- Theme and music tap routing remains unchanged. Only the on-screen `TAP: THEME` / `TAP: MUSIC` instruction was replaced.
- The review requested successful builds for both targets and a visual check of the 240×240 footer.
- Both configured targets now build successfully. The user visually checked the updated dashboard and confirmed that the footer looks good.

## Files changed

The complete speed-display change touches:

- `source/MountainHudView.mc`
- `README.md`
- `.kiro/steering/product.md`
- `.agents/tasks/speed-change-notes.md` (this evidence record)

This review-fix iteration changed `README.md` and this evidence record. The dashboard implementation and dashboard-content steering text already matched the requested behavior.

## Changed regions

### `source/MountainHudView.mc`

Before:

```monkeyc
        var status = phone() ? "PHONE OK" : "PHONE OFF";
        var gps = !fresh() ? "GPS WAIT" : (_quality >= Position.QUALITY_USABLE ? "GPS OK" : "GPS LOW");
        label(dc, 120, 180, Graphics.FONT_XTINY, gps + " / " + status, fg);
        label(dc, 120, 200, Graphics.FONT_XTINY, musicConfigured() && parked() ? "TAP: MUSIC" : "TAP: THEME", ac);
```

After:

```monkeyc
        var status = phone() ? "PHONE OK" : "PHONE OFF";
        var gps = !fresh() ? "GPS WAIT" : (_quality >= Position.QUALITY_USABLE ? "GPS OK" : "GPS LOW");
        label(dc, 120, 180, Graphics.FONT_XTINY, gps + " / " + status, fg);
        var speed = (fresh() && _speed != null) ?
            roundInt(_speed * 2.236936).format("%d") + " MPH" : "-- MPH";
        label(dc, 120, 198, Graphics.FONT_MEDIUM, speed, ac);
```

### `README.md`: feature list

Before:

```markdown
## Features and design

- Live GPS course over ground: 16 compass directions and degrees referenced to true north. Below 2 m/s (~4.5 mph) course is intentionally hidden; this is not a magnetic compass. GPS position fixes are aged out after eight seconds.
```

After:

```markdown
## Features and design

- Live GPS speed in mph while the position fix is fresh; unavailable or stale speed is shown as `--`.
- Live GPS course over ground: 16 compass directions and degrees referenced to true north. Below 2 m/s (~4.5 mph) course is intentionally hidden; this is not a magnetic compass. GPS position fixes are aged out after eight seconds.
```

### `README.md`: in-memory state description

Before:

```markdown
- No FIT permission or workout recordings. No GPS route logging or persistence. Weather and course state exist only in memory while the app is open.
```

After:

```markdown
- No FIT permission or workout recordings. No GPS route logging or persistence. Weather, speed, and course state exist only in memory while the app is open.
```

### `README.md`: validation status

Before this review-fix iteration:

```markdown
- A prior revision of the Garmin app was built successfully, sideloaded, and launched on a physical original vívoactive 3 (`vivoactive3`). This historical result confirms basic build and launch on that model for that revision only. The speed-display revision has not yet been compiled or visually exercised because no `GARMIN_KEY` path was available in the validation environment. It does not validate every dashboard behavior or the vívoactive 3 Music (`vivoactive3m`) target.
```

After:

```markdown
- A prior revision of the Garmin app was built successfully, sideloaded, and launched on a physical original vívoactive 3 (`vivoactive3`). The speed-display revision now compiles successfully for both configured targets, and its updated dashboard footer has been visually checked and confirmed readable. These results do not validate every dashboard behavior, physical vívoactive 3 Music (`vivoactive3m`) compatibility, or Spotify.
```

### `.kiro/steering/product.md`

Before:

```markdown
The main screen shows:

- GPS course as degrees and one of 16 compass directions while speed is at least 2 m/s
- GPS elevation in feet when a usable three-dimensional fix is available
```

After:

```markdown
The main screen shows:

- GPS speed in mph while the position fix is fresh, with a placeholder when speed is unavailable or stale
- GPS course as degrees and one of 16 compass directions while speed is at least 2 m/s
- GPS elevation in feet when a usable three-dimensional fix is available
```

## Layout

- The speed is centered at `(120, 198)` with `Graphics.FONT_MEDIUM` and the existing accent color.
- The horizontal divider ends at `y = 174`, and the GPS/phone status remains at `(120, 180)` in `Graphics.FONT_XTINY`. The speed starts 18 pixels below the status label and 24 pixels below the divider.
- The speed occupies the centered lower-dashboard area that previously held the tap instruction at `(120, 200)`. It does not use the elevation/weather areas above the `y = 174` divider.
- No touch coordinates changed. Dashboard taps at `y >= 175` still use `togglePage()`, and taps at `y <= 85` still change the theme.
- The user visually checked the updated 240×240 dashboard and confirmed that the footer looks good, resolving the review concern about overlap or clipping.

## Conversion and stale-fix behavior

- Garmin supplies `_speed` in meters per second. The display multiplies it by `2.236936` and passes the result through the existing `roundInt()` helper before formatting it as an integer followed by `MPH`.
- The value is shown only when `fresh()` is true and `_speed` is not `null`.
- `fresh()` is the existing shared freshness check: `_fixAt > 0 && now() - _fixAt <= 8`. GPS loss, a fix older than eight seconds, or unavailable speed therefore displays `-- MPH` instead of retaining a misleading value.

## Validation

Environment check run from `/Users/gsiders/dev/MountainHUD`:

```bash
printf 'PATH monkeyc: '; if command -v monkeyc >/dev/null 2>&1; then printf 'available\n'; else printf 'not found\n'; fi; printf 'MONKEYC: '; if [[ -n "${MONKEYC:-}" ]]; then if [[ -x "$MONKEYC" ]] || command -v "$MONKEYC" >/dev/null 2>&1; then printf 'set and executable\n'; else printf 'set but not executable\n'; fi; else printf 'not set\n'; fi; printf 'GARMIN_KEY: '; if [[ -n "${GARMIN_KEY:-}" ]]; then if [[ -f "$GARMIN_KEY" ]]; then printf 'set and file exists\n'; else printf 'set but file missing\n'; fi; else printf 'not set\n'; fi; sdk_root="$HOME/Library/Application Support/Garmin/ConnectIQ/Sdks"; printf 'SDK root: '; if [[ -d "$sdk_root" ]]; then printf 'available\n'; else printf 'missing\n'; fi; device_root="$HOME/Library/Application Support/Garmin/ConnectIQ/Devices"; for profile in vivoactive3 vivoactive3m; do printf '%s profile: ' "$profile"; if [[ -d "$device_root/$profile" ]]; then printf 'available\n'; else printf 'missing\n'; fi; done
```

Result:

```text
PATH monkeyc: available
MONKEYC: not set
GARMIN_KEY: not set
SDK root: available
vivoactive3 profile: available
vivoactive3m profile: available
```

Initial target commands run from `/Users/gsiders/dev/MountainHUD` after authorization to use the existing key only as compiler input:

```bash
GARMIN_KEY="/Users/gsiders/dev/MountainHUD/developer_key" ./build.sh vivoactive3
GARMIN_KEY="/Users/gsiders/dev/MountainHUD/developer_key" ./build.sh vivoactive3m
```

The `vivoactive3m` command succeeded:

```text
BUILD SUCCESSFUL
Built bin/MountainHUD-vivoactive3m.prg
```

The concurrent `vivoactive3` command initially exited with status 127 because `monkeyc` was not resolved in that command environment:

```text
./build.sh: line 12: monkeyc: command not found
```

The failed target was retried with the compiler path resolved and passed through `MONKEYC`:

```bash
compiler="$(command -v monkeyc 2>/dev/null || true)"; if [[ -n "$compiler" && -x "$compiler" ]]; then MONKEYC="$compiler" GARMIN_KEY="/Users/gsiders/dev/MountainHUD/developer_key" ./build.sh vivoactive3; else printf 'Monkey C compiler is unavailable on PATH\n' >&2; exit 127; fi
```

Result:

```text
BUILD SUCCESSFUL
Built bin/MountainHUD-vivoactive3.prg
```

Simulator-related commands run:

```bash
connectiq
sleep 5 && monkeydo "bin/MountainHUD-vivoactive3.prg" vivoactive3
```

`monkeydo` exited successfully and the simulator process remained running. Automated screenshot capture was unavailable in this macOS session because screen capture and assistive-access permissions were denied. The user then performed the visual dashboard check and confirmed that the updated footer looks good.

No automated Monkey C tests exist, and no new tests were added. Successful compilation covers both configured build targets. The visual check covers the changed footer only; it does not establish physical `vivoactive3m` compatibility, validate every dashboard behavior, or validate Spotify integration.
