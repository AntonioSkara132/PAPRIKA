class_name KrizmaniRockWorld
extends GameWorld

## The bare Republic rock where the Lasta puts down after the Dust Coyotes'
## raid (CoyoteRaidWorld), and the Krizmani's ambush (docs/story/
## after_the_flagship.md, "The Krizmani"). Map: tools/build_krizmani_rock_world.py.
##
## 1. Landing (LAND_LINES). LANDED_FLAG, saved.
## 2. Looking round (explore): the party walks the rock. North of the pad
##    the Senate's Way climbs between statues to a plaza round the Senate's
##    Flame, a great brazier: the Old Republic's memorial to the Senate's last
##    stand at the Fall (year 75). The New Republic cherishes the Old Republic
##    and keeps it; the Senators are contested (great leaders of a great
##    nation to some, to many the rulers of a cruel, totalitarian state: red
##    paint, a statue pulled down). In it: the stele with the New
##    Republic's honour to the Senate and an answer in red paint (LOOKS "stele"), Senator Kristof, Opto's father, his
##    shield raised ("kristof"), Senators Mira and Ivo, and the stone Krizmani
##    the New Republic set over them as an honour guard ("krizman"): all three are
##    living Krizmani standing still on their plinths (Krizman.set_statue);
##    the others wait out of sight. The cold brazier was stacked with fresh
##    wood for the Lastans: a trap. Lighting it starts the camp; nothing on the
##    rock is anyone's to attack until the fight (nearest_hostile).
## 3. The camp: the three sit on the benches round the flame while Veki patches the Lasta,
##    and talk (CAMP_LINES, short). Greblo and five Krizmani creep in from all
##    round the camp, a tenth seen (CREEP_SECONDS, to CREEP_SHARE of the way);
##    halfway through one stone Krizman is gone from his plinth ("*gone": he
##    creeps in too), then another has turned his head ("*turn"); the two left
##    step down at the ambush. The "*" lines catch them.
##    Then the ambush (AMBUSH_LINES): a Banishing bolt at Donat, Greblo. The
##    AMBUSH_FLAG is saved: a load from here on starts the fight (LOAD_LINES).
## 4. The fight, in the Ambar style (AmbarTeams; the party team 0): Greblo
##    and seven Krizmani (Krizman: hard to see, Banishing, Tvrdium). Banished
##    companions are out until the fight ends or starts again. When Greblo
##    withdraws (at Krizman.WITHDRAW_SHARE) his men still standing withdraw with
##    him; the fight is won when nobody of theirs is left on the rock. A
##    knockout starts it again (LOST_LINES).
## 5. Won (WON_LINES): who they were, the beacon that gave the Lastans away,
##    and Veki's cracked engine coil: Veki has a friend in Dijkhaven. DONE_FLAG,
##    saved. Then Veki at the Lasta takes them aboard (fly_on): the flight
##    to Dijkhaven plays in her control room (LastaFlightWorld), which sets
##    FLOWN_FLAG when the Lasta sets off.
## Saves keep the party's place in Phoenix (this is an area of the Phoenix
## save, as the raid is); Main.world_area brings a save here from the raid's
## end on.

## Veki is ready to fly on: the party boards the Lasta (Main opens
## LastaFlightWorld, which flies on to Dijkhaven).
signal lasta_flight_requested

const MAP := "res://maps/krizmani_rock.tmj"
const FLAG_PREFIX := PhoenixWorld.FLAG_PREFIX
const LANDED_FLAG := "krizmani_landed"
const AMBUSH_FLAG := "krizmani_ambush"
const DONE_FLAG := "krizmani_done"
const FLOWN_FLAG := "dijkhaven_journey"
const ART := "res://assets/art/krizmani/%s.png"
const VEKI_ART := "res://assets/art/iskra/npcs/veki.png"
## How long the Krizmani take to creep in during the camp's talk, and how far
## of the way from their boulders to the fire they come.
const CREEP_SECONDS := 20.0
const CREEP_SHARE := 0.62
## How far above rock_fire_at (in front of the brazier) the bowl's wood is.
const FLAME_RISE := 41.0
## The seven and where they stand: [marker, sprite and kind].
## Four creep in from all round the plaza; three stand on plinths by the Way as stone Krizmani
## (the first to go is the first here, then the second turns his head).
const KRIZMANI := [["rock_k1_at", "blade"], ["rock_k2_at", "crossbow"], ["rock_k3_at", "knives"], ["rock_k4_at", "blade"],
	["rock_statue_2_at", "blade", true], ["rock_statue_4_at", "knives", true], ["rock_statue_3_at", "crossbow", true]]

