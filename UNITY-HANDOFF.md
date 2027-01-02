# Island Dash: handoff for a Unity version

Island Dash is a finished Bahamas-themed 3D endless runner. It exists twice, with the same rules: a browser version (three.js, the original) and a Godot 4.4 version. This document is for whoever rebuilds it in Unity.

**The goal is the same game in Unity, not a new design.** The owner calls it "borderline perfect". Copy the numbers, looks and wording. Ask before changing any of them.

## 1. Start here

- **Code:** https://github.com/Robotril/wowzers, branch **`claude/eager-ritchie-wcu839`**. Do not start from `main`: it is older and lacks the coins, hearts, outfits, two characters and the Godot version.
- **Play the web version, which is the reference for how it should look and feel:** https://island-dash.potcake.workers.dev (same game: https://island-dash-53o.pages.dev)
- **Play the Godot version:** https://island-dash-godot.potcake.workers.dev
- **Older version, a fallback only:** https://island-dash-original.potcake.workers.dev
- Work on a new branch. Pushing to `main` republishes the GitHub Pages site. Leave the web version, the Godot version and the live links alone.

Read these in this order:

| File | Why |
| --- | --- |
| This file | Rules, numbers, traps |
| `godot/scripts/*.gd` (about 2,500 lines) | **The best source to port from.** Already split into classes, and close to C# |
| `index.html` | The original. Settles any question about look and feel |
| `HANDOFF.md` | How the web and Godot projects are organised and published |
| `CREDITS.md` | Where every sound and picture came from, and its licence |

| Godot script | Holds | Suggested Unity class |
| --- | --- | --- |
| `data.gd` | Maps, colours, prices, unlocks, all jokes and wording | ScriptableObjects |
| `state.gd` | Everything about the current run | `RunState` (plain class) |
| `game.gd` | Input, running, hits, falls, lesson, camera, game flow | `GameManager`, `PlayerMotor`, `CameraRig`, `Lesson` |
| `world.gd` | Roads, obstacles, coins, pickups, particles, light, weather, wildlife | `RoadManager`, `Spawner`, `CoinTrail`, `Effects`, `Atmosphere` |
| `events.gd` | Quick-time events, every way to be knocked out | `QuickTimeEvents`, `KnockOuts` |
| `owl.gd` | The Chickcharney and its boss chase | `Chickcharney` |
| `runner.gd`, `moves.gd` | Character poses, recorded movement, feet on the ground | `RunnerRig`, `MoveClips` |
| `ui.gd` | Every screen | UI |
| `sound.gd`, `save.gd` | Sound and music, saved progress | `AudioManager`, `SaveData` |
| `later.gd`, `post.gd` | Downloading in the background, screen effects | Probably not needed in an app |

## 2. Traps that will cost you time

1. **The model files will not simply import.** Every `.glb` uses `EXT_meshopt_compression`, `KHR_mesh_quantization` and WebP textures (`EXT_texture_webp`). Unity's glTFast documents the first two (meshopt needs the extra package `com.unity.meshopt.decompress`), but its WebP support is unclear. **Use the converter instead:** `cd tools/unity && npm install && npm run convert` writes all 63 models to `tools/unity/out` as plain GLB with PNG textures (about 92 MB, not in git). Triangle and bone counts were checked and are unchanged. They have not been opened in Unity yet.
   **Set metallic to 0 on every imported material.** The classic Shark Man, Pineapple Dude and Fish Girl files don't say how metallic they are, and the glTF default is fully metal, which turns them nearly black. The game itself uses simple non-metal shading. Characters also come in facing sideways and not at game size. Scale each one by `GLB[character].h * HEADY[character] / (height of its Head joint in the file)`, both in `index.html`, so every outfit of a character ends up the same size. `prepSkin` shows how to turn it to face forwards. Textures are used without gamma correction, so in Unity's linear colour mode the same light values will look different: match by eye against the web version.
2. **Roads, obstacles and event props are not model files.** They are built by code in `index.html` (`BUILD`, `OBST`). `models/props/` holds only single pieces such as palms and stalls. Do not model them again. `node godot/tools/export.js` opens the web game and writes everything, already assembled, to `godot/.raw` (about 84 MB, not in git):
   - `leg_<map>_<0|1|2|start|lesson>`: whole road stretches
   - `things`: obstacles, event props, pickups, coin. `props`: scenery. `life`: birds, fish and other wildlife
   - `char_<name>`: characters. `moves`: recorded movement
   - `tex/`: WebP textures. `sfx/`: the effects made by code, as WAV

   Each item is a `.json` beside a `.bin`. The JSON has `geos` (each of `p` position, `n` normal, `uv`, `c` colour, `i` index, `j`/`w` bones and weights is `[byte offset, number of values]` into the `.bin`, as 32-bit floats or unsigned integers), `mats`, and `tree` (nodes with `t` = position, quaternion, scale). `godot/tools/build.gd` reads this format and is the pattern for a Unity editor importer.
