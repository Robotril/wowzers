# Island Dash: handoff

A Bahamas-themed 3D endless runner that plays in the browser. No build step: open `index.html` through any web server and it runs.

- **Play (Cloudflare):** https://island-dash.potcake.workers.dev
- **Play (GitHub Pages):** https://robotril.github.io/wowzers/
- **Code:** `Robotril/wowzers`, branch `main`

## What the game does

- **Goal:** outrun the Chickcharney. The score is the distance survived, plus close-call bonuses.
- **Moves:** change lane, jump, slide, dive (swipe down in the air). Corners are quick-time turns.
- **Characters:** Shark Man, Pineapple Dude, Fish Girl. Each has three outfits, opening at 0, 400 and 1,200 m.
- **Maps:** Shoreline and six more that open as the best distance grows, or "Surprise me". Each has its own obstacles and quick-time event.
- **Coins:** counted per run and in total. They do **not** change the score and do **not** unlock anything yet.
- **Extras:** boss chase from 2,000 m, day and night, first-run lesson, records, settings.

## Files

| Path | What it is |
| --- | --- |
| `index.html` | The whole game: styles, markup and code |
| `three.min.js`, `vendor/` | three.js r128, model loader, mesh decoder |
| `models/*.glb` | Characters, Chickcharney, shark, crab |
| `models/props/` | Scenery; `_lo` and `_far` are lighter copies for distance |
| `models/moves.bin` | Running, jumping, rolling, tripping and getting up, baked from the Mixamo files |
| `music/` | Four music tracks |
| `sfx/`, `gulls.mp3`, `owl-creep.mp3` | Sound effects and ambience |
| `maps/` | Location thumbnails |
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
| Road heights | `FLOOR` |
| Coins and milestones | `seedCoins`, `coinTick`, `grab`, `milestone` |
| Maps | `THEMES` (colours), `MAPS` (names, unlock distances), `BUILD` (scenery) |
| Obstacles | `spawnAt`, `obsTpl` |
| Quick-time events | `QDEF`, `startQte`, `updateQte`, `startTurnQ` |
| Outfits | `OUTFITS`, `DYE`, `HATS`, `SWATCH` |
| Home screen scene | `buildStage`, `SUNSET` |
| Smooth loading of the next road | `legSteps`, `legAhead`, `warm` |

## Rules worth keeping

- **Ground is height 0.** Each map's road surface is lined up to 0 with `FLOOR`. A new map needs its own value or feet will sink or float.
- **Physics runs in steps of 1/120 s** and collisions are swept, so results match at any frame rate. Obstacle hit boxes are measured from the models.
- **Scenery is built a little per frame** (`yield` in each builder) and sent to the graphics chip before it is visible. New builders should `yield` inside long loops.
- **Shared meshes** need `geometry.userData.shared = true`, or they are deleted with the road they were on.
- **Everything heard goes through one of two channels:** `master` (effects) or `tunes` (music). iPhones ignore `audio.volume`, so always use these.
- **If models fail to load,** simple built-in characters and scenery are used.
- No brand logos on characters. The owl is called the Chickcharney in all visible text.

## Publishing

GitHub Pages updates when `main` is pushed. For Cloudflare, add new files to git first (the script publishes tracked files only), then:

```bash
CLOUDFLARE_ACCOUNT_ID=<account id> CLOUDFLARE_API_TOKEN=<token> python3 cloudflare/deploy.py
```

A new file type must be added to `TYPES` in that script. Keep the token out of the repository.

## Saved on the player's device

`idBest` best distance, `idCoins` total coins, `idRuns` top ten, `idStats` totals, `idOutfit`, `bbChar`, `bbMap`, `idSet` settings, `idTut` lesson done. Clearing browser data resets them. There is no online leaderboard.

## Checked, and not checked

**Checked** in an automated desktop browser: feet against the road on several maps, collisions at 30, 60 and 120 fps, all seven quick-time events won and lost, the lesson, music crossfades and both volume sliders, 28 corners in a row for memory growth, the no-models fallback, and home screen layouts for phone, tablet and laptop.

**Not checked:** a real iPhone or Chromebook. Frame rate, sound on iPhone and touch feel need a try on the devices themselves.

## Ideas for next

1. Give coins a use, such as buying outfits.
2. Capture a proper slide; it is the one main move still animated by hand.
3. More detail for the plain reef boulders, the cave's hanging rocks and the rocks around the shipwreck.
4. An online leaderboard.

## Credits

Music and some sounds made with ElevenLabs. Characters and scenery made with Tripo. Movement from Mixamo. Gulls by vhio and owl by hunter4708 on freesound.org.
