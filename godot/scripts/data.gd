class_name Data
# Everything that is a plain list of facts: maps, outfits, words.
const LW := 2.1      # lane width
const PH := 3.3      # half the width of a road, so a corner is 6.6 across
const THEMES := {
	"beach":  {"name": "Nassau Shoreline", "top": 0x5b4fa8, "bot": 0xffb27f, "near": 25, "far": 110, "light": .58, "sun": .9, "sun_col": 0xffc48a, "disk": 0xffa040, "cloud": 0xffb3b8, "sea": 0xffd9c8, "mood": [0xffd9bf, 0x8f6f86, 0xfff0c0], "floor": .08},
	"street": {"name": "Bay Street", "top": 0x3a9ade, "bot": 0xbcdaef, "near": 25, "far": 110, "light": .6, "sun": .76, "mood": [0xdcecff, 0xffe0bc, 0xfff6c0], "floor": .08},
	"forest": {"name": "Mangrove Cave", "top": 0x16303a, "bot": 0x6c9a86, "near": 14, "far": 78, "light": .84, "sun": .62, "mood": [0xb4e6a2, 0x5a4a2a, 0xd8ffb0], "floor": .11},
	"ocean":  {"name": "Coral Reef Trail", "top": 0x0b5f93, "bot": 0x2bb7cf, "near": 8, "far": 60, "light": .7, "sun": .5, "mood": [0xa6ecff, 0x3f7a8a, 0xbff4ff], "floor": .08},
	"junk":   {"name": "Junkanoo Parade", "top": 0x2d1b69, "bot": 0xff9f6e, "near": 22, "far": 100, "light": .62, "sun": .75, "sun_col": 0xffd2a8, "disk": 0xff7a3a, "cloud": 0xffa8c0, "mood": [0xffcadb, 0x7a4a6a, 0xffd6a0], "floor": .08},
	"wreck":  {"name": "Pirate Shipwreck", "top": 0x3f5f7f, "bot": 0xc5d4da, "near": 16, "far": 85, "light": .66, "sun": .7, "sun_col": 0xe8eef2, "disk": 0xf2f2e6, "cloud": 0xdde3e8, "sea": 0xb8cdd2, "mood": [0xd0dce6, 0x6a5a4a, 0xe6eef2], "floor": .105},
	"pigs":   {"name": "Pig Beach, Exuma", "top": 0x1a9fe0, "bot": 0xbfe9fb, "near": 28, "far": 120, "light": .6, "sun": .82, "sea": 0xc6fff6, "mood": [0xe8f8ff, 0xffe8c8, 0xffffff], "floor": .08}}
# Bay Street's weather: picked at random when a run starts there and each time you come back to it
const WEATHER := {
	"sun":  {"top": 0x1d84dc, "bot": 0xa9dbf9, "near": 44, "far": 125, "light": .6, "sun": .95, "clouds": .4, "disc": Vector2(1, 1)},
	"fog":  {"top": 0x93a8b6, "bot": 0xc6d1d6, "near": 11, "far": 74, "light": .72, "sun": .4, "sun_col": 0xf2efe6, "disk": 0x8a8674, "cloud": 0xd4dce0, "clouds": .25},
	"rain": {"top": 0x46596b, "bot": 0x8d9eaa, "near": 17, "far": 86, "light": .66, "sun": .34, "sun_col": 0xdfe8f0, "disk": 0x2c3338, "cloud": 0x7f8d99, "clouds": 1.0, "disc": Vector2(0, 0)}}