const LAND_LINES := [
	["", "The Lasta comes down hard on a bare grey rock, coughing smoke from her port engine. Then everything is very quiet."],
	["Veki", "Home sweet rock. Air leaks first, then the engine. Give me an hour, and don't touch anything that hums."],
	["Donat", "A Republic rock, in the middle of Republic space, the day after half the Republic heard about us. Lovely."],
	["", "From the pad an old paved road climbs between stone statues to a round plaza, where a great stone brazier stands among columns."],
	["Veki", "Then go and look at the statues, light that big fire up there, keep your heads down, and let me work."],
]
## At the fire. A "*" line is the narrator, looking at a Krizman creeping in; "*gone" at the
## plinth one stone Krizman has just left (he creeps in too); "*turn" at the other, who turns his
## head to the fire.
const CAMP_LINES := [
	["", "The Senate's Flame is cold, but somebody has stacked its bowl with fresh dry wood, as if guests were expected. Opto lights it, and it roars up under the old stone star. Far below, Veki's hammer rings from the engine."],
	["Opto", "(He keeps looking across the flames at his father's statue.) Half of them call him a great man, and somebody wrote tyrant under him. I don't know whose son I am."],
	["*", "Out past the firelight, something shimmers between the boulders. Then there is nothing there."],
	["Donat", "Don't look at the stone Krizmani too long. I never saw a Krizman in all my years in the Republic. Nobody has, and lived to tell about it."],
	["*gone", "Down by the road, one of the stone Krizmani is gone. His plinth is empty."],
	["Opto", "Donat. Weren't there... three of them?"],
	["*turn", "Another stone Krizman has turned his head. He is looking at the fire."],
	["Donat", "(Very quietly.) Opto. Don't look up. When I say now: shield."],
]
## What there is to look at round the memorial: the prompt, then the lines (the first time; a
## look again shows the first line only).
const LOOKS := {
	"stele": ["Read the tablet", [
		["", "A tall stone stele, kept clean. At the top the Old Republic's star, and under it, smaller, the New Republic's gold triangle, as if the one had grown out of the other."],
		["", "THE FALL, YEAR 75. Here the Senate of the great Republic made its last stand, and here it fell, to the last Senator. The New Republic carries its flame. HONOUR TO THE SENATE."],
		["", "Under it, older and worn, the Old Republic's own words: ...OF THE SENATE, WHO STOOD HERE SO THAT OTHERS COULD GET AWAY."],
		["", "Across the foot of the stele someone has painted, in red gone brown: ASK BREECIA HOW GREAT. Someone else has tried to scrub it off, and given up halfway."],
		["Donat", "In the Republic they teach you the Senate were giants. Out here people remember the schools that wouldn't teach their language, and the sons sent off to die in other people's wars. Both lots are telling the truth."],
	]],
	"kristof": ["Look at the statue", [
		["", "Beside the great brazier, one Senator among the others, a man in a long robe raises a round shield with the Old Republic's star on it, as if to cover someone behind him. The plinth reads: KRISTOF, SENATOR OF THE GREAT REPUBLIC. Dried flowers lie at his feet, and under his name someone has scratched TYRANT."],
		["Opto", "Kristof. (He stands very still.) Dalibor said Kristof. And that's... that's my shield."],
		["Donat", "Your father."],
		["Opto", "Flowers, and TYRANT, on the same stone. (Quietly.) Which one was he?"],
		["Donat", "Probably both. Most of them were."],
	]],
	"mira": ["Look at the statue", [
		["", "A Senator with a scroll held to her chest. The plinth reads: MIRA, SENATOR. Someone has taken a hammer to the scroll, and someone else has tied a ribbon over the crack."],
	]],
	"lada": ["Look at the statue", [
		["", "A Senator with her hair up, the book of the laws open in her hands. The plinth reads: LADA, SENATOR, WHO WROTE THE LAWS. The page she holds open has been chiselled smooth."],
	]],
	"ivo": ["Look at the statue", [
		["", "Old Senator Ivo lies on his back beside his plinth, his staff still in his hand and his head a step away from his shoulders. A rope is still knotted round the stone feet left up on the plinth. In red paint over IVO, SENATOR, THE ELDEST: NEVER AGAIN."],
	]],
	"krizman": ["Look at the statue", [
		["", "A hooded figure in stone by the road, newer than the Senators and cut sharper: an honour guard the New Republic set over them. There are three of them along the Way. The plinth reads only: KRIZMANI."],
		["Donat", "Krizmani. (He frowns.) All my years in the Republic I never saw one. Nobody puts up statues of them. Nobody's supposed to know what they look like."],
	]],
}
const AMBUSH_LINES := [
	["", "A violet bolt comes out of nothing, straight at Donat's chest. He glitches, and it passes through where he sat."],
	["Donat", "Now! Banishing!"],
	["", "The two stone Krizmani left step down off their plinths, and the stone runs off them like dust."],
	["Greblo", "(A grey figure steps out of the shimmer, in dulled Istrator armour.) Quick. They told me you were quick."],
	["Greblo", "A Senator's son, warming his hands at his father's flame. We laid the fire, and you sat down."],
	["Greblo", "Greblo, of the Krizmani. Two hackers and a Brine, by order of the Republic. The hackers we banish. The Brine we bring home."],
	["Opto", "I'd rather not be banished, thank you."],
	["Greblo", "Nobody would. Krizmani: drink."],
	["", "All round the fire, figures thin out into the air, until only a faint shimmer is left of them, and the glint of violet blades."],
]
## A load once the ambush has started.
const LOAD_LINES := [
	["", "The shimmer closes in round the fire."],
	["Greblo", "Krizmani: drink."],
]
const AMBUSH_HINT := "The Krizmani are very hard to see: watch for the shimmer and their violet warnings. Banishing can't touch you, a Brine, but it takes Donat and Opto out of the fight unless they glitch or stand in Opto's shield. Their Tvrdium armour sends a quarter of every melee blow back."
const WON_LINES := [
	["", "Past the beacon, a small grey ship lifts off the rock without lights and is gone. The Krizmani's shimmer fades out of the dust."],
	["Opto", "(Sitting down hard.) That bolt went past my ear. Banishing. They came here to banish us. Not to catch us. To end us."],
	["Donat", "That's what the Krizmani are for. The Republic doesn't arrest hackers it's afraid of. It erases them."],
	["You", "Their blades did nothing to me."],
	["Donat", "You're a Brine. Banishing can't touch you. That's why they brought swords as well."],
	["Opto", "And the one in charge? The grey Istrator armour?"],
	["Donat", "Greblo. The only soldier in the Republic who wears Istrator armour without being an Admin. They gave it to him. He'll never forgive us for making him run."],
	["Opto", "How did they even know we'd land here?"],
	["", "On the rim of the basin, the old survey beacon's red lamp blinks. It has been blinking the whole time."],
	["Donat", "Republic space. Every rock has a beacon, and every beacon has ears. We landed in their front yard."],
	["Veki", "(Coming over from the Lasta, wiping her hands.) The leaks are patched. The bad news is the port engine: the coil's cracked right through. She'll fly, but not far, and not fast."],
	["Veki", "I need a new coil, and the only places this side of the Republic that sell one are Republic cities."],
	["Donat", "A Republic city. With BugBeard hunting me, the Coyotes' friends looking for us, and Greblo telling everyone what we look like."],
	["Veki", "Then we go to Dijkhaven, on Nizina. I have a friend there who smuggles ship parts out to Engineeria, for the Green Squirrels."],
	["Donat", "The Green Squirrels have somebody inside a Republic city?"],
	["Veki", "Where did you think they got the parts? If there's a coil to be had, my friend knows which crate it's in. We ask at the tavern, De Natte Eend, and we're quick about it."],
]
const FLY_LINES := [
	["", "Veki goes up the Lasta's ramp first. Donat and Opto follow you aboard, and the ramp comes up behind you."],
]
const LOST_LINES := [
	["", "You go down in the dust. A grey boot turns you over."],
	["Greblo", "Again? Good. I like a long hunt. Krizmani, drink."],
]

