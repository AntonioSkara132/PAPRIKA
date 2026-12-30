class_name DijkhavenWorld
extends GameWorld

## Dijkhaven, a canal city of the New Republic on Nizina, where the Lasta comes for a new engine
## coil after the rock (docs/story/after_the_flagship.md, "Dijkhaven"). Map:
## tools/build_dijkhaven_world.py, two areas: "dijk", the city, and "inn", inside the tavern De
## Natte Eend.
##
## 1. Landing (LAND_LINES), LANDED_FLAG. Veki stays with the Lasta.
## 2. The West Gate: Captain Kroon of the Police Fleet stops the party on the bridge (gate). They
##    are cheese buyers; where from is the player's choice (COVERS, "dijkhaven_cover_<id>").
##    GATE_FLAG. Until then nobody passes her.
## 3. The city: shops (SHOPS) at their doors, things to look at (LOOKS), townsfolk at their work
##    (FOLK), who repeat what the Republic says of the Lastans: terrorists who beat Julius,
##    Martin and Dvornik, their captain the new Hacker Lord. In the tavern the regulars argue
##    about the Senators (ARGUMENT), and BugBeard's men sit in the corner. On the square,
##    Mašnica keeps a gift-wrapping shop: she is the headhunter after BugBeard's bounty on
##    Donat, and here she only hints at it.
## 4. Joost, Veki's friend, in the tavern (JOOST_LINES), JOOST_FLAG: the coil is in the engine
##    works.
## 5. The city's jobs (DijkhavenJobs, the child node `jobs`): Mill Lane, the harbour, the Wet
##    Duck's duck, the chapel and Captain Kroon's smuggler. Any three open the engine works.
##    Talks and spots go to `jobs` first; so do the party's targets, the knockout rule and the
##    player's body while it is in the clog boat.
## 6. The night of the coil begins in the tavern (MasnicaGame, the child node `presents`, asked
##    before `jobs`): Mašnica has taken Donat. Third area "wrap": the packing room behind her shop.
## Saves belong to Phoenix, as the rock's do; the party's place in the city is
## GameState.dijkhaven_position.

## Down from the stolen escort to Touch (TouchWorld); Main switches worlds.
signal touch_requested

const MAP := "res://maps/dijkhaven.tmj"
const FLAG_PREFIX := PhoenixWorld.FLAG_PREFIX
const LANDED_FLAG := "dijkhaven_landed"
const GATE_FLAG := "dijkhaven_gate"
const JOOST_FLAG := "dijkhaven_joost"
const ARGUED_FLAG := "dijkhaven_senators"
const PEOPLE := "res://assets/art/dijkhaven/people/%s.png"
const VEKI_ART := "res://assets/art/iskra/npcs/veki.png"