3. **Handedness.** The game uses right-handed axes, Y up, and the runner faces **-Z** while the road comes towards +Z. Unity is left-handed. Choose one conversion, apply it everywhere, and check that "swipe left" still moves left on screen. The simplest is Unity `z` = minus the original `z`, so that the runner faces +Z. Note that glTFast flips X instead, so imported models need a half turn to match.
4. **The character skeletons are not in a T-pose, and differ from each other.** Recorded movement is stored as the turn from a T-pose and refitted to each character (`fitMoves` in `index.html`, `Runner.build` and `move` in Godot). Mixamo bone names are used (`mixamorig:Hips` and so on), so Unity's Humanoid avatar is worth trying first. If proportions or feet look wrong, port the refitting.
5. **Feet are placed by measuring the body, not by a fixed offset.** Each frame the lowest point of the posed body is put on the ground (`lowest`). Without that, characters float or sink, each by a different amount.
6. **Two kinds of outfit.** Some are complete models (`models/<character>_<outfit>.glb`). Others are the classic model with recoloured clothes, some with a hat (`DYE` and `HATS` in `index.html`): Bucket Hat, Junkanoo, Tuxedo, Captain, Scuba. The export step writes their textures and hats too.
7. **Do not use Rigidbody physics for the runner.** Movement is simple arithmetic in steps of 1/120 s, and hits are checked by hand over the distance covered since the last frame. That is why it plays the same at any frame rate and has no phantom hits, which the owner complained about more than once.
8. **Fonts:** use `godot/assets/fonts/*.ttf` (Spicy Rice for titles, Overlock for text). The ones in `fonts/` are for browsers only.

## 3. The game

You run from the **Chickcharney**, an owl-like creature from Andros folklore. Score = metres survived plus bonuses. The score does not include coins.

**Controls.** Swipe left or right: change lane, or turn at a corner. Swipe up or tap: jump. Swipe down: slide. Swipe down in the air: dive, landing in a roll. Keyboard: arrows or WASD, Space to jump. A swipe counts after 28 pixels, without waiting for the finger to lift. One finger can make several swipes in a row. Use whichever finger touched last, not "touch number 0": iPhones number touches unpredictably, and that bug once made the game impossible to play there.

### Movement numbers

| What | Value |
| --- | --- |
| Lanes | 3, each 2.1 m wide; road half-width 3.3 m |
| Speed | `min(14 + distance * 0.005, 36)` m/s, so top speed at 4,400 m |
| Jump | 10 m/s upwards, gravity 28: about 1.79 m high, 0.71 s long |
| Dive | downward speed at least 13 m/s |
| Slide | 0.72 s (0.7 s during an event, 1.2 s under the parade banner) |
| Jump remembered | 0.18 s before landing |
| Lane change | spring, no overshoot: `speed += ((target - lane) * 484 - speed * 44) * step` |
| After a hit | can't be hurt for 1.0 s, and speed builds back up over 0.5 s |
| Steps | 1/120 s. One frame never counts for more than 0.05 s |

### Obstacles

Three types: `crate` (jump over), `limbo` (slide under), `coral` (go round). Sizes are half-width, half-depth and top, in metres:

| Map | Crate (jump) | Limbo (slide) | Coral (go round) |
| --- | --- | --- | --- |
| `beach` | crate: 0.80, 0.49, 1.00<br>cooler: 0.74, 0.45, 1.09 | bamboo: 1.09, 0.14, 2.12 | shells: 1.09, 1.03, 2.43 |
| `street` | crate: 0.80, 0.49, 1.00<br>plank: 1.17, 0.35, 0.78 | barrier: 1.20, 0.25, 1.96 | cart: 1.15, 0.81, 2.34 |
| `forest` | log: 0.98, 0.38, 0.97 | branch: 1.24, 0.52, 2.10 | rock: 0.78, 0.70, 2.04 |
| `ocean` | chest: 0.79, 0.62, 0.83 | spar: 1.19, 0.23, 1.90 | coral: 0.82, 0.61, 2.15 |
| `junk` | drums: 0.93, 0.43, 0.86 | fringe: 1.10, 0.15, 2.15 | dancer: 0.96, 0.34, 2.35 |
| `wreck` | barrel: 0.46, 0.44, 0.85<br>crate: 0.80, 0.49, 1.00 | spar: 1.11, 0.19, 2.00 | barrel: 0.85, 0.59, 2.08 |
| `pigs` | pig: 0.54, 0.28, 0.90<br>coconut: 0.70, 0.30, 0.92 | bamboo: 1.05, 0.10, 1.95 | shells: 1.12, 1.03, 2.30 |