var markers: Dictionary = {}
var area_rect := Rect2()
var teams: AmbarTeams
var party: TravelParty
var party_donat: DonatFighter
var party_opto: OptoFighter
var fight := ""
var foes: Array[Enemy] = []
var greblo: Krizman
var veki_figure: Sprite2D
## Companions banished in this fight: out until it ends or starts again.
var banished: Array[RaidSoldier] = []
## A bot that plays the MC (ArenaMcAi), for simulations; null in play.
var bot: ArenaMcAi

var _fight_held := false
var _fight_ending := false
var _saved_bodies: Dictionary = {}
var _phoenix_position := Vector2.ZERO
var _spawned := 0
var _scene_on := false
var _shimmers := 0
var _creeping: Array[Tween] = []
var fire: CampFire
var spots: Dictionary = {}       # id -> RockSpot: the memorial's looks and the fire
var _looked: Dictionary = {}

func _ready() -> void:
	add_to_group("game_world")
	_phoenix_position = GameState.player_position
	actors_root = Node2D.new()
	actors_root.name = "Actors"
	add_child(actors_root)
	tiled_loader = TiledLoader.new()
	tiled_loader.name = "TiledWorld"
	add_child(tiled_loader)
	if not tiled_loader.load_map(MAP):
		push_error("Krizmani rock map could not be loaded.")
		return
	move_child(tiled_loader, 0)
	var dark := ColorRect.new()
	dark.name = "Dark"
	dark.color = Color("100d1e")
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
	area_rect = Rect2(marker("rock_rect_origin"), marker("rock_rect_end") - marker("rock_rect_origin"))
	teams = AmbarTeams.new(self)
	add_child(teams)
	process_physics_priority = ArenaTeams.SLOT_START - 50
	_spawn_player(marker("rock_mc_at"), "res://art/concepts/source/player.png")
	player.respawn_position = marker("rock_mc_at")
	player.respawn_location_name = "the Lasta's pad"
	teams.mc = player
	_sync_party()
	veki_figure = Sprite2D.new()
	veki_figure.texture = load(VEKI_ART)
	veki_figure.offset = Vector2(0, -veki_figure.texture.get_height() / 2.0)
	veki_figure.position = marker("rock_veki_at")
	veki_figure.z_index = 100 + int(veki_figure.position.y)
	actors_root.add_child(veki_figure)
	# The Senate's Flame burns in the brazier's bowl, over its marker; cold until the camp.
	fire = CampFire.new()
	fire.position = marker("rock_fire_at") + Vector2(0, -FLAME_RISE)
	fire.z_index = 100 + int(marker("rock_fire_at").y) + 1
	fire.visible = false
	actors_root.add_child(fire)
	GameState.health_changed.connect(_on_health_changed)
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
	if party != null:
		return
	party = TravelParty.new(self)
	add_child(party)
	party_donat = DonatFighter.new()
	party_donat.name = "PartyDonat"
	party_donat.configure("donat", "Donat", "res://assets/art/smokva/donat.png", _walkable(marker("rock_donat_at")), "sword", 0, self)
	party_donat.max_health = 320
	party_donat.health = 320
	party_donat.armor = 3
	party_donat.speed = 92.0
	party_donat.strike_damage = int(GameData.enemy("donat_duel").get("damage", 28))
	party_donat.apply_ledomat_reward()
	party_donat.strike_cooldown = 1.1
	actors_root.add_child(party_donat)
	party_donat._refresh_health_bar()
	party_donat.set_talk(func() -> void: _tell("Donat", _donat_says()))
	party.add_companion(party_donat)
	party_opto = OptoFighter.create(self, _walkable(marker("rock_opto_at")), 1)
	actors_root.add_child(party_opto)
	party_opto._refresh_health_bar()
	party_opto.set_talk(func() -> void: _tell("Opto", _opto_says()))
	party_opto.add_to_group("opto")
	party_opto.return_point = marker("rock_mc_at")
	party.add_companion(party_opto)
	GameState.apply_companion_health("donat", party_donat)
	party.select(0)
	party.player_order = "follow"

