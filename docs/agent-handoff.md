# Handoff: God's Eye View live wallpaper (Plash) — build instructions

Paste everything below into a local Claude Code session on the Mac that has the `gods-eye-wallpaper` GitHub repo attached.

---

## Goal

Turn God's Eye View (https://github.com/bilawalsidhu/gods-eye-view, a live 3D CesiumJS globe of satellites, flights, weather, etc.) into a rotating live desktop wallpaper on this Mac using Plash (https://sindresorhus.com/plash). All automation scripts, launchd templates and docs live in the `gods-eye-wallpaper` repo. The God's Eye View app itself is a separate clone and is NOT committed into this repo.

These design decisions are settled. Do not re-ask them; flag only real blockers.

## Verified facts about God's Eye View (read from its source on 2026-12-08)

- It is not a static site. It needs its local server: `npm ci`, then `npm run dev`, which serves `http://localhost:4173`, bound to localhost only.
- Node requirement (package.json engines): `>=24.14.0 <25 || >=26 <27`. The README recommends 24.22.1+ or 26.12.1+ for the October 2026 security fixes, and `npm run doctor` checks setup.
- **Embed mode:** `?embed=1` shows only the globe, with the HUD, welcome panel and setup prompts hidden (`src/app/embed.js`). Use it for every wallpaper URL. `GEV_EMBED_FRAME_ANCESTORS` matters only for iframes; Plash loads the page top-level, so it should not be needed.
- **Share links:** the view is stored in the URL hash (`src/view/index.js`, `viewToParams`): `v=2`, `lat`, `lon`, `alt` (meters), `heading`, `pitch` (-90 straight down, 0 horizon), `roll=0`, optional `style` (`crt`, `nvg`, `flir`, `noir`), optional `map`, plus encoded layer-state params.
- Easiest way to get a correct hash: set up each view in the normal app at `http://localhost:4173`, copy its Share Link, then insert `?embed=1` before the `#`.
- **The detection overlay is NOT part of share-link params** (it isn't in `viewToParams`). See view 2.
- `.env`, `.gev-cache/` and `.gev-logs/` are gitignored in the app clone, so `git reset --hard` there does not touch keys or caches.
- No API keys for now. The app runs keyless on Esri imagery. Keys get added later through the app's POWER UP panel and are stored in the clone's `.env`. Never copy `.env` or any key into `gods-eye-wallpaper`.

## Not verified: Plash scripting

The planning session could not reach sindresorhus.com. **Read https://sindresorhus.com/plash#scripting first** and use the real syntax. From memory, unverified, it supports:

- A URL scheme: `plash:add?url=…&title=…`, `plash:next`, `plash:previous`, `plash:reload`, and possibly a browsing-mode toggle. These can be run with `open -g "plash:next"`.
- Shortcuts actions.
- Per-website custom CSS/JS.
- Opacity, browsing mode and display selection in Settings.

If a command below doesn't exist, use the closest documented mechanism and note the substitution in the README.

## Settled design

1. **Location:** runs entirely on this Mac. No cloud hosting, because a reachable server hands out API keys.
2. **Server:** a launchd LaunchAgent starts `npm run dev` in the app clone at login and keeps it alive (RunAtLoad + KeepAlive).
   - launchd has a minimal PATH, so use absolute paths to `node`/`npm`.
   - Log to `~/Library/Logs/gods-eye-wallpaper/`.
3. **Four views, rotated by Plash.** Add each as a Plash website, in this order. Camera numbers are starting points; tune them by eye.
   - **View 1 "Orbital":** whole Earth with satellite orbit layers on (e.g. Starlink + GPS), normal style, camera high enough to show the full globe, centered roughly on the Atlantic or North America.
   - **View 2 "Tri-State Air":** live flights over the NYC / Tri-State region, about 40.75, -73.95, regional altitude (around 150–300 km), slight tilt, normal style, **plus the detection overlay**.
     - The overlay isn't in share links, so first look for a URL param or startup setting in the app source (`grep -ri detection src/`).
     - If none exists, use Plash per-website custom JS to turn it on after load, or the app's own action API if `src/app/embed.js` exposes one for top-level pages.
     - If neither works, ship view 2 without the overlay and report it.
   - **View 3 "Weather":** satellite clouds + cyclone/storm tracks (NHC/JTWC), normal style, Atlantic/US-centered regional-to-global altitude.
   - **View 4 "Manhattan FLIR":** tilted view of Manhattan (pitch about -35°), low altitude, `style=flir`, simulated street traffic + low-altitude flights.
     - Check whether the transit layer covers NYC/MTA; add it if it does.
     - Without keys there are no 3D buildings (flat imagery). That's accepted; leave a README note to re-tune this view after a Cesium ion or Google key is added.
4. **Rotation:** a launchd agent runs `open -g "plash:next"` every 900 s (15 min). Use StartInterval, or Plash's own timer if it has one.
5. **Look:** Plash opacity about 70%, browsing mode off (not clickable). Check the number of displays with `system_profiler SPDisplaysDataType` and show it on the built-in/main display unless there's an obvious external main display; report which one you picked.
6. **Battery fallback:**
   - A launchd agent runs every 600 s (10 min) and checks `pmset -g batt`.
   - On battery: hide or quit Plash so the normal macOS wallpaper shows. Use a documented Plash command if one exists, else `osascript -e 'quit app "Plash"'`.
   - Back on AC: `open -a Plash`.
   - Keep the last state in a small state file so it only acts on changes.
   - Leave the Node server running on battery; only the GPU rendering stops.
7. **Fallback image:** a one-time script takes a screenshot of view 1 (headless Playwright against the embed URL if available, else `screencapture` of the Plash desktop) into `~/Pictures/gods-eye-wallpaper/fallback.png`, and sets it as the macOS desktop picture on all desktops via `osascript` / System Events.
8. **Weekly auto-update, Mondays 9:00 AM local** (launchd StartCalendarInterval Weekday=1 Hour=9 Minute=0; launchd runs it on wake if the Mac was asleep). `update.sh` must:
   1. Record the current commit.
   2. Run `git fetch`, and exit quietly if there's nothing new.
   3. Run `git pull --ff-only`, `npm ci`, `npm run doctor`.
   4. Restart the server with `launchctl kickstart -k gui/$(id -u)/<server label>`.
   5. Health-check: `http://localhost:4173/?embed=1` must return 200 within 120 s. Optionally use headless Playwright to confirm the page reaches `gev:ready`.
   6. **On failure:** `git reset --hard <previous commit>`, `npm ci`, restart, re-check, then post a macOS notification ("God's Eye wallpaper update failed — rolled back to <sha>").
   7. **On success:** a short notification with the new version.
   8. Then `open -g "plash:reload"` so the wallpaper picks up the new build.
   - Note in the README: the update runs at the start of the workday, so expect a brief blank and a CPU spike around 9 AM Monday.

## Repo layout (gods-eye-wallpaper)

```
README.md               what it is, install, uninstall, how to edit views, how to add keys later
views.json              the 4 view names + full embed URLs (source of truth)
config.sh               paths: app clone dir (default ~/gods-eye-view), node path, labels, intervals
scripts/install.sh      idempotent: clone/update app, npm ci, render + load launchd agents, add views to Plash, set fallback image
scripts/uninstall.sh    unload + delete agents, leave app clone and Plash installed
scripts/rotate.sh       plash:next
scripts/power-check.sh  battery/AC logic with state file
scripts/update.sh       weekly update + health check + rollback + notification
scripts/make-fallback.sh
launchd/*.plist.template  server, rotate, power-check, update; filled in by install.sh
```

Use a label prefix like `com.godseye-wallpaper.*`. Scripts are bash with `set -euo pipefail` and are shellcheck-clean.

## Steps

1. Check prerequisites:
   - macOS version and Node version (install the right Node with the user's preferred manager if missing; ask before installing anything system-wide).
   - Check that Plash is installed; if not, tell the user to install it from the Mac App Store.
   - Count the displays.
2. Clone gods-eye-view to `~/gods-eye-view` (or reuse an existing clone), then run `npm ci` and `npm run doctor`. Start the server and confirm `http://localhost:4173/?embed=1` shows the bare globe.
3. Build the 4 views in the normal app, copy their share links, and convert them to embed URLs in `views.json`. Solve the view 2 detection overlay as described in design item 3.
4. Write the scripts and plists, then run `install.sh`.
5. Verify each item and report pass/fail with evidence:
   - The server survives logout/login (or `launchctl kickstart`).
   - All 4 views render in Plash at 70% opacity and aren't clickable.
   - `rotate.sh` advances the view.
   - Running `power-check.sh` with a simulated battery state (add a test flag) hides Plash and shows the fallback image, then restores it.
   - `update.sh` in a dry-run mode, plus one forced-failure test (e.g. a bad health URL), proves the rollback and notification work.
6. Commit to `gods-eye-wallpaper` on a branch and open a PR. Never commit `.env`, keys, logs or screenshots containing personal data.

## Done means

At login, the wallpaper shows the live globe and rotates through Orbital → Tri-State Air → Weather → Manhattan FLIR every 15 min. It falls back to a static image on battery within about 10 min, updates itself Monday 9 AM with automatic rollback, and every piece is rebuildable from the repo with `scripts/install.sh`.