const SUNSET := {"top": 0x3b6fc0, "bot": 0xffa878, "near": 40, "far": 150, "light": .7, "sun": .85, "sun_col": 0xffd0a0, "disk": 0xffc060, "cloud": 0xffb9a0, "sea": 0xffe6d6}
# [id, name, metres needed to open it]
const MAPS := [["mix", "Mix", 0], ["beach", "Shoreline", 0], ["street", "Bay Street", 0], ["forest", "Mangrove", 1000], ["ocean", "Coral Reef", 2500], ["junk", "Junkanoo", 4000], ["wreck", "Shipwreck", 6500], ["pigs", "Pig Beach", 10000]]
const MAPDESC := {"beach": "Pink sand, conch stands, sharks close in.", "street": "Downtown Nassau. Mind the traffic.", "forest": "Boardwalk under the cave rock.", "ocean": "Along the sea floor, past the crabs.", "junk": "Bay Street at parade time.", "wreck": "What’s left of a pirate deck.", "pigs": "The swimming pigs of Exuma. They charge."}
const START := ["shark", "pine", "fish"]   # yours from the beginning
const ORDER := ["shark", "pine", "fish", "coco", "flam"]
const NAMES := {"shark": "Shark Man", "pine": "Pineapple Dude", "fish": "Fish Girl", "coco": "Coconut Girl", "flam": "Flamingo Girl"}
# Who is locked when a new game starts, and what opens them. Change this line to change the requirement:
#   {"coins": 1000}  costs that many coins           {"meters": 2500}        after a run that long
#   {"runs": 20}     after that many runs            {"soon": "Coming soon"} can't be opened yet, shows these words
# The player always has to press Unlock; nobody is opened automatically. Keep it the same as UNLOCK in index.html.
const UNLOCK := {"coco": {"coins": 1000}, "flam": {"coins": 2000}}
# [id, name, price, model]. Without a model the outfit is a recolour and a hat on the classic model. With one it is a complete model of its own, assets/char/<character>_<id>, with the same skeleton and movements.
# glow: how much its bright parts light up, spark: colour of the sparkles around it, top: a legendary one (gold ring)
const OUTFITS := {
    "shark": [["classic", "Classic", 0], ["hat", "Bucket Hat", 150], ["gym", "Gym", 200, {}], ["hawaii", "Hawaiian", 250, {}], ["street", "Streetwear", 300, {}], ["junk", "Junkanoo", 500], ["tech", "Tech", 600, { "glow": 0.5 }]],
    "pine":  [["classic", "Classic", 0], ["tux", "Tuxedo", 150], ["shirtless", "Shirtless", 200, {}], ["surf", "Surf Dude", 250, {}], ["captain", "Captain", 500], ["neon", "Neon", 600, { "glow": 0.5 }], ["king", "Tropical King", 800, {}]],
    "fish":  [["classic", "Classic", 0], ["scuba", "Scuba", 150], ["bikini", "Swimsuit", 200, {}], ["beach", "Beach Vibes", 250, {}], ["classy", "Classy", 300, {}], ["junk", "Junkanoo", 500], ["galaxy", "Galaxy", 800, { "glow": 0.35, "spark": "c9a2ff" }]],
    "coco":  [["classic", "Classic", 0], ["hula", "Hula Girl", 250, {}], ["surf", "Surfer Girl", 300, {}], ["queen", "Island Queen", 600, {}], ["galaxy", "Coconut Galaxy", 1500, { "glow": 0.45, "spark": "7fe9ff", "top": 1 }]],
    "flam":  [["classic", "Classic", 0], ["chic", "Tropical Chic", 250, {}], ["party", "Beach Party", 300, {}], ["neon", "Neon Flamingo", 600, { "glow": 0.4 }], ["royal", "Flamingo Royale", 1500, { "glow": 0.12, "spark": "ffd76a", "top": 1 }]] }
const SWATCH := { "shark:classic": "2fb4c0", "shark:hat": "ffb23e", "shark:junk": "ff3d6e", "pine:classic": "ffd98a", "pine:tux": "24242c", "pine:captain": "ba202a", "fish:classic": "ff8f73", "fish:scuba": "1896a0", "fish:junk": "ff4682", "shark:gym": "3a4a8c", "shark:hawaii": "f2b632", "shark:street": "3a3a44", "shark:tech": "22c7e8", "pine:shirtless": "3f7f78", "pine:surf": "5b9fb5", "pine:neon": "b03be0", "pine:king": "c8202f", "fish:bikini": "ff6f91", "fish:beach": "35b8b8", "fish:classy": "f6f1ea", "fish:galaxy": "7a4ad8", "coco:classic": "8a5a3a", "coco:hula": "6fb03a", "coco:surf": "3fb3b0", "coco:queen": "1f8a4c", "coco:galaxy": "5a35b8", "flam:classic": "ff6fa5", "flam:chic": "ffc4d6", "flam:party": "ff8a4c", "flam:neon": "ff2bd6", "flam:royal": "e0487f" }
static func info(k: String, o: String) -> Array:
	for x in OUTFITS[k]:
		if x[0] == o: return x
	return OUTFITS[k][0]
static func form(k: String, o: String) -> String: return k + "_" + o if info(k, o).size() > 3 else k   # which model file an outfit uses
const FEST := [0xff3d6e, 0xffc93c, 0x2ec4b6, 0x7b2cbf, 0xff8a3d, 0x3a86ff, 0x8ac926]
const SURF := {"beach": "sand", "pigs": "sand", "ocean": "reef", "forest": "wood", "wreck": "wood", "street": "road", "junk": "road"}
const EVENTS := {"beach": "shark", "ocean": "crab", "street": "car", "forest": "vine", "junk": "banner", "wreck": "mast", "pigs": "pig"}
const JOKES := {
	"owl": ["Chickcharney’d!", ["Folks on Andros say never cross a Chickcharney. Now you know why.", "The Chickcharney can turn its head all the way round. You couldn’t turn on the speed.", "Legend says a Chickcharney brings bad luck. Today it brought it personally."]],
	"wall": ["Sign: 1, You: 0", ["The sign had one job and it did it. You also had one job.", "Big yellow arrows. Bigger than you. And still.", "You found the sign. The sign found you harder."]],
	"shark": ["Snack Attack", ["The shark says it was only a little nibble.", "You went shark-spotting. The shark spotted you first.", "Sharks love fast food, and you were very fast."]],
	"crab": ["Pinched!", ["That crab was being really shellfish.", "Ten legs and it still beat you in a straight line.", "You got clawed and the crab didn’t even say sorry."]],
	"car": ["Hit and Run(ner)", ["Bay Street traffic: 1. Pedestrian rights: 0.", "Look both ways. Then look again. It’s Nassau.", "The driver swears you came out of nowhere. You say the same."]],
	"vine": ["Swing and a Miss", ["You reached for the vine and grabbed fresh air. The vine is fine, thanks.", "Tarzan would like a quiet word.", "Mangroves 1, upper body strength 0."]],
	"banner": ["Parade Foul", ["You got out-danced by a flag on a stick.", "Junkanoo rule one: duck when the feathers swing.", "The crowd cheered. Not for you."]],
	"mast": ["Timber!", ["A three-hundred-year-old ship finally got its revenge.", "Captain’s log: the new deckhand tripped over the obvious.", "You walked the plank, then the plank walked you."]],
	"pig": ["Hogwashed", ["Flattened by a pig on holiday. Exuma sends its regards.", "That pig has been training its whole life for this moment.", "You brought home the bacon. The bacon brought you down."]]}