func _donat_says() -> String:
	if has_flag(DONE_FLAG):
		return "A Republic city. Of course it's a Republic city."
	return "I don't like this rock. Too many places to stand where nobody can see you."

func _opto_says() -> String:
	if has_flag(DONE_FLAG):
		return "I'm keeping the shield up from now on. All the time. Even when I sleep."
	return "Look, footprints in the dust over there. I thought nobody lived here?"

func _companions() -> Array[RaidSoldier]:
	var out: Array[RaidSoldier] = []
	for companion in [party_donat, party_opto]:
		if is_instance_valid(companion):
			out.append(companion)
	return out

## The party at the Lasta's ramp, or (`at_fire`) on the stones round the fire.
func _place_party(at_fire: bool = false) -> void:
	party.select(0)
	move_player(_walkable(marker("rock_seat_mc_at" if at_fire else "rock_mc_at")))
	var spots := [[party_donat, "rock_seat_donat_at" if at_fire else "rock_donat_at"],
		[party_opto, "rock_seat_opto_at" if at_fire else "rock_opto_at"]]
	for pair: Array in spots:
		var companion := pair[0] as RaidSoldier
		if is_instance_valid(companion):
			companion.revive(companion.max_health)
			companion.place(_walkable(marker(String(pair[1]))))
			companion.set_order("follow")

func controlled_actor() -> CharacterBody2D:
	if party != null:
		return party.controlled_actor()
	return super.controlled_actor()

func party_leader() -> Node2D:
	return party.controlled_actor() if party != null else player

func attack_as(actor: CharacterBody2D) -> void:
	if party != null and party.attack_as(actor):
		return
	super.attack_as(actor)

func drive_player_body(body: Player, delta: float) -> bool:
	if bot != null and body == player and (party == null or party.controlled_actor() == player):
		bot.step(body, self, delta)
		return true
	return party != null and party.drive_player_body(body, delta)

func _unhandled_input(event: InputEvent) -> void:
	if party != null and player != null and not player.ui_is_open() and not get_tree().paused:
		if party.handle_input(event):
			get_viewport().set_input_as_handled()
			var ui := _ui()
			if ui != null:
				ui.refresh_location()
			return
	super._unhandled_input(event)

# ---------- place, camera, saves ----------

func move_player(to: Vector2) -> void:
	if party != null:
		party.move_all(to)
	else:
		player.global_position = to
		player.velocity = Vector2.ZERO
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

func location_title() -> String:
	return "A REPUBLIC ROCK"

func story_status_text() -> String:
	if fight == "rock":
		return "The Krizmani ambush (%d left). %s" % [_standing(), AMBUSH_HINT]
	if has_flag(DONE_FLAG):
		return "The Krizmani are beaten and Greblo has fled. The Lasta's engine coil is cracked: she needs a new one. Veki has a friend in Dijkhaven, a Republic city on Nizina, who smuggles ship parts to Engineeria for the Green Squirrels. Talk to Veki at the Lasta to fly there."
	if not _scene_on and not foes.is_empty() and fight == "":
		return "The Lasta is down on a Republic rock for repairs. Look round the old memorial up the Senate's Way, then light the Senate's Flame and sit down while Veki works."
	return "The Lasta is down on a bare Republic rock for repairs. The Lastans sit by a fire while Veki works."

## Saves made here keep the party's place in Phoenix; the flags say where the journey is.
func capture_player_position() -> void:
	GameState.player_position = _phoenix_position
	for id: String in GameState.COMPANIONS:
		GameState.capture_companion_health(id)