const LAND_LINES := [
	["", "The Lasta limps down out of the clouds on one good engine. Below lies a country as flat as a table, striped with tulips, and in the middle of it a city built on water."],
	["Opto", "The sea is higher than the houses. Donat, the sea is higher than the houses!"],
	["Donat", "That's what the wall is for. Don't lean on it."],
	["Veki", "Dijkhaven. I stay with her and look broken, which won't take acting. You're cheese buyers. Everybody here is either selling cheese or buying it."],
	["Veki", "Find my friend Joost at the tavern, De Natte Eend. The Wet Duck. And Donat: no glitching. Not even for a joke."],
]
const GATE_LINES := [
	["Kroon", "Halt there, please. Captain Kroon, Police Fleet, West Gate. Everybody who comes into my city signs my book."],
	["Kroon", "That ship of yours is held together with rope. Who are you, and what do you want in Dijkhaven?"],
	["You", "Cheese buyers."],
	["Kroon", "Cheese buyers. From where?"],
]
## Where the player says they come from: the cover story to keep to. [button, answer, her reply]
const COVERS := {
	"skamp": ["\"From Skamp.\"", "From Skamp. It's an island. Fish every day. You can't imagine what we'd do for a cheese.", "Skamp. (She writes it down.) That explains the smell. No offence."],
	"pomidor": ["\"From Pomidor.\"", "From Pomidor. The whole planet is orange this season. We want a cheese to match.", "Pomidor. (She writes it down.) Then you'll like our tulips. Don't pick them. It's a fine."],
	"smokva": ["\"From Smokva. We run a bar.\"", "From Smokva. We run a bar. People will drink anything if there's cheese next to it.", "A bar on Smokva. (She writes it down, slowly.) I'll believe that when I've seen your accounts. Which I may."],
}
const WANTED_LINES := [
	["Kroon", "One more thing. The capital sent me this. (She unrolls a poster.) The Lastans. Terrorists. Have you seen any of them on your way?"],
	["", "The drawing shows a man with no neck, a boy with fire for hair, and between them a captain with horns and three swords. Under it: THEY LEAVE NOTHING STANDING."],
	["Donat", "(After a while.) Ugly people."],
	["Kroon", "I'm told it's a good likeness. I'm told a lot of things. Last night some grey gentlemen came through my gate, and they didn't sign my book. Everybody signs my book."],
	["Kroon", "Welcome to Dijkhaven. Keep off the dyke, don't feed the ducks bread, and if you're in trouble, come to me before it comes to me by itself."],
	["Opto", "(When she is out of hearing.) She has the horns wrong."],
	["Donat", "Krizmani. Here before us. Walk slowly and look at the cheese."],
]
const JOOST_LINES := [
	["Joost", "Welcome, welcome! Sit! Have you eaten? Nobody ever says yes to that and means it. Joost, cheese, wholesale."],
	["You", "Veki sent us."],
	["Joost", "(He goes on smiling, and moves his chair so that his back is to the room.) Then you'll want to try the aged one. Lean in, it's a quiet cheese."],
	["Joost", "How is she? Still talking to engines? I send her parts to Engineeria inside these. The Green Squirrels cut them open at the other end. You'd be surprised what fits in a cheese."],
	["*squirrels", ""],
	["Donat", "We need an engine coil. For a Lasta."],
	["Joost", "A coil doesn't fit in a cheese. And there's one in the whole city that fits a Lasta. It stands in the engine works, behind the big doors, and nobody gets behind the big doors who hasn't got friends here."],
	["Opto", "We don't have friends here."],
	["Joost", "You've got one, and he's fat and easy to find. So: go round. Look at the city. Help people. Dijkhaven never forgets who held the ladder. When enough doors are open, we'll talk about that one."],
]
## What the Squirrels in Iskra told him about the player.
const SQUIRREL_LINES := {
	"friend": "And you're the ones who carried the Squirrels' shipment. Sena doesn't say thank you, so I will. Thank you.",
	"pelican": "You carried a shipment for the Red Pelicans once. Mine, before it was theirs. I'm not angry. I just want you to know that I know.",
	"rescue": "And you're the ones who got Jana and Zel out. Jana taught me to seal a rind. Your cheese is free in this city as long as I live.",
	"": "Sena's people never told me much about you. That's either very good or very bad.",
}
const ARGUMENT := [
	["", "At the long table four regulars are arguing over one jug, the way they seem to every night."],
	["Corrie", "Great leaders of a great nation. The Senate built the dyke. The Senate built the locks. When Senator Lada spoke, the sea itself shut up and listened!"],
	["Huib", "Senator Lada also wrote the law that shut my mother's school, because it taught in Breecian. She was seven, Corrie."],
	["Bram", "But the New Republic honours the Senate. It's on the town hall. In gold."],
	["Huib", "Gold's cheap when it's paint."],
	["Fenna", "I carry statues for a living. In spring I brought a Senator up the canal in one piece. In autumn I took him back without his head. Same customer."],
	["Bram", "They held the Flame to the last one of them! You can't call that nothing."],
	["Huib", "I don't call it nothing. I call it late."],
	["Corrie", "And who kept this city dry for a hundred winters? You're sitting on it!"],
	["", "Opto has stopped with his cup halfway to his mouth."],
	["Corrie", "You there, cheese buyer. You've got an honest face. The Senators: great, or cruel?"],
]
## The player's answers to Corrie: [button, then the lines].
const VERDICTS := [
	["\"Great leaders.\"", [["You", "They were great leaders."], ["Corrie", "Ha! A drink for the cheese buyer!"], ["Huib", "Ask the ones they were great at."]]],
	["\"Cruel.\"", [["You", "They were cruel."], ["Huib", "Thank you. Somebody write that down before it's against the law."], ["Corrie", "And your feet are dry while you say it."]]],
	["\"Both.\"", [["You", "Both."], ["Fenna", "That's what I say. The head and the body weigh the same."], ["Corrie", "Both! That's no answer, that's a cheese buyer's price."]]],
	["\"We're only here for the cheese.\"", [["You", "We're only here for the cheese."], ["Bram", "Wise."], ["Huib", "That's what everybody said the last time, too."]]],
]
const AFTER_ARGUMENT := [
	["Opto", "(Low, so that only you hear it.) One of them was my father. I kept waiting for somebody to say his name."],
	["Donat", "Be glad nobody did. Drink your milk."],
]
const SHOPS := {
	"dijkhaven_food": ["food", "Go into the food market", "Dijkhaven Food Market"],
	"dijkhaven_clothing": ["clothes", "Go into the clothes shop", "Dijkhaven Clothes"],
	"dijkhaven_forge": ["forge", "Go into the forge", "Dijkhaven Forge"],
}
const LOOKS := {
	"board": ["Read the notice board", [
		["", "BY ORDER OF THE REPUBLIC. The band called the LASTANS are terrorists. They burn, rob and ruin wherever they go. They have attacked Julius, Martin and Admin Dvornik. Do not speak to them. Report them."],
		["", "Under it, in another hand: LOST, one duck, brown and white, answers to Mevrouw. Ask at De Natte Eend."],
		["Donat", "We ruin wherever we go. I fixed a fridge on Smokva."],
	]],
	"townhall": ["Look at the town hall", [["", "The Republic's navy banners hang between the windows. Over the door, in gold: HONOUR TO THE SENATE. Somebody has been up a ladder to polish it, and somebody else has been up a ladder to throw an egg."]]],
	"fountain": ["Look at the fountain", [["", "The Republic's gold triangle on an old stone column. If you look closely, the column still has the holes where a star used to be."]]],
	"works": ["Try the engine works' doors", [["", "Oak, iron, three locks. Behind them something very big turns over in its sleep."], ["Donat", "Not like this. Not in daylight, anyway."]]],
	"post": ["Look at the police post", [["", "Captain Kroon's post: scrubbed steps, a radio mast, and through the window a very thick book, chained to its desk."]]],
	"mill": ["Look at the mill", [["", "The great sails shiver in the wind but do not turn. Behind the door something is ticking, like rain on a tin roof."], ["Opto", "Is that... insects?"]]],
	"chapel": ["Look at the chapel", [["", "Fresh flowers lie on the step for the Senators. Someone has set them down with care, and someone has kicked half of them into the canal."]]],
	"locks": ["Look at the sea locks", [["", "From behind the chapel you see the sea locks: two gates of black oak between the towers. On this side the canal, on the other the whole sea, a good deal higher."]]],
	"gifts": ["Look in the gift shop's window", [
		["", "Presents in every size, tied with red ribbon. At the back, one box as big as a wardrobe, with air holes in the lid."],
		["", "On the counter, a card half written in curly letters: \"To Captain B...\". A ribbon has fallen across the rest."],
		["Opto", "Who wraps a wardrobe?"],
	]],
	"crane": ["Look at the crane", [["", "A treadwheel crane. Two dockers walk inside the wheel all day and never arrive anywhere."]]],
}
const INN_LOOKS := {
	"window": ["Look out of the window", [["", "The round window was the boat's hatch once. The canal is so close that the ducks look in."]]],
	"darts": ["Look at the dart board", [["", "The board is full of holes, and so is the wall round it, and so is the innkeeper's painting of a Senator."]]],
	"stove": ["Warm your hands", [["", "White and blue tiles, every one a different ship. One of them, low down, is sinking."]]],
}
## Townsfolk in the city: [name, sprite, tool, the markers they walk between (one: they stay),
## what they say (each an array of lines; "" is the narrator)].
const FOLK := {
	"herring": ["Herring seller", "herring", "knife", ["herring"], [
		[["Herring seller", "Have you heard? The Lastans! Terrorists. They burn down every place they set foot in. It was read out at the town hall."], ["Opto", "Every place?"], ["Herring seller", "Every place. Two herring?"]],
		[["Herring seller", "They beat Julius. They beat Martin. They beat Dvornik, with all his ships! I only pray they never come here."], ["Donat", "What would they want here."], ["Herring seller", "The herring, obviously."]],
	]],
	"tulips": ["Tulip seller", "tulips", "can", ["tulips"], [
		[["Tulip seller", "Yellow for luck, red for love, white for the Senators, purple for whoever pelted my Senators' white ones with eggs."]],
		[["Tulip seller", "My cousin in the capital says the Lastans eat flowers. Whole fields. I sleep in the shed now, with a rake."]],
	]],
	"docker": ["Docker", "docker", "barrel", ["roll_1", "roll_2", "roll_3", "roll_2"], [
		[["Docker", "You know who leads those Lastans? The new Hacker Lord. That's what they say on the quay. Took the whole Second Fleet with one little ship."], ["Donat", "(To you, without moving his lips.) Hacker Lord. Don't you dare enjoy this."]],
		[["Docker", "Barrels to the Duck, empty barrels back. The day they come back full, I'll know the world has ended."]],
	]],
	"docker2": ["Docker", "docker2", "crate", ["crate_1", "crate_2", "crate_3"], [
		[["Docker", "New sailors in the harbour. Never saw their ship come in. They don't lift anything, and they ask a lot."]],
		[["Docker", "A Hacker Lord with horns, on the poster. My wife's brother has seen a Hacker Lord. No horns. Worse."]],
	]],
	"carrier": ["Cheese carrier", "carrier", "cheese", ["carry_1", "carry_2", "carry_3", "carry_4", "carry_3"], [
		[["Cheese carrier", "Out of the way, hot cheese! It isn't hot. But people move."]],
		[["Cheese carrier", "Forty of these a day to the harbour. Joost's are always the heaviest. Good cheese, that. Dense."]],
	]],
	"sweeper": ["Street sweeper", "sweeper", "broom", ["sweep_1", "sweep_2", "sweep_3", "sweep_4"], [
		[["Street sweeper", "Bunting up, bunting down. Senators' Day, Republic Day, Herring Day. I only ever see it from underneath."]],
		[["Street sweeper", "Dead locusts. In the gutters, this morning. I've swept this square for thirty years and never swept a locust."]],
	]],
	"lamplighter": ["Lamplighter", "lamplighter", "pole", ["lamp_1", "lamp_2", "lamp_3", "lamp_4", "lamp_5", "lamp_6"], [
		[["Lamplighter", "A hundred and twelve lamps. Last night one went out by itself when I walked past. I said good evening to it anyway."]],
		[["Lamplighter", "They say if the Lastans come, I'm to put out all the lamps. So they can't find us. Then how do I find the lamps?"]],
	]],
	"postie": ["Postie", "postie", "letters", ["post_1", "post_2", "post_3", "post_4", "post_5"], [
		[["Postie", "Letters from the capital, mostly warnings. Lastans, Lastans, Lastans. Last month it was the price of butter, and people were more frightened."]],
		[["Postie", "My gran writes to a cousin on Breecia. Every letter comes back opened. She's started writing jokes for whoever opens them."]],
	]],
	"washer": ["Window washer", "washer", "cloth", ["washer"], [
		[["Window washer", "Clean windows, clean conscience. That one there has very dirty windows."]],
		[["Window washer", "If those terrorists come, they'll find my windows clean. Let them be ashamed."]],
	]],
	"angler": ["Angler", "angler", "rod", ["angler"], [
		[["Angler", "Shh."]],
		[["Angler", "Thirty years. One fish. I threw him back. We still see each other."]],
	]],
	"child": ["Child", "child", "crumbs", ["child"], [
		[["Child", "I'm playing Lastans! I'm the Hacker Lord. You have to be the Republic and fall down."], ["Donat", "(He considers it, and falls down.)"], ["Child", "Again!"]],
		[["Child", "It's not bread. It's oats. Captain Kroon checks."]],
	]],
	"gardener": ["Gardener", "gardener", "can", ["gardener"], [
		[["Gardener", "Everything you stand on was sea. My grandfather pumped it dry with a mill and bad language."]],
		[["Gardener", "The Senate gave us the pumps and took our sons. My father tended their statue and spat on it, both on Sundays."]],
	]],
	# Mašnica, the headhunter, at her gift-wrapping shop. Here she only wraps presents and looks at Donat.
	"masnica": ["Mašnica", "masnica", "", ["masnica"], [
		[["Mašnica", "Hello, hello! Anything wrapped? Cheese, clogs, an apology? The paper's free today. I only charge for the bow."],
			["Mašnica", "(She looks past you at Donat, and her smile gets a little wider.) Oh, he's a big one. When's his birthday?"],
			["Donat", "I don't have one."],
			["Mašnica", "Everybody has one. Some people just haven't been given to anybody yet."]],
		[["Mašnica", "I wrapped a whole cow once, for a wedding. She didn't moo once until they cut the ribbon."]],
		[["Mašnica", "I'm new in town. I go where the customers are. Big ones, mostly. (She looks Donat up and down, the way a tailor does.)"],
			["Opto", "Why is she measuring you?"],
			["Donat", "Keep walking."]],
		[["Mašnica", "If you ever want to send something far away, come to me. I know how to tie it so it stays wrapped all the way. However much it wriggles."]],
	]],
	"engineer": ["Engineer", "engineer", "wrench", ["eng_1", "eng_2", "eng_3"], [
		[["Engineer", "Coils, that's what we make. For the Navy. You can't buy one, you can't look at one, and please don't lean on one."]],
		[["Engineer", "Dvornik's yard ordered twelve coils. Then the Lastans happened to Dvornik. Now we have twelve coils and no Dvornik."]],
		[["Engineer", "Plates and winches I can sell. Side door, gold in the hand. The Navy counts coils. Nobody counts plates."]],
	]],
	"walker": ["Baker", "innkeeper", "basket", ["walk_1", "walk_2", "walk_3", "walk_4"], [
		[["Baker", "Fresh waffles, for the police post. Captain Kroon pays for hers. The last captain didn't."]],
		[["Baker", "Beat Martin, they did, those Lastans, and left his prison standing empty. My sister's boy was in that prison. (Quickly.) Terrible people. Terrible."]],
	]],
	"east": ["Fisher", "fenna", "basket", ["east_1", "east_2", "east_3"], [
		[["Fisher", "I'd know a Lastan if I saw one. Horns. It's on the poster."]],
	]],
	"smith": ["Smith", "docker", "hammer", ["smith"], [
		[["Smith", "I heard the Hacker Lord broke Martin's sword with bare hands. As a smith: no. As a story: go on."]],
	]],
	"guard_1": ["Gate guard", "police", "", ["guard_1"], [
		[["Gate guard", "Captain's rule: smile first, search second."]],
	]],
	"guard_2": ["Gate guard", "police", "", ["guard_2"], [
		[["Gate guard", "If the Lastans come through this gate, I'll know them at once. (He holds the poster upside down.)"]],
	]],
	"guard_3": ["Town guard", "police", "", ["guard_3"], [
		[["Town guard", "There's a statue on the town hall roof. A hooded one. Funny. I don't remember a hooded one."], ["Donat", "(He does not look up.) Keep walking."]],
	]],
	"guard_4": ["Works guard", "police", "", ["guard_4"], [
		[["Works guard", "Engine works. No visitors, no cheese, no exceptions. What kind of cheese?"]],
	]],
	"sailor_1": ["Sailor", "pirate_blade", "", ["sailor_1"], [
		[["Sailor", "We're sailors. We sail. (A locust climbs out of his collar, and he puts it back.)"]],
	]],
	"sailor_2": ["Sailor", "pirate_hat", "", ["sailor_2"], [
		[["Sailor", "Looking for a friend of ours. Quick fellow. Here one moment, there the next. Flickers, like."], ["Donat", "(Behind Opto, very interested in a crate.)"], ["Sailor", "The captain misses him something terrible."]],
	]],
	"terrace": ["Bargeman", "docker2", "", ["terrace_1"], [
		[["Bargeman", "The new Hacker Lord, yes. Took over from all the old ones, they say. The old ones don't know it yet."]],
	]],
	"terrace_2": ["Old lady", "corrie", "", ["terrace_2"], [
		[["Old lady", "In the Old Republic we also had posters. Better drawn."]],
	]],
}
const INN_FOLK := {
	"innkeeper": ["Innkeeper", "innkeeper", "cloth", ["keeper"], [
		[["Innkeeper", "Welcome to the Wet Duck. It's a boat, upside down. In a flood we turn it over and leave."]],
		[["Innkeeper", "Cheese buyers? Then you want Joost, at the middle table. Everybody wants Joost."]],
		[["Innkeeper", "Our duck's been gone since Tuesday. Mevrouw. She never misses the evening crusts. Something's wrong in this town when the ducks leave."]],
	]],
	"sailor_3": ["Sailor", "pirate_hook", "", ["sailor"], [
		[["Sailor", "(He covers his cup with his hook. Something in it is buzzing.) Table's taken."]],
	]],
	"sailor_4": ["Sailor", "pirate_blade", "", ["sailor_2"], [
		[["Sailor", "The new Hacker Lord? (He spits.) There's one Hacker Lord worth the name, and it's not some cheese-eater off a poster. He's coming. You'll hear him first."]],
	]],
}
const REGULARS := {"corrie": "Corrie", "huib": "Huib", "bram": "Bram", "fenna": "Fenna"}

