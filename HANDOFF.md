# Island Dash: handoff

A Bahamas-themed 3D endless runner that plays in the browser. No build step: open `index.html` through any web server and it runs.

- **Play (Cloudflare):** https://island-dash.potcake.workers.dev
- **The version before the coin shop and Godot (kept as a fallback):** https://island-dash-original.potcake.workers.dev, commit `aa62ed9`. It has its own worker and its own file store (`island-dash-original-static`), so publishing never touches it.
- **Play (GitHub Pages):** https://robotril.github.io/wowzers/
- **Code:** `Robotril/wowzers`, branch `main`

## What the game does

- **Goal:** outrun the Chickcharney. The score is the distance survived, plus close-call bonuses.
- **Moves:** change lane, jump, slide, dive (swipe down in the air). Corners are quick-time turns.
- **Characters:** Shark Man, Pineapple Dude and Fish Girl are yours from the start, with seven outfits each. Coconut Girl and Flamingo Girl start locked and cost 1,000 and 2,000 coins; they have five outfits each, the last one legendary (gold ring, sparkles). You can look at a locked character and try its outfits on, but not run with it.
- **Maps:** Shoreline and six more that open as the best distance grows, or "Surprise me". Each has its own obstacles and quick-time event.
- **Coins:** collected in a run, spent on outfits on the home screen. Tap a locked outfit to try it on, then Buy. They do **not** change the score. Outfits a player had already opened by distance stay theirs.
- **Extras:** boss chase from 2,000 m, day and night, first-run lesson, records, settings.

## Files

| Path | What it is |
| --- | --- |
| `index.html` | The whole game: styles, markup and code |
| `three.min.js`, `vendor/` | three.js r128, model loader, mesh decoder |
| `models/*.glb` | Characters, Chickcharney, shark, crab |
| `models/<character>_<outfit>.glb` | An outfit that is a complete model of its own. Same skeleton as the classic one, so it uses the same movements. About 350 KB each, fetched when somebody looks at it |
| `models/props/` | Scenery; `_lo` and `_far` are lighter copies for distance |
| `models/moves.bin` | Running, jumping, rolling, tripping and getting up, baked from the Mixamo files |
| `music/` | Four music tracks |
| `art/` | The funny end-screen drawings, one per way a run can end |
| `godot/` | The same game as a Godot 4.4 project, see below |
| `CREDITS.md` | Where every sound comes from and its licence. Keep it up to date for the App Store |
| `sfx/`, `gulls.mp3`, `owl-creep.mp3` | Sound effects and ambience |
| `maps/` | Location thumbnails |
| `UNITY-HANDOFF.md` | Everything needed to rebuild the game in Unity |
| `cloudflare/` | Publishing script and the small worker that serves the files |
| `music-10min.mp3`, `tropical-loop.wav` | Old music, no longer used or published. Safe to delete |

## Where things are in `index.html`

Search for these names:

| Area | Search for |
| --- | --- |
| Music player and crossfades | `const Music` (`files` lists the tracks, `fade` is the crossfade in seconds) |
| Sound effects | `function sfx` |
| Captured animation | `loadMoves`, `chooseMove`, `fitMoves`, `wear` |
| Physics, jumping, landing | `function update`, `hop`, `landed`, `blocked` |
| Running into things | `stumble`, `FALLS`, `falling`, `downPose`, `fling`, `KNOCK` (which sound each obstacle makes) |
| Home screen turns | `lookRound` |
| Road heights | `FLOOR` |
| Coins and milestones | `seedCoins`, `coinTick`, `grab`, `milestone` |
| Maps | `THEMES` (colours), `MAPS` (names, unlock distances), `BUILD` (scenery) |
| Obstacles | `spawnAt`, `obsTpl` |
| Quick-time events | `QDEF`, `startQte`, `updateQte`, `startTurnQ` |
| Outfits and the shop | `OUTFITS` (prices), `owns`, `tryOutfit`, `buyOutfit`, `DYE`, `HATS`, `SWATCH` |
| What unlocks a character | `UNLOCK`: coins, metres, runs, or "Coming soon" (examples are in the comment above it). Change it in `godot/scripts/data.gd` too |
| Outfits with their own model | fourth field in `OUTFITS`, `HEADY` (keeps every outfit the same size), `fetchSkin`, `settleSkins` |
| Home screen scene | `buildStage`, `SUNSET` |
| Smooth loading of the next road | `legSteps`, `legAhead`, `warm` |

## The iPhone app

`app/` packs the web game into an iPhone app that plays offline. Steps to the App Store are in `app/README.md`, the store text and pictures in `app/store/`. GitHub builds it on a Mac after each change to `app/`.

## Rules worth keeping

- **Ground is height 0.** Each map's road surface is lined up to 0 with `FLOOR`. A new map needs its own value or feet will sink or float.
- **Physics runs in steps of 1/120 s** and collisions are swept, so results match at any frame rate. Obstacle hit boxes are measured from the models.
- **Scenery is built a little per frame** (`yield` in each builder) and sent to the graphics chip before it is visible. New builders should `yield` inside long loops.
- **Shared meshes** need `geometry.userData.shared = true`, or they are deleted with the road they were on.
- **Everything heard goes through one of two channels:** `master` (effects) or `tunes` (music). iPhones ignore `audio.volume`, so always use these.
- **If models fail to load,** simple built-in characters and scenery are used.
- **Events must agree with their prompt.** A threat comes from the side you are told to steer away from (`side` in `startQte`), and never stops on the open lane.
- **Nothing passes through the runner.** Low things trip you (over the top, then face or back), tall ones knock you back and are knocked off the road. Moves pressed while down are remembered. A new obstacle needs an entry in `KNOCK`, in the same order as `OBST`, and in `godot/scripts/data.gd`.
- **Every sound needs a line in `CREDITS.md`** with a licence that allows commercial use.
- No brand logos on characters. The owl is called the Chickcharney in all visible text.