- **Hit test** (`blocked` in `game.gd`), swept from the last frame to this one: sideways distance under `0.34 + min(1, half-width) * 0.72`. Depth from `-(half-depth * 0.85 + 0.18)` to `half-depth * 0.5`. A crate is cleared when your height is above its top minus 0.16 (minus 0.4 once you are past the middle). A limbo is cleared by sliding or diving.
- **Spacing:** every `max(11, 26 - distance * 0.003)` m plus up to 8 m at random.
- **Mix:** 32% crate, 26% limbo, 42% coral. A second obstacle in another lane gets likelier with distance (`min(0.45, distance * 0.00025)`, plus 0.4 for coral). One lane always stays open.
- **Nothing passes through the runner.** Low things trip you over the top (two different falls). Tall ones throw you on your back and are knocked off the road. Moves made while down are remembered. Each obstacle has its own impact sound (`KNOCK` in `data.gd`).
- **Near miss:** +25, times the combo, for close calls within 3 s of each other, with 0.32 s of slow motion.

### Hearts, coins and pickups

- Three hearts. Every hit costs one and brings the Chickcharney closer. Missing the vine, or not turning at a corner, ends the run whatever you have left. Only a phone card saves you then.
- Coins lie 2.3 m apart in one unbroken trail that always follows an open lane, sometimes arcing over a crate or passing low under a bar (`seed_coins`). During an event the trail moves over to show the safe way. Each coin in a row plays the next note of a rising steel-pan scale.
- A pickup appears every 170 to 260 m (the first after 120 to 180 m).

| Pickup | Effect |
| --- | --- |
| Conch salad | One heart back, or 10 coins if you are full. Only appears when you are hurt |
| Piña colada | Double score for 12 s. Alcohol, so it may raise the App Store age rating; the owner has not decided whether to change it |
| Magnet | Pulls coins in for 10 s |
| Phone card | 2 in 100 pickups. An extra life, kept between runs, three at most, used automatically |

### Roads and corners

The runner stays in place and the world moves. Road stretches are 118 m (ends in a left turn), 150 m (right) or 135 m (either way). The first is 130 m, the lesson 250 m. At a corner the whole world turns 90 degrees round the runner and the camera swings after it. The next stretch is made about 0.6 s after a corner, out of sight. Within 24 m of a corner, time slows to half and an arrow shows the way. A swipe in that stretch is remembered, and the turn itself happens from 0.4 m before the corner. After 2.6 m past it you hit the sign.

### Maps

| Map | Opens at best of | Event | Right answer |
| --- | --- | --- | --- |
| Nassau Shoreline (`beach`) | 0 m | Shark leaps from the water | Dodge away from it |
| Bay Street (`street`) | 0 m | Car skids across | Swerve away from it |
| Mangrove Cave (`forest`) | 1,000 m | Gap with a vine | Jump to grab it |
| Coral Reef Trail (`ocean`) | 2,500 m | Crab | Jump |
| Junkanoo Parade (`junk`) | 4,000 m | Swinging banner | Slide |
| Pirate Shipwreck (`wreck`) | 6,500 m | Falling mast | Jump |
| Pig Beach, Exuma (`pigs`) | 10,000 m | Charging pig | Dodge away from it |

"Mix" (the default) changes map at each corner among the open ones. Colours, fog and light are in `THEMES`. Day and night pass over 160 s. Bay Street picks its weather at random on each visit: sun 50%, fog 25%, rain 25% (`WEATHER`).

### Quick-time events

The first comes after 70 to 110 m, later ones every 55 to 155 m. Time slows to about a third, less so as you get further. The threat starts 15 m ahead. **The prompt and the threat must always agree:** it comes from the side you are told to move away from and never stops in the open lane. What counts is where you are when it arrives, not only whether you swiped. After a miss with hearts left, you still have until it touches you. The shark must dive back into the water afterwards.

### The Chickcharney