var markers: Dictionary = {}
var area := "dijk"
var area_rect := Rect2()
var teams: AmbarTeams
var party: TravelParty
var party_donat: DonatFighter
var party_opto: OptoFighter
var folk: Dictionary = {}        # id -> Townsman
var spots: Dictionary = {}       # id -> Spot
var kroon: Townsman
var joost: Townsman
var veki: Townsman
var coil_greblo: Node2D
var _departing_lasta: Node2D
var _moored_lasta_position: Vector2
var _lasta_motion: Tween
var jobs: DijkhavenJobs
var presents: MasnicaGame
var brig: CruiserBrig
var escape: CruiserEscape
## The flight in the stolen escort (EscortFlight).
var flight: EscortFlight
## HeeMob: the rescue, the stolen letter and the fight on her stage (HeemobChapter).
var heemob: HeemobChapter
## The colour filter's material; its "night" is MasnicaGame's to set.
var night_material: ShaderMaterial

var _phoenix_position := Vector2.ZERO
var _scene_on := false
var _talks: Dictionary = {}

## How much of the city's colour is kept: its art is drawn bright, and a
## filter over the world (below the UI) mixes it 22% towards grey and lowers
## the contrast a little. 1.0 shows the art as drawn.
const COLOUR_KEPT := 0.78
const CONTRAST := 0.92

