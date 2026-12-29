extends RefCounted

# Brudet's library gives these political totals; the unnamed worlds stay unidentified here.
# Entries with "census": false (R-7, Smokva, Rock 77 and Krpa) are not worlds in that
# census. Bavarin, Dijkhaven and Touch are three of the New Republic's worlds and Ambar and Skamp are the two
# independent ones. Phoenix, Ledomat, Skrapa and Kalafat are four of Breece's.
const WORLD_COUNTS := {"New Republic": 24, "Breece": 7, "Engineeria": 5, "Cauliflower Confederation": 6, "Saint Confederation": 5, "Independent": 2}
## The Sea of Propuh lies south of Engineeria. Its planets and space rocks
## ("region": "sea") are placed inside SEA_RECT, in chart coordinates, with
## narrower buttons so five fit in a row; Skamp is on its western edge.
const SEA_RECT := Rect2(1, 119, 209, 66)
const SEA_BUTTON_WIDTH := 41.0
## Breecia's planets and rocks ("region": "breecia") are placed inside
## BREECIA_RECT, east of the Sea of Propuh, with the same narrow buttons as the sea.
## It has two rows of three, the first at y 159, level with the sea, the second at y 213.
const BREECIA_RECT := Rect2(219, 119, 132, 122)
## The New Republic's planets ("region": "republic") are placed inside REPUBLIC_RECT, east of
## Breecia, one to a row: y 159 and y 213. (Bavarin, its base in the Sea of Propuh, is in the
## sea's box.)
const REPUBLIC_RECT := Rect2(355, 119, 70, 122)
const REPUBLIC_BUTTON_WIDTH := 60.0
## The unknown worlds' grid lies below the Sea of Propuh, west of Breecia's second row.
const UNKNOWN_TOP := 206
const UNKNOWN_SIZE := 16
const UNKNOWN_COLUMNS := 11
const UNKNOWN_LEFT := 12.0
const UNKNOWN_STEP := 19.0
const PLANETS := [
	{"id": "otpornik", "name": "Otpornik", "faction": "Engineeria", "position": Vector2(40, 28), "terrain": "Port town / university", "description": "Its engineering school sheltered engineers from Blockovia after the Destruction of Block. Their rebuilding work helped found Engineeria."},
	{"id": "elektrika", "name": "Elektrika", "faction": "Engineeria", "position": Vector2(108, 28), "terrain": "Terrain unknown", "description": "One of Engineeria's first three planets. Elektrika joined while facing shortages and threats from hackers and the Republic."},
	{"id": "iskra", "name": "Iskra", "faction": "Engineeria", "position": Vector2(180, 28), "terrain": "Artificial city", "description": "Engineeria's artificial capital. Dense neighborhoods, gardens and ship canals surround the brightly lit Tower of Engineering."},
	{"id": "skoljka", "name": "Skoljka", "faction": "Engineeria", "position": Vector2(72, 88), "terrain": "Ocean / underwater city", "description": "An ocean planet with an underwater city built as an immigrant refuge. Pumps, airlocks and glass tunnels connect its neighborhoods."},
	{"id": "rudnik", "name": "Rudnik", "faction": "Engineeria", "position": Vector2(150, 88), "terrain": "Forest / mining port", "description": "A mining planet of broadleaf forests, rocky ledges and dangerous beasts. Cargo ships carry ore from its walled port to other worlds."},
	{"id": "paprika", "name": "Paprika", "faction": "Cauliflower Confederation", "position": Vector2(256, 28), "terrain": "Fields / forest villages", "description": "A founding Confederation planet of farming villages and common fields. A long forest road links its towns; wolves and bandits lurk nearby."},
	{"id": "brudet", "name": "Brudet", "faction": "Cauliflower Confederation", "position": Vector2(326, 28), "terrain": "Rivers / wetlands", "description": "A river world of bridges, fishing waters and wooded marshes. Its city has busy markets and a military headquarters recruiting for training."},
	{"id": "pomidor", "name": "Pomidor", "faction": "Cauliflower Confederation", "position": Vector2(394, 28), "terrain": "Council town", "description": "The Confederation's Council meets here. Narrow lanes, markets and unusual townhouses surround the central square and Council Hall."},
	{"id": "cichvarda", "name": "Cichvarda", "faction": "Cauliflower Confederation", "position": Vector2(256, 88), "terrain": "Terrain unknown", "description": "One of the Confederation's four founding planets in year 83, with two seats on the Big Council. Its landscape is not yet described."},
	{"id": "chvarak", "name": "Chvarak", "faction": "Cauliflower Confederation", "position": Vector2(326, 88), "terrain": "Mountains / farms", "description": "Mountain valleys hold terraced fields and livestock pastures. Ships heading toward Engineeria leave from the northern spaceport."},
	{"id": "artichoke", "name": "Artichoke", "faction": "Cauliflower Confederation", "position": Vector2(394, 88), "terrain": "Snow / frozen coast", "description": "A frozen war front. Artichoke rebelled against Republic drafts and for independence, then joined the Confederation. Trenches cross its snow."},
	{"id": "skamp", "name": "Skamp", "faction": "Independent", "region": "sea", "position": Vector2(22, 159), "terrain": "Autumn village / Harbour", "description": "An independent fishing village on the western edge of the Sea of Propuh, among red and orange trees."},
	{"id": "ambar", "name": "Ambar", "faction": "Independent", "region": "sea", "position": Vector2(63, 159), "terrain": "Mushroom forest / city", "description": "An independent planet of giant mushrooms and amber in the Sea of Propuh. Its city, Pajser, has a Mayor, and everyone knows the Mayor answers to Julius."},
	{"id": "bavarin", "name": "Bavarin", "faction": "New Republic", "region": "sea", "position": Vector2(105, 159), "terrain": "Desert / Republic base", "description": "A desert planet in the Sea of Propuh with a Republic base and an oasis village. Martin, the Admin, keeps his base here."},
	{"id": "smokva", "name": "Smokva", "faction": "Unclaimed space rock", "region": "sea", "position": Vector2(146, 159), "terrain": "Space rock / bar", "census": false, "description": "A small space rock in the Sea of Propuh with Krešo's bar on it. Ships land free on its pad; the drinks are not free."},
	{"id": "phoenix", "name": "Phoenix", "faction": "Breece", "region": "breecia", "position": Vector2(241, 159), "terrain": "Volcano / capital city", "description": "Breecia's capital, built of red stone and obsidian below a volcano. Lava runs through it in channels; President Gregorio rules from the palace."},
	{"id": "ledomat", "name": "Ledomat", "faction": "Breece", "region": "breecia", "position": Vector2(286, 159), "terrain": "Ice / harbour town", "description": "A harbour town on one of Breecia's ice planets: red houses, a stone quay and a frozen harbour."},
	{"id": "skrapa", "name": "Skrapa", "faction": "Breece", "region": "breecia", "position": Vector2(329, 159), "terrain": "Granite plateau / old school", "description": "The old KinderYouth school on a bare grey plateau by the sea, with tall rock stacks standing in the water. It is closed and guarded."},
	{"id": "rock77", "name": "Rock 77", "faction": "Unclaimed space rock", "region": "breecia", "position": Vector2(286, 213), "terrain": "Dead rock / meeting ground", "census": false, "description": "A dead rock a few hours from Phoenix, much smaller than a planet. There is no wind, so the survey flag on its meeting ground just hangs there."},
	{"id": "transfer_station", "name": "Krpa", "faction": "Independent dock", "region": "breecia", "position": Vector2(329, 213), "terrain": "Rock / patched dome and dock", "census": false, "description": "A cheap independent dock on a small rock, under a dome patched with whatever was cheap."},
	{"id": "kalafat", "name": "Kalafat", "faction": "Breece", "region": "breecia", "position": Vector2(241, 213), "terrain": "Coast / shipyard", "description": "Breecia's main shipyard and the flagship's home port: red stone quays, an emerald square and a civil harbour."},
	{"id": "dijkhaven", "name": "Dijkhaven", "faction": "New Republic", "region": "republic", "position": Vector2(390, 159), "terrain": "Canal city / polders", "description": "A Republic canal city on Nizina, on land lower than the sea. Dykes, mills and sea locks keep the water out. It makes engine coils for the Navy."},
	{"id": "touch", "name": "Touch", "faction": "New Republic", "region": "republic", "position": Vector2(390, 213), "terrain": "Wheat fields / market town", "description": "The Republic's grain planet, named after a hit in fencing: it has the oldest fencing school in the Republic. BugBeard's locusts hold its harbour."},
	{"id": "rock", "name": "R-7", "faction": "Unclaimed space rock", "region": "sea", "position": Vector2(188, 159), "terrain": "Space rock / cave", "census": false, "description": "A space rock far off the old survey lanes, much smaller than a planet. Old Republic scaffolding stands over its cave."},
]

