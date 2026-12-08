# gods-eye-wallpaper

Turns God's Eye View (https://github.com/bilawalsidhu/gods-eye-view) into a live, rotating macOS wallpaper with Plash. It shows 4 views, each for 15 minutes. On battery it falls back to a static image, and it updates itself Mondays at 9:00 with automatic rollback.

What's verified and what isn't:
- The scripts pass `bash -n` and shellcheck. They have not been run on a Mac yet.
- The God's Eye View details come from its source code (2026-12-08).
- The Plash `plash:` URL commands are from memory. Check them against https://sindresorhus.com/plash#scripting. If one fails, the manual fallback is given at that step.

## 0. Before you start

Your company's security software removed an app when it detected this project. Running this on a company-managed Mac will probably be flagged again, and may break IT policy. Use a personal Mac, or get IT's OK first. These steps do nothing to hide from that software.

## 1. Prerequisites (Terminal)

Check what you already have:

```bash
sw_vers -productVersion; node -v; git --version
```

You need:
- **Node 24.22.1 or later on the 24.x line** (or 26.12.1 or later). Node 25 is not supported. If `node -v` is missing or the wrong version, install the Node 24 LTS installer from https://nodejs.org, or run:

  ```bash
  brew install node@24 && brew link --overwrite --force node@24
  ```

- **git.** If it's missing, run:

  ```bash
  xcode-select --install
  ```

- **Plash**, from the Mac App Store. Open it once so it shows in the menu bar.

## 2. Install and test God's Eye View

```bash
git clone https://github.com/bilawalsidhu/gods-eye-view.git ~/gods-eye-view
```

```bash
cd ~/gods-eye-view && npm ci && npm run doctor
```

```bash
cd ~/gods-eye-view && npm run dev
```

Open http://localhost:4173 in a browser and confirm the globe loads. Then open http://localhost:4173/?embed=1, which should show the bare globe with no HUD. Press Ctrl+C in Terminal to stop the server; launchd runs it from step 4 on.

## 3. Put this kit at ~/gods-eye-wallpaper

Put this folder at `~/gods-eye-wallpaper`, either by cloning your `gods-eye-wallpaper` repo there or by unpacking the downloaded archive:

```bash
mkdir -p ~/gods-eye-wallpaper && tar -xzf ~/Downloads/gods-eye-wallpaper.tar.gz -C ~/gods-eye-wallpaper --strip-components=1
```

If your app clone is not at `~/gods-eye-view`, edit `APP_DIR` in `config.sh`.

## 4. Install the background jobs

```bash
bash ~/gods-eye-wallpaper/scripts/install.sh
```

This installs four launchd jobs: `server` (always running), `rotate` (every 15 minutes), `power` (every 10 minutes) and `update` (Mondays at 9:00). Check the server:

```bash
sleep 20; curl -fsS -o /dev/null -w "%{http_code}\n" "http://localhost:4173/?embed=1"
```

The expected result is `200`. If you get something else, read the log:

```bash
tail -50 ~/Library/Logs/gods-eye-wallpaper/server.log
```

## 5. Build the 4 views

Build each view in the normal app at http://localhost:4173. Turn on the layers, set the style, move the camera, click **Share Link**, then paste the link into `~/gods-eye-wallpaper/views.txt` with `?embed=1` inserted before the `#`.

The camera values below are starting points; tune them by eye. Pitch -90 means straight down, -35 is tilted.

1. **Orbital.** Satellite layers on (e.g. Starlink + GPS). Normal style. Whole globe in view: roughly lat 30, lon -50, alt about 20,000 km.
2. **Tri-State Air.** Flights layer on. Normal style. Roughly lat 40.75, lon -73.95, alt about 200 km, pitch about -60.
   - Detection overlay (the boxes and IDs): share links do not save it.
   - Start without it. If the app later gets a URL setting for it, add it to the link.
3. **Weather.** Satellite clouds + cyclone tracks on. Normal style. Roughly lat 30, lon -70, alt about 6,000 km.
4. **Manhattan FLIR.** Traffic + flights on, plus transit if it covers NYC. FLIR (thermal) style. Roughly lat 40.74, lon -73.99, alt about 3 km, pitch about -35.
   - Without a map key the city is flat imagery. Re-tune this view after you add a Cesium ion or Google key in the POWER UP panel.

Each finished line looks like this:

```
Orbital|http://localhost:4173/?embed=1#v=2&lat=30.0000&lon=-50.0000&alt=20000000&heading=0&pitch=-90&roll=0&...
```

Then add all 4 to Plash:

```bash
bash ~/gods-eye-wallpaper/scripts/add-views.sh
```

If the views don't appear in Plash (the `plash:add` command is unverified), add each URL by hand: Plash menu bar icon → Settings → Websites → **+**.

## 6. Plash settings (by hand, in Plash Settings)

- Opacity: about 70%.
- Browsing mode: off.
- Display: the one you want.
- Remove any default website so only your 4 views rotate.

## 7. Battery fallback image

Open the Orbital URL in Safari or Chrome and make it full screen (Ctrl+Cmd+F). Then switch to Terminal and run the command below. It waits 30 seconds, so switch back to the browser right away:

```bash
mkdir -p ~/Pictures/gods-eye-wallpaper && sleep 30 && screencapture -x ~/Pictures/gods-eye-wallpaper/fallback.png
```

Then set the image as your normal macOS wallpaper. Plash covers it while plugged in, and it shows when Plash quits on battery:

```bash
bash ~/gods-eye-wallpaper/scripts/set-fallback.sh
```

## 8. Test each part

Rotation should switch to the next view:

```bash
bash ~/gods-eye-wallpaper/scripts/rotate.sh
```

Simulated battery should quit Plash and show the static image:

```bash
FORCE_POWER=battery bash ~/gods-eye-wallpaper/scripts/power-check.sh
```

Simulated AC should bring Plash back:

```bash
FORCE_POWER=ac bash ~/gods-eye-wallpaper/scripts/power-check.sh
```

Dry run of the update should report "up to date" or what it would update:

```bash
DRY_RUN=1 bash ~/gods-eye-wallpaper/scripts/update.sh
```

Forced update failure should show a "Rolled back" notification and leave the server healthy afterward. It takes about 3 minutes:

```bash
FORCE_FAIL=1 bash ~/gods-eye-wallpaper/scripts/update.sh
```

Finally, log out and back in, then confirm the wallpaper returns on its own.

## Notes

- Monday 9:00 updates cause a short blank wallpaper and a CPU spike while `npm ci` runs. If the Mac is asleep at 9:00, launchd runs the update on wake.
- Logs are in `~/Library/Logs/gods-eye-wallpaper/`.
- To change a view, edit `views.txt` and fix that URL in Plash Settings.
- Keys live only in `~/gods-eye-view/.env`. Never copy them into this repo.

## Uninstall

```bash
bash ~/gods-eye-wallpaper/scripts/uninstall.sh
```

This removes the background jobs. The app clone, Plash and your views stay.