func _ready() -> void:
	add_to_group("game_world")
	_phoenix_position = GameState.player_position
	_add_colour_filter()
	actors_root = Node2D.new()
	actors_root.name = "Actors"
	add_child(actors_root)
	tiled_loader = TiledLoader.new()
	tiled_loader.name = "TiledWorld"
	add_child(tiled_loader)
	if not tiled_loader.load_map(MAP):
		push_error("Dijkhaven's map could not be loaded.")
		return
	move_child(tiled_loader, 0)
	var dark := ColorRect.new()
	dark.name = "Dark"
	dark.color = Color("1c1730")
	dark.position = Vector2(-640, -360)
	dark.size = tiled_loader.map_size + Vector2(1280, 720)
	dark.z_index = -20
	add_child(dark)
	move_child(dark, 0)
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(MAP))
	for layer: Dictionary in data["layers"]:
		if layer["name"] == "Markers":
			for point: Dictionary in layer["objects"]:
				markers[point["name"]] = Vector2(point["x"], point["y"])
	teams = AmbarTeams.new(self)
	add_child(teams)
	_spawn_player(marker("dijk_mc_at"), "res://art/concepts/source/player.png")
	player.respawn_position = marker("dijk_mc_at")
	player.respawn_location_name = "the Lasta's landing"
	teams.mc = player
	_sync_party()
	_spawn_people()
	_spawn_spots()
	jobs = DijkhavenJobs.new()
	add_child(jobs)
	jobs.setup(self)
	presents = MasnicaGame.new()
	add_child(presents)
	presents.setup(self)
	brig = CruiserBrig.new()
	add_child(brig)
	brig.setup(self)
	escape = CruiserEscape.new()
	add_child(escape)
	escape.setup(self)
	flight = EscortFlight.new()
	add_child(flight)
	flight.setup(self)
	heemob = HeemobChapter.new()
	add_child(heemob)
	heemob.setup(self)
	_use_area("dijk")
	# Main calls apply_loaded_state.

func marker(id: String) -> Vector2:
	return Vector2(markers.get(id, Vector2(320, 240)))

func _walkable(at: Vector2) -> Vector2:
	var spot := tiled_loader.nearest_walkable_position(at)
	return spot if spot.is_finite() else at

func has_flag(id: String) -> bool:
	return GameState.defeated_persistent_enemies.has(FLAG_PREFIX + id)

func set_flag(id: String) -> void:
	if not has_flag(id):
		GameState.defeated_persistent_enemies.append(FLAG_PREFIX + id)
		GameState.military_changed.emit()

# ---------- the party ----------

func _sync_party() -> void:
	party = TravelParty.new(self)
	add_child(party)
	party_donat = DonatFighter.new()
	party_donat.name = "PartyDonat"
	party_donat.configure("donat", "Donat", "res://assets/art/smokva/donat.png", _walkable(marker("dijk_donat_at")), "sword", 0, self)
	party_donat.max_health = 320
	party_donat.health = 320
	party_donat.armor = 3
	party_donat.speed = 92.0
	party_donat.strike_damage = int(GameData.enemy("donat_duel").get("damage", 28))
	party_donat.apply_ledomat_reward()
	party_donat.strike_cooldown = 1.1
	actors_root.add_child(party_donat)
	party_donat._refresh_health_bar()
	party_donat.set_talk(func() -> void: if not heemob.companion_talk("donat") and not flight.companion_talk("donat") and not escape.companion_talk("donat") and not brig.companion_talk("donat") and not presents.companion_talk("donat"): _say_next("donat", [
		[["Donat", "A city full of police, and the prettiest one I ever saw. Typical."]],
		[["Donat", "Don't call me Donat in the street. Call me... no, don't call me."]],
		[["Donat", "Terrorizing wherever we go. We were asked to leave one bar. One."]]]))
	party.add_companion(party_donat)
	party_opto = OptoFighter.create(self, _walkable(marker("dijk_opto_at")), 1)
	actors_root.add_child(party_opto)
	party_opto._refresh_health_bar()
	party_opto.set_talk(func() -> void: if not heemob.companion_talk("opto") and not flight.companion_talk("opto") and not escape.companion_talk("opto") and not brig.companion_talk("opto") and not presents.companion_talk("opto"): _say_next("opto", [
		[["Opto", "The boats are higher than the fields. I keep wanting to tell somebody."]],
		[["Opto", "They have my father's friends over the town hall door, in gold. And egg on them."]],
		[["Opto", "Hacker Lord! Do we get hats?"]]]))
	GameState.apply_opto_health(party_opto)
	party_opto.return_point = marker("dijk_mc_at")
	party.add_companion(party_opto)
	GameState.apply_companion_health("donat", party_donat)
	party.select(0)
	party.player_order = "follow"

func controlled_actor() -> CharacterBody2D:
	return party.controlled_actor() if party != null else super.controlled_actor()

func party_leader() -> Node2D:
	return party.controlled_actor() if party != null else player

func attack_as(actor: CharacterBody2D) -> void:
	if jobs != null and jobs.riding:
		return
	if party != null and party.attack_as(actor):
		return
	super.attack_as(actor)

func drive_player_body(body: Player, delta: float) -> bool:
	if jobs != null and jobs.drive(body, delta):
		return true
	return party != null and party.drive_player_body(body, delta)