- Runs behind you: `2.4 + gap * 8` m back. The gap settles at 0.9, 0.62 or 0.36 with three, two or one heart.
- From time to time it swoops overhead, feints, goes quiet and then strikes, or dives at a red ring on your lane. Move out of the ring. It gets bolder up to 3,000 m.
- **Boss chase** at 2,000 m, then 2,000 m after each one ends: 15 s of dives that come faster and faster. Surviving gives +200.

### First run

A short lesson paints each move on the road (move, jump, slide, go round), slows time, and waits until you have done it. Then corners are explained. It is not repeated.

### Camera

62-degree vertical lens, widening by up to 9 degrees with speed. Distance behind: `clamp(3.4 / (tan(31°) * aspect), 7, 13)`. Height: `3.6 + distance * 0.2`. It looks at a point 1 m up and 12 m ahead. It follows sideways by 0.45 of your position, and looks at 0.3 of it. Each knock-out has its own side view (`dcam` in `events.gd`).

## 4. Characters, outfits and prices

| Character | Key | Price | Outfits (price) |
| --- | --- | --- | --- |
| Shark Man | `shark` | yours | Classic, Bucket Hat 150, Gym 200, Hawaiian 250, Streetwear 300, Junkanoo 500, Tech 600 |
| Pineapple Dude | `pine` | yours | Classic, Tuxedo 150, Shirtless 200, Surf Dude 250, Captain 500, Neon 600, Tropical King 800 |
| Fish Girl | `fish` | yours | Classic, Scuba 150, Swimsuit 200, Beach Vibes 250, Classy 300, Junkanoo 500, Galaxy 800 |
| Coconut Girl | `coco` | 1,000 | Classic, Hula Girl 250, Surfer Girl 300, Island Queen 600, Coconut Galaxy 1,500 |
| Flamingo Girl | `flam` | 2,000 | Classic, Tropical Chic 250, Beach Party 300, Neon Flamingo 600, Flamingo Royale 1,500 |

Coins buy everything; there is no real money anywhere. A locked character or outfit can be looked at and tried on, but not run with. The player always presses Unlock; nothing opens by itself. `UNLOCK` also supports opening by distance, by number of runs, or "Coming soon". The last outfit of each new girl is legendary: gold ring and sparkles. Glow and sparkle colours are in `OUTFITS`.

Each character has one skeleton of 65 bones and 9,000 to 18,000 triangles. Keep skirts, hair and hats from passing through the body, above all in the slide.

## 5. Movement clips

`models/moves.bin` holds 15 clips made from Mixamo recordings:

| Clip | Seconds | Used for |
| --- | --- | --- |
| `run1` / `run2` | 0.73 / 0.63 | Shark Man's run / everyone else's |
| `fast` | 0.53 | Blended in as speed rises |
| `jump`, `roll` | 0.72, 1.30 | Jump (stretched to fit the real arc), landing from a dive |
| `stumble`, `trip2` | 4.97, 2.77 | The two falls over low things |
| `kipup`, `standup` | 2.03, 1.67 | Getting back up |
| `look` | 2.23 | Glance over the shoulder |
| `turnl`, `turnr` | 1.17 each | Looking round on the home screen |
| `trip`, `trip1`, `soccer` | 1.55, 2.10, 1.60 | Short stumble; the other two are spare |

- **File format:** a 4-byte length (little-endian), that many bytes of JSON, then 16-bit signed numbers. Each frame is 92 numbers: 22 bones times a quaternion (x, y, z, w, divided by 32767), then hip position and ground height (divided by 10000, as a share of hip height). There are 770 frames. The JSON gives each clip's first frame `at`, count `n`, length `dur` and distance covered `dist`. Exact parts used for falls: `FALLS` in `game.gd`.
- The **slide**, vine swing, knock-outs and home-screen stances are not recordings. They are posed in code (`pose` in `game.gd`, `stance`, `limp` and `flail` in `runner.gd`).
- Moves flow into each other: the leftover difference fades over about 0.05 to 0.13 s per bone (`mv_tau`).
- The original Mixamo FBX files are not in the repository and must not be put there. The owner has them.
- The Chickcharney, reef shark and crab have no bones. Shaders bend them (`godot/shaders`). In Unity, either port those or cut the models into parts.

## 6. Screens

Everything must fit without scrolling from 320 x 568 up to iPad, upright and sideways, clear of the notch. Colours: dark blue `#0b2340`, aqua `#0f8fa6`, deep blue `#0d5f86`, gold `#ffc93c`, orange `#ff7a3d`, pale `#d6f1f4`. Main buttons are gold with a thick orange lower edge and press down.