## The Godot version

Open `godot/project.godot` in Godot 4.4. It has the same maps, characters, coins, shop and rules, and reads the same saved progress in a browser. Its models, textures and most sounds are converted from the web game, so change those in the web game first.

| Do this | Command, from the project folder |
| --- | --- |
| Convert models, scenery and sounds again after changing the web game | `NODE_PATH=$(npm root -g) xvfb-run -a sh godot/tools/rebuild.sh` (needs a display or xvfb: without one the crowds come out empty) |
| Make the browser build, in `godot/build` | `sh godot/tools/web.sh` |
| Add or replace a captured movement in `models/moves.bin` | `godot --headless --path godot -s tools/bake_moves.gd -- name=/path/Clip.fbx` (Mixamo, FBX) |
| Test the rules | `cd godot && godot --headless --fixed-fps 60 --path . res://tests/rules.tscn -- hits` (also `events`, `turns`, `shop`, `hearts`, `cards`, `pickups`, `bot`, `soak`). `bot` plays whole runs and fails on a fall with nothing there or a gap in the coin trail |

**Hearts and pickups, both versions.** Three hearts; every hit costs one and brings the Chickcharney closer. Conch salad gives one back, a piña colada doubles the score for 12 s, a magnet pulls coins for 10 s, and a phone card (2 in 100 pickups) is an extra life, kept between runs, three at most. Falling into the swamp ends the run whatever you have left. The coin trail (`seedCoins`, `seed_coins`) always follows an open lane.

**Loading in a browser.** The home screen comes up first; `scripts/later.gd` reads in the rest behind it. `tools/web.sh` splits the data: `index.pck` (home, beach, Bay Street), `outfits.pck` (recoloured outfits), `later.pck` (the other maps), and one `skin_<name>.pck` per outfit or character with a model of its own, fetched when you look at it (`scripts/later.gd`, `form`). Music and end-screen drawings are separate files, and the page itself plays the music (`web/shell.html`). The engine in `web/engine.zip` is Godot 4.4.1 with only the parts this game uses, made by `tools/engine.sh`; it has no physics and no WOFF2, so use TTF fonts. It prints two notes about missing physics and one about an empty font at start; they are harmless. First download: 11 MB, was 30.

To publish the browser build at https://island-dash-godot.potcake.workers.dev, make it first, then run the publishing command below with `godot` at the end. The iPhone app uses the web version, see `app/`.

## Publishing

GitHub Pages updates when `main` is pushed. For Cloudflare, add new files to git first (the script publishes tracked files only), then:

```bash
CLOUDFLARE_ACCOUNT_ID=<account id> CLOUDFLARE_API_TOKEN=<token> python3 cloudflare/deploy.py
```

The web game has two addresses, updated together by that script: https://island-dash.potcake.workers.dev and https://island-dash-53o.pages.dev (some networks and apps block `workers.dev`). Each address keeps its own saved progress in a browser.

When a model or sound changes but keeps its name, raise the `?2` after it in `index.html`, or returning players keep the old one for a day. A new file type must be added to `TYPES` in that script. Keep the token out of the repository.

## Saved on the player's device

`idBest` best distance, `idCoins` coins left to spend, `idOwned` outfits bought and characters unlocked (`char:coco`), `idRuns` top ten, `idStats` totals, `idOutfit`, `bbChar`, `bbMap`, `idSet` settings, `idTut` lesson done. Clearing browser data resets them. There is no online leaderboard.

## Checked, and not checked

**Checked** in an automated desktop browser: feet against the road on several maps, collisions at 30, 60 and 120 fps, all seven quick-time events won and lost, the lesson, music crossfades and both volume sliders, 28 corners in a row for memory growth, the no-models fallback, and home screen layouts for phone, tablet and laptop.

Every obstacle on every map was run into head on and from the side, slow and fast, in both versions. Both versions also start and play in Safari's engine (WebKit) on Linux. The live addresses (Cloudflare, the saved original and GitHub Pages) were opened and played in Chromium as an iPhone and in WebKit on 31 December 2026.

**Not checked:** a real iPhone or Chromebook. Frame rate, sound on iPhone and touch feel need a try on the devices themselves.

## Ideas for next

1. Capture a proper slide; it is the one main move still animated by hand.
2. More detail for the plain reef boulders, the cave's hanging rocks and the rocks around the shipwreck.
3. An online leaderboard.

## Credits

Music and sound effects made with ElevenLabs, details in `CREDITS.md`. Characters and scenery made with Tripo. Movement from Mixamo.

## Weather on Bay Street
Sun (half the time), fog or rain is picked at random when a run starts on Bay Street and each time you come back to it. The introduction is always sunny. Looks: `WX` in `index.html`, `WEATHER` in `godot/scripts/data.gd`. Add `?weather=sun`, `fog` or `rain` to either address to see one.