func _unhandled_input(event: InputEvent) -> void:
	if escape != null and escape.handle_input(event):
		get_viewport().set_input_as_handled()
		return
	if party != null and player != null and not player.ui_is_open() and not get_tree().paused and not (jobs != null and jobs.riding) and area not in ["brig", "escort"]:
		if party.handle_input(event):
			get_viewport().set_input_as_handled()
			_refresh_status()
			return
	super._unhandled_input(event)

## Nobody in Dijkhaven is anyone's to attack, but the locusts and BugBeard's men in a job's fight.
func nearest_hostile(origin: Vector2, radius: float) -> Enemy:
	return jobs.nearest_hostile(origin, radius) if jobs != null else null

## A knockout in a job's fight never reloads: the job decides (DijkhavenJobs._fight_lost).
## In the brig, cuffed: walk and talk, nothing else.
## The HUD's gear line in the brig: Greblo has the weapons, then the guards' locker.
func gear_line() -> String:
	if area == "stage" and player.disarmed:
		return "YOUR WEAPON: on the floor"
	return escape.gear_line() if area == "brig" else ""

func own_body_line() -> String:
	if escape != null and escape.running() and escape.cuffed(player):
		if escape.unarmed():
			return escape.gear_line()
		var armor := GameData.item(String(GameState.equipment.get("armor", "")))
		return "MC: %s | MC and Donat cuffed" % armor.get("name", "No armor")
	return "YOUR OWN BODY: HP %d/%d" % [GameState.health, GameState.max_health]

func only_walk_and_talk() -> bool:
	return area == "escort" or (area == "brig" and escape.unarmed())

func fight_blocks_reload() -> bool:
	return jobs != null and jobs.fight != ""

func movement_factor(_at: Vector2, mover: Node = null) -> float:
	return presents.factor(mover) if presents != null else 1.0

# ---------- place, camera, saves ----------

func _use_area(id: String) -> void:
	area = id
	area_rect = Rect2(marker(id + "_rect_origin"), marker(id + "_rect_end") - marker(id + "_rect_origin"))
	refresh_camera()
	if presents != null:
		presents.tint()
	if brig != null:
		brig.sync()
	if escape != null:
		escape.sync()
	if flight != null:
		flight.sync()
	if heemob != null:
		heemob.sync()

func move_player(to: Vector2) -> void:
	if party != null:
		party.move_all(to)
	else:
		player.global_position = to
		player.velocity = Vector2.ZERO
	refresh_camera()

func _camera_on(body: Node2D) -> void:
	if _camera != null and _camera.get_parent() != body:
		_camera.reparent(body, false)
		_camera.make_current()
		refresh_camera()

func refresh_camera() -> void:
	if _camera == null:
		return
	var view := get_viewport_rect().size / _camera.zoom
	var grow := Vector2(maxf(0.0, view.x - area_rect.size.x), maxf(0.0, view.y - area_rect.size.y)) / 2.0
	_camera.limit_left = int(area_rect.position.x - grow.x)
	_camera.limit_right = int(area_rect.end.x + grow.x)
	_camera.limit_top = int(area_rect.position.y - grow.y)
	_camera.limit_bottom = int(area_rect.end.y + grow.y)
	_camera.reset_smoothing()

## Into the tavern (`id` "inn") or Mašnica's packing room ("wrap"), or out again ("dijk"), to `at`.
func enter(id: String, at: String) -> void:
	_use_area(id)
	move_player(_walkable(marker(at)))
	_refresh_status()

func location_title() -> String:
	return {"inn": "DE NATTE EEND", "wrap": "PACKING ROOM", "brig": "GREBLO'S CRUISER", "deck": "GREBLO'S CRUISER", "escort": "STOLEN ESCORT", "stage": "HEEMOB'S STAGE"}.get(area, "DIJKHAVEN")

func story_status_text() -> String:
	if area == "stage":
		return heemob.status_text()
	if not has_flag(GATE_FLAG):
		return "Dijkhaven, a Republic city. You are cheese buyers. Go in over the bridge to the West Gate."
	if not has_flag(JOOST_FLAG):
		return "Look round Dijkhaven, and find Veki's friend Joost in the tavern, De Natte Eend, on the south-west island."
	if has_flag(DijkhavenJobs.BLOCKADE_FLAG) and not jobs.coil_departing():
		return brig.status_text()
	if presents.done():
		return jobs.coil_status()
	return presents.status_text() if presents.night() else jobs.status_text()

func capture_player_position() -> void:
	GameState.player_position = _phoenix_position
	if player != null:
		var at := jobs.saved_position() if jobs != null and jobs.riding else player.global_position
		if escape != null and escape.running():
			at = party_leader().global_position
		GameState.dijkhaven_position = [at.x, at.y]
	for id: String in GameState.COMPANIONS:
		GameState.capture_companion_health(id)

func apply_loaded_state() -> void:
	var at := marker("dijk_mc_at")
	var saved: Array = GameState.dijkhaven_position
	if has_flag(LANDED_FLAG) and saved.size() == 2:
		at = Vector2(float(saved[0]), float(saved[1]))
	party.player_playable = true
	party.select(0)
	jobs.reset()
	presents.reset()
	var place := "dijk"
	for id: String in ["stage", "escort", "deck", "brig", "wrap", "inn"]:
		if at.y >= marker(id + "_rect_origin").y:
			place = id
			break
	_use_area(place)
	brig.reset()
	escape.reset()
	party.select(0)
	if place == "brig" and not has_flag(CruiserEscape.CELL_FLAG):
		brig.into_cell()
	else:
		move_player(_walkable(at))
	flight.reset()
	heemob.reset()
	if kroon != null:
		kroon.visible = true
	# Main cancels any scene after this call when it switches worlds.
	_open.call_deferred()

func _open() -> void:
	_scene_on = false
	_refresh_status()
	if has_flag(LANDED_FLAG):
		presents.arrive()
		brig.arrive()
		if area == "stage":
			heemob.arrive()
		return
	_play(LAND_LINES, func() -> void:
		set_flag(LANDED_FLAG)
		_save()
		GameState.notify(story_status_text()))

func _save() -> void:
	capture_player_position()
	GameState.save_game(false)
	_refresh_status()

# ---------- the people ----------

func _spawn_people() -> void:
	for id: String in FOLK:
		_spawn_townsman(id, FOLK[id], "dijk_%s_at")
	for id: String in INN_FOLK:
		_spawn_townsman(id, INN_FOLK[id], "inn_%s_at")
	for id: String in REGULARS:
		var regular := _spawn_townsman(id, [REGULARS[id], id, "", [id], []], "inn_%s_at")
		regular.interaction_text = "Listen to the argument"
	kroon = _spawn_townsman("kroon", ["Captain Kroon", "kroon", "", ["kroon"], []], "dijk_%s_at")
	joost = _spawn_townsman("joost", ["Joost", "joost", "", ["joost"], []], "inn_%s_at")
	veki = _spawn_townsman("veki", ["Veki", "veki", "wrench", ["veki"], []], "dijk_%s_at")

func _spawn_townsman(id: String, info: Array, pattern: String) -> Townsman:
	var man := Townsman.new()
	man.name = "Folk_" + id
	var stops: Array[Vector2] = []
	for stop: String in info[3]:
		stops.append(marker(pattern % stop))
	man.configure("dijkhaven:" + id, String(info[0]), VEKI_ART if id == "veki" else PEOPLE % info[1], stops[0])
	man.setup(self, String(info[2]), stops, float(folk.size() % 5))
	actors_root.add_child(man)
	man.service_requested.connect(func(_id: String, _title: String) -> void: talk_to(id))
	folk[id] = man
	return man