- **Home:** the chosen character on a sunset beach, arrows to change, a dot for each outfit, place picker, Play. A tap on the character turns it once all the way round. Purse and records at top left, settings at top right. The owner likes this page; don't redesign it.
- **Places, records, settings:** places are stops on a jitney bus route. Records are a departures board with the top ten. Settings: music, effects, vibration, graphics.
- **In a run:** distance, hearts, phone cards, coins, best, and a bar showing how close the Chickcharney is. Mute button at top right. Prompts show an arrow in a ring that runs down.
- **Game over:** a funny drawing (`art/`, one for each of the ten ways a run can end), a joke (`JOKES` and `HITJOKE`), distance, best, coins, Run again and Home. On an iPhone 13 both buttons must show without scrolling. The owner asked for this specifically.

In all visible text the creature is called the Chickcharney, never an owl.

## 7. Sound

- **Files:** `music/` (four tracks), `sfx/`, `gulls.mp3`, `owl-creep.mp3`. Effects made by code (coins, chimes, horn and so on) come out as WAV with the export step, and are also in `godot/assets/sfx/`.
- Two volume channels: effects and music. Music starts by itself, shuffles the four tracks with 5 s crossfades, and never restarts when you crash or go home. It dips briefly when a run ends.
- Each map has its own background sound, and footsteps match sand, wood or road. When a car hits you, a voice asks if you are okay.
- **Do not use `music-10min.mp3` or `tropical-loop.wav`.** Nobody knows where they came from.

## 8. Saved progress

Best distance, coins, phone cards, owned outfits (`fish:galaxy`) and characters (`char:coco`), worn outfit per character, chosen character and map, top ten runs, totals, settings, lesson done. The Godot list is `KEYS` in `save.gd`. Nothing leaves the device: no accounts, ads, tracking or online scores. Progress from the web version will not carry over to a Unity app.

## 9. iPhone and App Store

- `app/` already holds an iPhone app made from the web version, with icon, launch screen, six store pictures, listing text and age-rating answers in `app/store/`. It built on a Mac at GitHub and opened in the iPhone simulator. It has not been on a real iPhone or sent to Apple. Reuse the store material; retake the pictures if the Unity version looks different.
- Planned app ID: `com.potcake.islanddash`. Only one of the two apps can use it, so settle on web or Unity before the first upload.
- The privacy page is https://island-dash.potcake.workers.dev/privacy.html. It says nothing is collected. **Unity's own analytics, ads and crash reporting must stay off,** or that page and the store answers become untrue.
- Keep: upright and sideways play, the silent switch, vibration on hits, and no home-swipe accidents during play.
- Before release, the owner has to confirm that the ElevenLabs and Tripo plans the art and sound were made on allow commercial use.

## 10. Suggested order

1. Convert the models and import one character. Get running, jumping and sliding right, with feet on the ground.
2. Port `data.gd` and `state.gd`, then movement and hits, on a plain grey road with boxes. Match the numbers above.
3. Import the roads and obstacles from `godot/.raw`. Corners, coins and hearts on the Shoreline.
4. The Chickcharney, events, falls and knock-outs, lesson.
5. The other maps, weather, day and night, wildlife.
6. Screens, outfits, saving, sound.
7. Test on a real iPhone, then store work.

**Show the owner something playable after step 3.**

## 11. How to tell it is right

`godot/tests/rules.gd` lists the rules as automatic tests. Port the important ones:

- Hit every obstacle on every map, head on and from the side, at low and high speed: never run through, never hit by nothing.
- Same results at 30, 60 and 120 frames a second.
- Every event won and lost, in every lane, with prompt and threat agreeing.
- A bot plays whole runs without an unexplained fall or a gap in the coins.
- All 31 outfits run, jump, slide and fall without clothes passing through the body.
- Every purchase works, is saved, and is still there after closing the app.
- Play the web version and the Unity version next to each other on the same phone.

## 12. Known gaps

- The web version did not open on one iPhone 16, though it works on an iPhone 13. The cause is not known. It may be the phone's network and not the game.
- Neither version has been measured for frame rate on real phones.
- The slide is animated by hand; a recorded one would look better.

## 13. What the owner asked for along the way

Keep it simple and don't overthink it. Small changes only to the home page. No phantom hits. No phasing through objects, hats or hair. Funny end screens. Sounds that match what you hit. Everything licensed for commercial use. No brand logos on clothes. No pirate girl character. Plain language when explaining things.