static func entries() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for planet: Dictionary in PLANETS:
		var entry := planet.duplicate(true)
		entry["image"] = "res://assets/art/planet_map/%s.png" % entry["id"]
		entry["known"] = true
		entry.erase("census")
		result.append(entry)
	var index := 0
	for row in ceili(float(unknown_count()) / UNKNOWN_COLUMNS):
		for column in UNKNOWN_COLUMNS:
			if index >= unknown_count():
				break
			result.append({"id": "unknown_%02d" % index, "name": "UNKNOWN", "faction": "Unidentified world", "position": Vector2(UNKNOWN_LEFT + column * UNKNOWN_STEP, UNKNOWN_TOP + row * UNKNOWN_SIZE), "terrain": "No terrain record", "description": "No named record is available. This marker represents one of the library's other worlds. Its identity and terrain remain unknown.", "image": "res://assets/art/planet_map/unknown.png", "known": false})
			index += 1
	return result

static func world_count() -> int:
	var total := 0
	for count: int in WORLD_COUNTS.values():
		total += count
	return total

static func unknown_count() -> int:
	var named := 0
	for planet: Dictionary in PLANETS:
		if planet.get("census", true):
			named += 1
	return world_count() - named

static func current_id(planet_key: String) -> String:
	return "rudnik" if planet_key == "engineeria" else planet_key

static func current_name(planet_key: String) -> String:
	if planet_key == "station":
		return "Training station (not a planet)"
	for planet: Dictionary in PLANETS:
		if planet["id"] == current_id(planet_key):
			return planet["name"]
	return "Unknown location"