func talk_to(id: String) -> void:
	if _scene_on or (id == "veki" and jobs.talk_coil_to_veki()) or presents.talk_to(id) or jobs.talk_to(id):
		return
	match id:
		"kroon":
			if has_flag(GATE_FLAG):
				_say_next(id, [
					[["Kroon", "Enjoying the city? Good. The herring is honest and the clocks are right. Everything else, ask me."]],
					[["Kroon", "I grew up under the Senate. Say what you like about them, they signed things. These grey ones give me orders and won't give me a name."]],
					[["Kroon", "If the Lastans do come, they'll sign my book first, Hacker Lord or not."]]])
			else:
				gate()
		"joost":
			if has_flag(JOOST_FLAG):
				_say_next(id, [
					[["Joost", "Go round. Help people. And eat something, you look like customs officers."]],
					[["Joost", "The mill's stopped, the dockers are frightened and the duck has left. Pick one. It's all the same trouble, I think."]]])
			else:
				var lines: Array = JOOST_LINES.map(func(pair: Array) -> Array: return ["Joost", SQUIRREL_LINES[squirrels()]] if pair[0] == "*squirrels" else pair)
				_play(lines, func() -> void:
					set_flag(JOOST_FLAG)
					_save()
					if not jobs.open_works_if_ready():
						GameState.notify(story_status_text()))
		"veki":
			_say_next(id, [
				[["Veki", "Port engine's in forty pieces. That's thirty-nine more than yesterday, but now I know their names."]],
				[["Veki", "Three farmers offered to buy her as a hen house. I said I'd think about it, so she'd try harder."]]])
		"corrie", "huib", "bram", "fenna":
			argue()
		"engineer":
			talk_to_engineer(FOLK[id][4])
		_:
			_say_next(id, (FOLK[id] if FOLK.has(id) else INN_FOLK[id])[4])

## What Joost has heard from the Green Squirrels of Iskra about the player (IskraGangJobs' flags).
func squirrels() -> String:
	var flags := GameState.defeated_persistent_enemies
	if flags.has("iskra_gang_rescue_extracted"):
		return "rescue"
	if flags.has("iskra_gang_shipment_delivered"):
		if flags.has("iskra_gang_shipment_pelican"):
			return "pelican"
		if flags.has("iskra_gang_shipment_squirrel"):
			return "friend"
	return ""

## Captain Kroon at the West Gate: the cover story, then the poster.
func gate() -> void:
	if _scene_on or has_flag(GATE_FLAG):
		return
	var choices: Array = []
	for id: String in COVERS:
		choices.append({"label": COVERS[id][0], "action": func() -> void: _covered.call_deferred(id)})
	_play(GATE_LINES, Callable(), choices)

func _covered(id: String) -> void:
	_play([["You", COVERS[id][1]], ["Kroon", COVERS[id][2]]] + WANTED_LINES, func() -> void:
		set_flag("dijkhaven_cover_" + id)
		set_flag(GATE_FLAG)
		_save()
		GameState.notify(story_status_text()))

## The regulars on the Senators; once they have asked the player, they go on by themselves.
func argue() -> void:
	if has_flag(ARGUED_FLAG):
		_say_next("argument", [
			[["Corrie", "Great, I say!"], ["Huib", "Cruel, I say."], ["Fenna", "Your round, I say."]],
			[["Bram", "If the Lastans came, the Senate would have stopped them at the border."], ["Huib", "The Senate would have stopped my mother at the border."]],
			[["Fenna", "I had three stone Krizmani on the barge last month. Heavy. When I unloaded, there were two."], ["Corrie", "You drink too much."], ["Fenna", "I count very well when I drink."]]])
		return
	var choices: Array = []
	for verdict: Array in VERDICTS:
		choices.append({"label": verdict[0], "action": func() -> void: _verdict.call_deferred(verdict[1])})
	_play(ARGUMENT, Callable(), choices)

func _verdict(lines: Array) -> void:
	_play(lines + AFTER_ARGUMENT, func() -> void:
		set_flag(ARGUED_FLAG)
		_save())

func _physics_process(_delta: float) -> void:
	if player == null or _scene_on or get_tree().paused or has_flag(GATE_FLAG) or not has_flag(LANDED_FLAG):
		return
	# Nobody gets past the Captain without signing her book.
	if area == "dijk" and party_leader().global_position.x > marker("dijk_gate_out_at").x:
		party.select(0)
		move_player(_walkable(marker("dijk_gate_out_at") + Vector2(-6, 0)))
		gate()

# ---------- doors and looks ----------

class Spot extends Node2D:
	signal used(id: String)
	var spot_id := ""
	var text := ""
	var priority := 1           # 2: a person in reach goes first, or the nearer of the two

	func get_interaction_text() -> String:
		return text

	func interaction_priority() -> int:
		return priority

	func interact(_actor: Node) -> void:
		used.emit(spot_id)

func _spawn_spots() -> void:
	for id: String in SHOPS:
		_spot(id, String(SHOPS[id][1]), "dijk_%s_at" % SHOPS[id][0])
	for id: String in LOOKS:
		_spot(id, String(LOOKS[id][0]), "dijk_%s_at" % id)
	for id: String in INN_LOOKS:
		_spot(id, String(INN_LOOKS[id][0]), "inn_%s_at" % id)
	_spot("tavern", "Go into De Natte Eend", "dijk_tavern_at")
	_spot("tavern_out", "Go out", "inn_door_at")
	_spot("argue", "Listen to the argument", "inn_argue_at")

func _spot(id: String, text: String, at: String) -> void:
	var spot := Spot.new()
	spot.name = "Spot_" + id
	spot.spot_id = id
	spot.text = text
	spot.global_position = marker(at)
	spot.add_to_group("interactable")
	spot.used.connect(use_spot)
	actors_root.add_child(spot)
	spots[id] = spot

func use_spot(id: String) -> void:
	if _scene_on or heemob.use_spot(id) or flight.use_spot(id) or escape.use_spot(id) or presents.use_spot(id) or jobs.use_spot(id):
		return
	if id == "brig_bars":
		_play([["", "Old Republic bars, older than the cruiser around them. The lock has the same mark as your cuffs."]])
		return
	if SHOPS.has(id):
		var ui := _ui()
		if ui != null:
			ui.open_service(id, String(SHOPS[id][2]))
		return
	match id:
		"tavern":
			enter("inn", "inn_mc_at")
		"tavern_out":
			enter("dijk", "dijk_tavern_at")
		"argue":
			argue()
		_:
			_play((LOOKS[id] if LOOKS.has(id) else INN_LOOKS[id])[1])

# ---------- scenes ----------

func _ui() -> GameUI:
	return get_tree().get_first_node_in_group("game_ui") as GameUI

func _refresh_status() -> void:
	var ui := _ui()
	if ui != null:
		ui.refresh_location()