const DIE_LEN := {"owl": 2.4, "wall": 2.1, "shark": 2.4, "crab": 2.4, "car": 2.3, "vine": 2.0, "banner": 2.1, "mast": 2.1, "pig": 2.2}
const BURST := {"CHOMP!": "ff3b3b", "PINCH!": "ff7a3d", "BAM!": "ffe14d", "BONK!": "29b6f6", "WHACK!": "c77dff", "OINK!": "ff8fab", "BOSS!": "ff3b3b", "SPLOOSH!": "5ec27a", "GOTCHA!": "ff3b3b"}

static func c3(hex: int) -> Vector3: return Vector3((hex >> 16) & 255, (hex >> 8) & 255, hex & 255) / 255.0
static func smooth(a: float, b: float, x: float) -> float: var t := clampf((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
static func eq(v: Vector3) -> Quaternion: return Quaternion(Vector3.RIGHT, v.x) * Quaternion(Vector3.UP, v.y) * Quaternion(Vector3.BACK, v.z)   # turns in x, y, z order
static func commas(n: int) -> String:
	var s := str(n); var o := ""
	for i in s.length(): o += ("," if i and (s.length() - i) % 3 == 0 else "") + s[i]
	return o
static func map_need(k: String) -> int:
	for m in MAPS:
		if m[0] == k:
			return m[2]
	return 0
# what each obstacle sounds like when you run into it
const KNOCK := {"beach_crate_0": "crate", "beach_crate_1": "cooler", "beach_limbo_0": "bamboo", "beach_coral_0": "shells", "street_crate_0": "crate", "street_crate_1": "plank", "street_limbo_0": "barrier", "street_coral_0": "cart", "forest_crate_0": "log", "forest_limbo_0": "branch", "forest_coral_0": "rock", "ocean_crate_0": "chest", "ocean_limbo_0": "spar", "ocean_coral_0": "coral", "junk_crate_0": "drums", "junk_limbo_0": "fringe", "junk_coral_0": "dancer", "wreck_crate_0": "barrel", "wreck_crate_1": "crate", "wreck_limbo_0": "spar", "wreck_coral_0": "barrel", "pigs_crate_0": "pig", "pigs_crate_1": "coconut", "pigs_limbo_0": "bamboo", "pigs_coral_0": "shells"}

# when an ordinary obstacle took your last heart, the joke is about that
const HITJOKE := {"crate": "Beaten by a box of fruit. The mangoes send their regards.", "cooler": "The cooler was full of cold ones. You were just out cold.", "shells": "You ran into a pile of conch. The conch had right of way.", "bamboo": "It’s called limbo. The idea is to go under.", "barrier": "Roadworks since 1998 and you found the one barrier.", "plank": "You walked into the plank. That’s not how pirates do it.", "cart": "The fruit cart was parked. You were the traffic.", "log": "That log has been lying there for forty years. Good timing.", "branch": "The mangrove put out one arm and that was that.", "rock": "The rock didn’t move. It has never moved. That’s the thing about rocks.", "chest": "You finally found treasure. With your shins.", "spar": "Duck. The word you were looking for was duck.", "coral": "Coral takes a hundred years to grow and one second to win.", "drums": "You came in on the wrong beat, straight through the drums.", "fringe": "Taken out by crepe paper. Crepe paper!", "dancer": "You bumped the lead dancer mid-routine. They kept the rhythm. You didn’t.", "barrel": "The barrel was empty. So was your plan.", "pig": "The pig was napping. Now you both are.", "coconut": "Coconut 1, head 0."}
const SAY := ["Ay! You okay, baby?!", "Ey! You alright, boss?!", "Mind my car, man! You okay?", "Oh my goodness! Are you okay?!"]
const HP := 3
const UPS := {"salad": 0.0, "colada": 12.0, "magnet": 10.0, "card": 0.0}   # pickups and how long they last
const EARLY := ["beach", "street"]   # the maps that are open from the start; the rest arrive just after the home screen