## A knockout in the fight never reloads: it starts again.
func fight_blocks_reload() -> bool:
	return fight != ""

func apply_loaded_state() -> void:
	_end_fight()
	_place_party()
	# Main cancels any scene after this call when it switches worlds.
	_open.call_deferred()

func _open() -> void:
	if has_flag(DONE_FLAG):
		fire.visible = true
		_offer_flight()
		_refresh_status()
		return
	if has_flag(AMBUSH_FLAG):
		start_fight(LOAD_LINES)
		return
	if not has_flag(LANDED_FLAG):
		land()
		return
	explore()

func land() -> void:
	_scene_on = true
	_scene(_lines(LAND_LINES), func() -> void:
		set_flag(LANDED_FLAG)
		capture_player_position()
		GameState.save_game(false)
		explore())

# ---------- the camp and the ambush ----------

## Free to look round: the two "statues" on their plinths, the others out of sight and still;
## the memorial's looks and the fire to sit by.
func explore() -> void:
	_scene_on = false
	_end_fight()
	_place_party()
	foes = _spawn_foes(false)
	for foe in foes:
		foe.set_physics_process(false)
		if not foe.has_meta("plinth"):
			foe.visible = false
			foe.process_mode = Node.PROCESS_MODE_DISABLED
			foe.remove_from_group("damageable")
			foe.set_meta("layer", foe.collision_layer)
			foe.collision_layer = 0
	_spots_on(true)
	_refresh_status()

## The three by the fire, talking, while the Krizmani creep in.
func camp() -> void:
	_scene_on = true
	_spots_on(false)
	fire.visible = true
	if foes.is_empty():
		_end_fight()
		foes = _spawn_foes(false)
	_place_party(true)
	for companion in _companions():
		companion.set_order("hold")
	for foe in foes:
		foe.process_mode = Node.PROCESS_MODE_INHERIT
		foe.visible = true
		if foe.has_meta("layer"):
			foe.collision_layer = int(foe.get_meta("layer"))
			foe.remove_meta("layer")
		foe.set_physics_process(false)
		if foe.has_meta("plinth"):
			continue
		if not foe.is_in_group("damageable"):
			foe.add_to_group("damageable")
		(foe as Krizman)._show()
		_creep(foe)
	_refresh_status()
	_scene(_lines(CAMP_LINES), ambush)

func _creep(foe: Enemy, seconds: float = CREEP_SECONDS) -> void:
	var tween := foe.create_tween()
	# His drawing depth follows him (his physics, which would keep it, is off while they talk).
	var step := func(at: Vector2) -> void:
		foe.global_position = at
		foe.z_index = 100 + int(at.y)
	tween.tween_method(step, foe.global_position, _creep_spot(foe), seconds).set_trans(Tween.TRANS_SINE)
	_creeping.append(tween)

func _statues() -> Array:
	return foes.filter(func(foe: Variant) -> bool: return is_instance_valid(foe) and foe.has_meta("plinth"))

## "*gone": the first stone Krizman leaves his plinth, unseen, and creeps in to the fire.
func _statue_gone() -> void:
	var them := _statues()
	if them.is_empty():
		return
	var krizman := them[0] as Krizman
	if not krizman.statue:
		return
	krizman.set_statue(false)
	krizman.remove_meta("plinth")
	krizman.set_meta("start", krizman.global_position)
	_creep(krizman, CREEP_SECONDS * 0.5)

## "*turn": the other turns his head (he faces the other way now).
func _statue_turns() -> void:
	for foe in _statues():
		var krizman := foe as Krizman
		if krizman._sprite != null:
			krizman._sprite.flip_h = not krizman._sprite.flip_h

# ---------- the memorial ----------

## Somewhere to use: a look at the memorial, or the fire.
class RockSpot extends Node2D:
	signal used(id: String)
	var spot_id := ""
	var text := ""

	func get_interaction_text() -> String:
		return text

	func interact(_actor: Node) -> void:
		used.emit(spot_id)

func _spots_on(on: bool) -> void:
	if spots.is_empty():
		var at := {"fire": "rock_fire_at"}
		for id: String in LOOKS:
			at[id] = "rock_look_%s_at" % id
		for id: String in at:
			var spot := RockSpot.new()
			spot.name = "Spot_" + id
			spot.spot_id = id
			spot.text = "Light the Senate's Flame and sit down" if id == "fire" else String(LOOKS[id][0])
			spot.global_position = marker(String(at[id]))
			spot.used.connect(_on_spot)
			actors_root.add_child(spot)
			spots[id] = spot
	for spot: RockSpot in spots.values():
		if on and not spot.is_in_group("interactable"):
			spot.add_to_group("interactable")
		elif not on and spot.is_in_group("interactable"):
			spot.remove_from_group("interactable")

## The Krizmani beaten: Veki, by the Lasta, waits for the word to fly on.
func _offer_flight() -> void:
	if spots.has("veki"):
		return
	var spot := RockSpot.new()
	spot.name = "Spot_veki"
	spot.spot_id = "veki"
	spot.text = "Board the Lasta for Dijkhaven"
	spot.global_position = _walkable(marker("rock_veki_at"))
	spot.used.connect(_on_spot)
	actors_root.add_child(spot)
	spot.add_to_group("interactable")
	spots["veki"] = spot