## The engineer's line, then the works' side door for the Lasta (GameData.LASTA_YARDS).
func talk_to_engineer(talks: Array) -> void:
	_say_next("engineer", talks, [
		{"label": "Plates and winches for our ship", "action": func() -> void:
			var ui := _ui()
			if ui != null:
				ui.open_service("shipyard_dijkhaven", String(GameData.LASTA_YARDS["dijkhaven"]["title"]))},
		{"label": "Not now", "action": Callable()},
	] if GameState.owns_lasta() else [])

func _say_next(who: String, talks: Array, choices: Array = []) -> void:
	var count: int = _talks.get(who, 0)
	_talks[who] = count + 1
	var last: Node2D = folk.get(who)
	_play(talks[count % talks.size()], Callable(), choices, last)

func _lasta_sprite() -> Node2D:
	var hull := marker("dijk_lasta_at") + Vector2(0, -40)
	for prop in tiled_loader.map_objects("flagship_scenery"):
		if Rect2(prop.global_position, TiledLoader.map_object_size(prop)).has_point(hull):
			return prop
	return null

func lift_lasta() -> void:
	_departing_lasta = _lasta_sprite()
	if _departing_lasta == null:
		return
	_moored_lasta_position = _departing_lasta.position
	_lasta_motion = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_lasta_motion.tween_property(_departing_lasta, "position:y", _moored_lasta_position.y - 20.0, 0.65)

func blast_lasta() -> void:
	var at := marker("dijk_lasta_at") + Vector2(-58, -58)
	if is_instance_valid(_lasta_motion):
		_lasta_motion.kill()
	if _departing_lasta != null:
		at.y += _departing_lasta.position.y - _moored_lasta_position.y
		_lasta_motion = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		_lasta_motion.tween_property(_departing_lasta, "position", _moored_lasta_position, 0.25)
	blast_at(at, "LastaEngineBlast")
	shake_camera(0.55, 5.0)
	GameAudio.play("blast")

## A drawn explosion at `at`, over the night filter so it stays bright.
func blast_at(at: Vector2, node_name: String = "") -> void:
	var burst := CoilBlast.new()
	if not node_name.is_empty():
		burst.name = node_name
	burst.position = at
	var light_layer := CanvasLayer.new()
	light_layer.layer = 2
	light_layer.follow_viewport_enabled = true
	add_child(light_layer)
	light_layer.add_child(burst)
	burst.finished.connect(light_layer.queue_free)

func prepare_coil_greblo() -> void:
	coil_greblo = Node2D.new()
	coil_greblo.name = "GrebloAtTheLanding"
	coil_greblo.position = _walkable(marker("dijk_lasta_at") + Vector2(58, 0))
	coil_greblo.z_index = 100 + int(coil_greblo.position.y)
	coil_greblo.hide()
	var sprite := Sprite2D.new()
	sprite.texture = preload("res://assets/art/krizmani/greblo.png")
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.position.y = -16
	coil_greblo.add_child(sprite)
	actors_root.add_child(coil_greblo)

func show_coil_greblo() -> void:
	coil_greblo.show()
	coil_greblo.modulate.a = 0.0
	create_tween().tween_property(coil_greblo, "modulate:a", 1.0, 0.22)

## The Lasta back on the quay after the blast; Greblo stays for the answer.
func settle_lasta() -> void:
	if is_instance_valid(_lasta_motion):
		_lasta_motion.kill()
	if is_instance_valid(_departing_lasta):
		_departing_lasta.position = _moored_lasta_position
		_departing_lasta = null

## Greblo at the landing, waiting for the Lastans' answer (after a load too).
func greblo_at_landing() -> void:
	if not is_instance_valid(coil_greblo):
		prepare_coil_greblo()
	coil_greblo.show()
	coil_greblo.modulate.a = 1.0

func end_coil_departure() -> void:
	settle_lasta()
	if is_instance_valid(coil_greblo):
		coil_greblo.queue_free()
	coil_greblo = null

class CoilBlast extends Node2D:
	signal finished
	var elapsed := 0.0

	func _process(delta: float) -> void:
		elapsed += delta
		if elapsed > 4.0:
			finished.emit()
			return
		queue_redraw()

	func _draw() -> void:
		for i in 12:
			var age := elapsed - float(i) * 0.12
			if age < 0.0 or age > 2.6:
				continue
			var center := Vector2(sin(float(i) * 7.9) * (4.0 + age * 10.0) + age * 10.0, -age * (17.0 + float(i % 3) * 6.0)).round()
			var alpha := minf(1.0, (2.6 - age) * 0.65)
			var radius := roundf(6.0 + minf(age, 1.7) * 7.0)
			draw_set_transform(center)
			draw_colored_polygon(ArtilleryShell.circle(radius, 10), Color(0.25, 0.21, 0.24, alpha))
		draw_set_transform(Vector2.ZERO)
		if elapsed < 0.62:
			var flash := elapsed / 0.62
			var spikes := PackedVector2Array()
			for i in 18:
				var length := (14.0 + flash * 47.0) * (0.50 if i % 2 else 1.0)
				spikes.append((Vector2.from_angle(float(i) * TAU / 18.0) * length).round())
			draw_colored_polygon(spikes, Color(1.0, 0.53, 0.16, 1.0 - flash))
			draw_colored_polygon(ArtilleryShell.circle(10.0 + flash * 20.0, 12), Color(1.0, 0.98, 0.73, 1.0 - flash))
		if elapsed < 0.95:
			for i in 24:
				var speed := Vector2.from_angle(float(i) * 2.39996) * (38.0 + float(i % 7) * 16.0)
				var point := (speed * elapsed + Vector2(0, 72.0 * elapsed * elapsed)).round()
				draw_rect(Rect2(point, Vector2(3, 2)), Color(1.0, 0.70, 0.26, 1.0 - elapsed))

func _speaker(who: String) -> Node2D:
	if heemob != null and heemob.speaker(who) != null:
		return heemob.speaker(who)
	if flight != null and flight.aboard() and flight.speaker(who) != null:
		return flight.speaker(who)
	if escape != null and escape.running():
		var node := escape.speaker(who)
		if node != null:
			return node
	match who:
		"You": return player
		"Donat": return party_donat
		"Opto": return party_opto
		"Kroon": return kroon
		"Greblo": return coil_greblo if is_instance_valid(coil_greblo) else brig.greblo
		"Sevina": return brig.sevina
		"Guard": return brig.guards[0]
		"Dock foreman": return folk.get("foreman")
		"Mašnica":
			if is_instance_valid(presents.boss):
				return presents.boss
			return presents.her if presents.in_room() else folk.get("masnica")
		"": return null
	return folk.get(who.to_lower())

## Plays [speaker, text] pairs (a third item: a Callable run when the line shows); `talker` is
## who a name shared by many (a sailor) stands for.
func _play(pairs: Array, finished: Callable = Callable(), choices: Array = [], talker: Node2D = null) -> void:
	var ui := _ui()
	if ui == null:
		if finished.is_valid():
			finished.call()
		return
	_scene_on = true
	var lines: Array = pairs.map(func(pair: Array) -> Dictionary:
		var focus := _speaker(String(pair[0]))
		if talker is Townsman and (talker as Townsman).display_name == String(pair[0]):
			focus = talker
		var line := {"speaker": pair[0], "text": pair[1], "focus": focus}
		if pair.size() > 2:
			line["on_show"] = pair[2]
		return line)
	ui.play_scene(lines, func() -> void:
		_scene_on = false
		if finished.is_valid():
			finished.call(), choices)

# ---------- townsfolk ----------

## Someone of Dijkhaven at their work: walks between stops with a tool or a load in hand, and
## works a while at each.
class Townsman extends StationStaff:
	const WALK_SPEED := 28.0
	var world: Node             # needs tiled_loader and _ui(); Touch has townsfolk too
	var tool: Tool
	var stops: Array[Vector2] = []
	var walking := false
	var _next := 0
	var _wait := 0.0
	var _path := PackedVector2Array()
	var _path_index := 0

	func setup(owner_world: Node, tool_name: String, at: Array[Vector2], first_wait: float) -> void:
		world = owner_world
		stops = at
		_next = 1 % stops.size()
		_wait = 1.0 + first_wait
		if not tool_name.is_empty():
			tool = Tool.new()
			tool.kind = tool_name
			tool.man = self
			add_child(tool)

	func _process(delta: float) -> void:
		var ui: GameUI = world._ui()
		if ui != null and (ui.scene_playing() or ui.modal_overlay.visible):
			return
		if tool != null:
			tool.step(delta)
		step(delta)

	func step(delta: float) -> void:
		if stops.size() < 2:
			return
		if _wait > 0.0:
			_wait -= delta
			return
		if not walking:
			walking = true
			_path = world.tiled_loader.get_walk_path(global_position, stops[_next])
			_path.append(stops[_next])
			_path_index = 0
		var budget := WALK_SPEED * delta
		while budget > 0.0 and _path_index < _path.size():
			var target := _path[_path_index]
			var distance := global_position.distance_to(target)
			if absf(target.x - global_position.x) > 1.0:
				_face(target.x < global_position.x)
			if distance <= budget:
				global_position = target
				budget -= distance
				_path_index += 1
			else:
				global_position += (target - global_position) / distance * budget
				budget = 0.0
		if _path_index >= _path.size():
			walking = false
			_wait = 3.5
			_next = (_next + 1) % stops.size()
		z_index = 100 + int(global_position.y)

	func _face(left: bool) -> void:
		for child in get_children():
			if child is Sprite2D:
				(child as Sprite2D).flip_h = left
		if tool != null:
			tool.scale.x = -1.0 if left else 1.0

## What a townsman holds, drawn over their sprite in whole pixels and moved as they work.
class Tool extends Node2D:
	const INK := Color("1c1730")
	const WOOD := Color("7a4a32")
	const CHEESE := Color("ffd452")
	const STEEL := Color("a8b0c4")
	var kind := ""
	var man: Townsman
	var t := 0.0

	func step(delta: float) -> void:
		t += delta
		queue_redraw()

	func _box(x: float, y: float, w: float, h: float, color: Color) -> void:
		draw_rect(Rect2(x - 1, y - 1, w + 2, h + 2), INK)
		draw_rect(Rect2(x, y, w, h), color)

	func _draw() -> void:
		var beat := roundf(sin(t * 6.0) * 2.0)
		match kind:
			"cheese":
				_box(-6, -27, 12, 5, CHEESE)
				draw_rect(Rect2(-4, -26, 5, 1), Color("fff0b4"))
			"crate":
				_box(3, -13, 9, 8, Color("ce965c"))
				draw_line(Vector2(3, -13), Vector2(12, -5), WOOD)
			"barrel":
				# Rolled along in front; its hoop turns as it goes.
				draw_circle(Vector2(12, -5), 6.0, INK)
				draw_circle(Vector2(12, -5), 5.0, WOOD)
				var turn := t * (5.0 if man.walking else 0.0)
				draw_line(Vector2(12, -5) - Vector2.from_angle(turn) * 4.0, Vector2(12, -5) + Vector2.from_angle(turn) * 4.0, Color("ce965c"))
			"broom":
				draw_line(Vector2(5, -12), Vector2(9 + beat, -1), WOOD, 1.0)
				draw_rect(Rect2(7 + beat, -2, 5, 3), CHEESE)
			"pole":
				draw_line(Vector2(7, 0), Vector2(7, -30), WOOD, 1.0)
				draw_rect(Rect2(6, -33, 3, 3), CHEESE if int(t * 6.0) % 2 else Color("ff9a3c"))
			"knife":
				draw_rect(Rect2(6, -10 + beat, 5, 1), STEEL)
			"hammer":
				draw_line(Vector2(6, -9), Vector2(11, -14 + beat * 2.0), WOOD, 1.0)
				draw_rect(Rect2(9, -17 + beat * 2.0, 5, 3), STEEL)
				if beat >= 2.0:
					draw_rect(Rect2(14, -9, 1, 1), CHEESE)
					draw_rect(Rect2(16, -11, 1, 1), CHEESE)
			"wrench":
				draw_line(Vector2(6, -9), Vector2(10, -11 + beat), STEEL, 1.0)
			"cloth":
				draw_rect(Rect2(6 + beat, -13, 4, 4), Color("f6f4ec"))
			"can":
				_box(6, -11, 5, 4, Color("58b296"))
				for k in 3:
					draw_rect(Rect2(13 + k, -8 + fmod(t * 14.0 + k * 3.0, 8.0), 1, 2), Color("b0dcee"))
			"rod":
				draw_line(Vector2(5, -9), Vector2(17, -20), WOOD, 1.0)
				draw_line(Vector2(17, -20), Vector2(17, 14 + roundf(sin(t * 1.5))), Color("f6f4ec"), 1.0)
			"crumbs":
				for k in 3:
					var fly := fmod(t * 0.8 + k * 0.3, 1.0)
					draw_rect(Rect2(6 + fly * 12.0, -12 + fly * fly * 14.0, 1, 1), CHEESE)
			"letters":
				_box(5, -12, 5, 3, Color("f6f4ec"))
			"basket":
				_box(4, -10, 7, 4, Color("ce965c"))
				draw_rect(Rect2(5, -12, 2, 2), CHEESE)
				draw_rect(Rect2(8, -12, 2, 2), Color("e2583c"))

## Softens the city's colours (COLOUR_KEPT, CONTRAST) with a full-screen
## filter that sits over the world and under the game's UI.
func _add_colour_filter() -> void:
	var layer := CanvasLayer.new()
	layer.name = "ColourFilter"
	layer.layer = 1
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader := Shader.new()
	shader.code = """shader_type canvas_item;
uniform sampler2D screen : hint_screen_texture, filter_linear;
uniform float kept = 0.78;
uniform float contrast = 0.92;
uniform float night = 0.0;
void fragment() {
	vec3 c = texture(screen, SCREEN_UV).rgb;
	float grey = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(vec3(grey), c, kept);
	c = mix(vec3(0.5), c, contrast);
	c = mix(c, c * vec3(0.34, 0.42, 0.72) + vec3(0.0, 0.004, 0.02), night);
	COLOR = vec4(c, 1.0);
}"""
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("kept", COLOUR_KEPT)
	material.set_shader_parameter("contrast", CONTRAST)
	rect.material = material
	night_material = material
	layer.add_child(rect)
	add_child(layer)