func fly_on() -> void:
	_scene(_lines(FLY_LINES), func() -> void:
		lasta_flight_requested.emit())

func _on_spot(id: String) -> void:
	if _scene_on or fight != "":
		return
	if id == "veki":
		fly_on()
		return
	if id == "fire":
		camp()
		return
	var lines: Array = LOOKS[id][1]
	_scene(_lines(lines if not _looked.has(id) else lines.slice(0, 1)))
	_looked[id] = true

func _stop_creeping() -> void:
	for tween in _creeping:
		if tween != null and tween.is_valid():
			tween.kill()
	_creeping.clear()

## Where a Krizman creeping in from `foe`'s boulder stops: CREEP_SHARE of the way to the fire;
## for one on a plinth, the ground in front of it.
func _creep_spot(foe: Node2D) -> Vector2:
	var from: Vector2 = foe.get_meta("start", foe.global_position)
	if foe.has_meta("plinth"):
		return _walkable(from + Vector2(0, 16))
	return _walkable(from.lerp(marker("rock_fire_at"), CREEP_SHARE))

## The bolt at Donat: the fight starts where they crept to. Saved.
func ambush() -> void:
	set_flag(AMBUSH_FLAG)
	capture_player_position()
	GameState.save_game(false)
	_stop_creeping()
	for foe in foes:
		if is_instance_valid(foe):
			foe.global_position = _creep_spot(foe)
			# The statues step down, seen a moment before they drink.
			if (foe as Krizman).statue:
				(foe as Krizman).set_statue(false)
				(foe as Krizman)._seen_left = 1.5
	greblo._seen_left = 2.5
	greblo._show()
	_begin(AMBUSH_LINES, false)
	GameState.notify(AMBUSH_HINT)

# ---------- the fight ----------

func _physics_process(_delta: float) -> void:
	if player != null and not get_tree().paused:
		_check_fight()
	if fight != "":
		teams.step_shields(_delta)

## A try at the fight from the start: the party round the fire, the Krizmani
## close in, `lines` first (a knockout's, or a load's).
func start_fight(lines: Array = LOST_LINES) -> void:
	fire.visible = true
	_end_fight()
	_place_party(true)
	foes = _spawn_foes(true)
	_begin(lines, true)

func _begin(lines: Array, again: bool) -> void:
	if party == null or has_flag(DONE_FLAG):
		return
	fight = "rock"
	_fight_ending = false
	GameState.restore_health()
	teams.mc = player
	teams.mc_beaten = false
	_join_team(player)
	for companion in _companions():
		companion.revive(companion.max_health)
		_join_team(companion)
		companion.set_order("attack")
	for foe in foes:
		teams.register(foe, 1, true, String(foe.definition.get("name", foe.enemy_id)), foe.enemy_id)
	_hold_fight(true)
	_refresh_status()
	_scene(_lines(lines), func() -> void:
		_scene_on = false
		_hold_fight(false)
		_refresh_status()
		if again:
			GameState.notify(AMBUSH_HINT))

## Greblo and his seven, hidden, at their boulders (`close`: already crept in).
func _spawn_foes(close: bool) -> Array[Enemy]:
	var out: Array[Enemy] = []
	_spawned += 1
	greblo = Krizman.new()
	greblo.configure("greblo", ART % "greblo", _walkable(marker("rock_greblo_at")), "story_greblo_%d" % _spawned)
	greblo.exit_point = marker("rock_rect_end") + Vector2(0, -area_rect.size.y * 0.5)
	greblo.escaped.connect(_on_greblo_withdraws)
	out.append(greblo)
	for pair: Array in KRIZMANI:
		_spawned += 1
		var krizman := Krizman.new()
		var on_plinth := pair.size() > 2
		var at := marker(String(pair[0])) if on_plinth else _walkable(marker(String(pair[0])))
		krizman.configure("krizman_" + String(pair[1]), ART % String(pair[1]), at, "story_krizman_%d" % _spawned)
		krizman.exit_point = greblo.exit_point
		if on_plinth:
			krizman.set_meta("plinth", true)
		out.append(krizman)
	for foe in out:
		foe.set_meta("start", foe.global_position)
		actors_root.add_child(foe)
		if close:
			foe.global_position = _creep_spot(foe)
		elif foe.has_meta("plinth"):
			(foe as Krizman).set_statue(true)
	return out

## Greblo calls his men off: those still standing withdraw with him.
func _on_greblo_withdraws() -> void:
	for foe in foes:
		if foe == greblo or not is_instance_valid(foe) or not foe is Krizman:
			continue
		var krizman := foe as Krizman
		if krizman.health <= 0 or krizman.has_escaped:
			continue
		krizman.has_escaped = true
		krizman.velocity = Vector2.ZERO
		krizman.escaped.emit()
	_refresh_status()

func _join_team(body: Node2D) -> void:
	if not is_instance_valid(body) or not teams.entry_of(body).is_empty():
		return
	var collider := body as CollisionObject2D
	_saved_bodies[body.get_instance_id()] = {"node": body, "layer": collider.collision_layer, "mask": collider.collision_mask, "priority": body.process_physics_priority}
	teams.register(body, 0, false, String(body.name), String(body.name))

## Stops or starts everyone in the fight while a scene plays.
func _hold_fight(on: bool) -> void:
	_fight_held = on
	var nodes: Array = []
	for entry in teams.fighters:
		var node: Node = entry["node"]
		if is_instance_valid(node) and node != player:
			nodes.append(node)
	for node in actors_root.get_children():
		if node is Enemy or node is Projectile or node is OptoFighter.OptoShield or node.is_in_group(FlagshipAdmin.FX_GROUP):
			nodes.append(node)
	for node in nodes:
		if is_instance_valid(node):
			node.set_physics_process(not on)
			if node is CharacterBody2D:
				(node as CharacterBody2D).velocity = Vector2.ZERO

## The Banishing landed on a hacker of the party: out of the rest of this
## fight (down, unseen, still). The fight's end or a new try brings them back.
func banish(body: RaidSoldier) -> void:
	if banished.has(body) or not is_instance_valid(body):
		return
	banished.append(body)
	body.knock_down()
	body.visible = false
	body.set_physics_process(false)
	body.remove_from_group("party_target")
	if party != null and party.controlled_actor() == body:
		party.select(0)
	GameState.notify("%s is banished: out of this fight." % ("Donat" if body == party_donat else "Opto"))

func _unbanish() -> void:
	for body in banished:
		if is_instance_valid(body):
			body.visible = true
			body.set_physics_process(true)
			body.revive(body.max_health)
	banished.clear()

## Takes the Krizmani off the rock and puts the party's bodies back as they were.
func _end_fight() -> void:
	_stop_creeping()
	for node in actors_root.get_children():
		if node is Enemy or node is Projectile or node is OptoFighter.OptoShield or node is SlashArc or node.is_in_group(FlagshipAdmin.FX_GROUP):
			node.queue_free()
	foes.clear()
	greblo = null
	_unbanish()
	if is_instance_valid(party_opto):
		party_opto.cancel_cast()
	teams.clear()
	teams.mc = player
	for id: int in _saved_bodies:
		var saved: Dictionary = _saved_bodies[id]
		var body: Node2D = saved["node"]
		if not is_instance_valid(body):
			continue
		var collider := body as CollisionObject2D
		if not (body is RaidSoldier and (body as RaidSoldier).down):
			collider.collision_layer = int(saved["layer"])
		collider.collision_mask = int(saved["mask"])
		body.process_physics_priority = int(saved["priority"])
	_saved_bodies.clear()
	for node in [player, party_donat, party_opto]:
		if is_instance_valid(node) and node.is_in_group("damageable") and not node is Enemy:
			node.remove_from_group("damageable")
		if is_instance_valid(node) and not node.is_in_group("party_target") and not (node is RaidSoldier and (node as RaidSoldier).down):
			node.add_to_group("party_target")
	_fight_held = false
	_fight_ending = false
	for companion in _companions():
		companion.set_physics_process(true)
		if companion.order == "attack":
			companion.set_order("follow")
	fight = ""

## The Krizmani still in the fight: until down, or gone with Greblo.
func _standing() -> int:
	var count := 0
	for f in foes:
		if not is_instance_valid(f) or (f as Node).is_queued_for_deletion():
			continue
		if f is SokolEnemy and (f as SokolEnemy).has_escaped:
			continue
		if (f as Enemy).health > 0:
			count += 1
	return count

func _check_fight() -> void:
	if fight == "" or _fight_held or _fight_ending:
		return
	teams._drop_freed()
	if _standing() > 0:
		return
	_fight_ending = true
	_fight_won.call_deferred()

func _fight_won() -> void:
	# Let the ones withdrawing get off the rock first.
	await get_tree().create_timer(1.2).timeout
	if fight == "":
		return
	_hold_fight(true)
	for node in actors_root.get_children():
		if node is Projectile or node.is_in_group(FlagshipAdmin.FX_GROUP):
			node.queue_free()
	_scene(_lines(WON_LINES), func() -> void:
		set_flag(DONE_FLAG)
		_end_fight()
		capture_player_position()
		GameState.save_game(false)
		_offer_flight()
		_refresh_status()
		GameState.notify(story_status_text()))

func _on_health_changed(health: int, max_health: int) -> void:
	if health > 0 or fight == "" or _fight_ending:
		return
	GameState.health = 1
	GameState.health_changed.emit.call_deferred(1, max_health)
	_fight_ending = true
	_fight_lost.call_deferred()

func _fight_lost() -> void:
	if fight == "":
		return
	_hold_fight(true)
	start_fight(LOST_LINES)

func movement_factor(_at: Vector2, mover: Node = null) -> float:
	return 0.0 if FlagshipAdmin.netted(mover) else 1.0

## During the fight a fighter never picks someone of its own team. The MC sees
## the Krizmani's shimmer: they are here as well (the companions pick through
## ArenaTeams, which skips them while they are unseen).
func nearest_hostile(origin: Vector2, radius: float) -> Enemy:
	# Nothing on the rock is anyone's to attack outside the fight (the statues least of all).
	if fight == "":
		return null
	var nearest: Enemy
	var best := radius
	var candidates := get_tree().get_nodes_in_group("damageable")
	for node in get_tree().get_nodes_in_group("unseen"):
		if node is Krizman and (node as Krizman).health > 0 and not candidates.has(node):
			candidates.append(node)
	for node in candidates:
		if not node is Enemy or not node.visible or node.is_queued_for_deletion():
			continue
		if node is Krizman and (node as Krizman).statue:
			continue
		if fight != "" and teams.team_of(node) == 0:
			continue
		var distance := origin.distance_to((node as Node2D).global_position)
		if distance < best:
			nearest = node
			best = distance
	return nearest

# ---------- scenes ----------

func _ui() -> GameUI:
	return get_tree().get_first_node_in_group("game_ui") as GameUI

func _refresh_status() -> void:
	var ui := _ui()
	if ui != null:
		ui.refresh_location()

func _line(speaker: String, text: String) -> Dictionary:
	var focus: Node2D = null
	match speaker:
		"You":
			focus = player
		"Donat":
			focus = party_donat
		"Opto":
			focus = party_opto
		"Veki":
			focus = veki_figure
		"Greblo":
			focus = greblo if is_instance_valid(greblo) else null
		"*":
			# The narrator, on one of the Krizmani creeping in (another each time).
			speaker = ""
			var them := foes.filter(func(foe: Variant) -> bool: return is_instance_valid(foe) and foe != greblo and not foe.has_meta("plinth"))
			if not them.is_empty():
				focus = them[(_shimmers * 3) % them.size()]
				_shimmers += 1
		"*gone", "*turn":
			# The narrator, at the stone Krizmani: one gone from his plinth (as the line shows),
			# then the other turning his head.
			var gone := speaker == "*gone"
			speaker = ""
			var them := _statues()
			if not them.is_empty():
				focus = them[0] if gone or them.size() == 1 else them[1]
			return {"speaker": "", "text": text, "focus": focus, "on_show": _statue_gone if gone else _statue_turns}
	return {"speaker": speaker, "text": text, "focus": focus}

func _lines(pairs: Array) -> Array:
	return pairs.map(func(pair: Array) -> Dictionary: return _line(pair[0], pair[1]))

func _scene(lines: Array, finished: Callable = Callable()) -> void:
	var ui := _ui()
	if ui != null:
		ui.play_scene(lines, finished)
	else:
		for line: Dictionary in lines:
			var on_show: Callable = line.get("on_show", Callable())
			if on_show.is_valid():
				on_show.call()
			GameState.notify(String(line["text"]))
		if finished.is_valid():
			finished.call()

func _tell(speaker: String, text: String) -> void:
	_scene([_line(speaker, text)])

## The Senate's Flame, in the brazier's bowl: tall tongues across the bowl, flickering, embers
## rising (drawn at the bowl's wood, FLAME_RISE above rock_fire_at).
class CampFire extends Node2D:
	const TONGUES := [[-11.0, 12.0], [-7.0, 17.0], [-3.0, 22.0], [1.0, 19.0], [5.0, 24.0], [9.0, 16.0], [12.0, 11.0]]
	var t := 0.0

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _draw() -> void:
		var flicker := 0.85 + 0.15 * sin(t * 11.0) * sin(t * 7.3)
		draw_circle(Vector2(0, -8), 46.0 * flicker, Color(1.0, 0.6, 0.25, 0.07))
		draw_circle(Vector2(0, -6), 26.0 * flicker, Color(1.0, 0.65, 0.3, 0.10))
		for k in TONGUES.size():
			var x: float = TONGUES[k][0]
			var h: float = (float(TONGUES[k][1]) + 4.0 * sin(t * (8.0 + k * 1.7) + k * 2.1)) * flicker
			var sway := 1.5 * sin(t * 5.0 + k)
			draw_colored_polygon(PackedVector2Array([Vector2(x - 3.5, 0), Vector2(x + sway, -h), Vector2(x + 3.5, 0)]), Color("d8562a"))
			draw_colored_polygon(PackedVector2Array([Vector2(x - 2.5, 0), Vector2(x + sway * 0.7, -h * 0.75), Vector2(x + 2.5, 0)]), Color("f2a43a"))
			draw_colored_polygon(PackedVector2Array([Vector2(x - 1.2, 0), Vector2(x + sway * 0.4, -h * 0.4), Vector2(x + 1.2, 0)]), Color("ffe08a"))
		for k in 5:
			var life := fmod(t * 0.7 + k * 0.23, 1.0)
			var at := Vector2(-10.0 + k * 5.0 + 4.0 * sin(t * 2.0 + k), -18.0 - life * 30.0)
			draw_rect(Rect2(at, Vector2(1, 1)), Color(1.0, 0.8, 0.4, 1.0 - life))
