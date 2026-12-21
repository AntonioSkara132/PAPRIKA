class_name FlagshipWorld
extends GameWorld

## The boarding of Sevina's flagship, after the fleet battle over Phoenix
## (PhoenixFleetHome). The Lasta and Bojko's warship hook the crippled flagship
## and tear her hull open; the party comes in through the Lasta's breach, the
## Breecians (Malko, Štipki, Bojko, their soldiers and Dvornik, who left the
## Republic after Sevina abandoned him on Krpa) through their warship's.
##
## The map is maps/flagship.tmj (tools/build_flagship_world.py), one area per
## room, each drawn by its approved concept script. Like LastaFlightWorld this
## is a world of its own while GameState.current_planet stays "phoenix": the
## fleet battle's win sets FLAG_PREFIX + HOOKED_FLAG and asks Main for this
## world (PhoenixWorld.flagship_requested), and Main opens it for a Phoenix
## save that has the hook but not DONE_FLAG (Main.world_area). Saves keep the
## party's place in Phoenix (capture_player_position); where the boarding is
## comes from the flags.
##
## The fights are in the Ambar style (AmbarWorld): the party and its allies are
## team 0 and the Republic team 1 (AmbarTeams); a fight comes in waves; the
## allies fight on their own, but only team 1 decides a wave; a knockout never
## reloads: the fight starts again from the wave it was on; each fight won
## sets its flag and saves.
##
## The rooms, in order (the approved flow, tools/create_flagship_interior_concept.py):
##  1. hooked: the hook scene, then the hangar.
##  2. hangar: three waves of the flagship's crew, everyone together
##     (HANGAR_FLAG). Then the squad splits (SPLIT_LINES) and the party goes
##     up to the gun deck; the game is saved.
##  3. gun_deck: the Lastans alone: a wave of the crew, then the Gunner, the
##     Samurai and the Bosun (FlagshipAdmin) with two more. Each Admin runs
##     out of the far door at a third of his health; once they are all gone and
##     the crew is down the deck is won (GUN_DECK_FLAG) and saved. The KUD's
##     armoury is not built yet: they take it on their own.
## Planned (the user's design, 2026-12-20):
##  - The Brain: Sevina ambushes both groups there with all her Admins, those
##    who ran off before among them.
##  - The bridge: after the Brain the MC chases Sevina up to it alone, for a
##    fight one on one; at a third of her health she flees in the escape pod.

const FLAGSHIP_MAP := "res://maps/flagship.tmj"
const FLAG_PREFIX := PhoenixWorld.FLAG_PREFIX
const HOOKED_FLAG := "flagship_hooked"
const HANGAR_FLAG := "flagship_hangar_won"
const GUN_DECK_FLAG := "flagship_gun_deck_won"
const ARMOURY_FLAG := "flagship_armoury_won"
## The ways between rooms, an open map: marker -> [the marker it leads to,
## the prompt, where one comes out, from that marker]. The hangar's two
## step-ladders go up to the stairwells of the gun deck and the armoury, and
## the gun deck's far door is the armoury's near door.
const DOORS := {
	"hangar_ladder_gg_at": ["gg_hatch_at", "Climb up to the gun deck", Vector2(0, -16)],
	"hangar_ladder_arm_at": ["arm_hatch_at", "Climb up to the armoury", Vector2(0, -16)],
	"gg_hatch_at": ["hangar_ladder_gg_at", "Climb down to the hangar", Vector2(0, 14)],
	"arm_hatch_at": ["hangar_ladder_arm_at", "Climb down to the hangar", Vector2(0, -14)],
	"gg_exit_at": ["arm_door_at", "Go through to the armoury", Vector2(30, 0)],
	"arm_door_at": ["gg_exit_at", "Go through to the gun deck", Vector2(-30, 0)],
}
const SPLIT_HINT := "Two step-ladders lead up from the hangar: the left one to the gun deck, the right one to the armoury, where the KUD are fighting. Go where you like; a room's doors stay shut until its fight is won."
const ADMIN_ART := "res://assets/art/flagship/admins/%s.png"
## The Admins' sprites and what each shouts as he runs off.
const ADMINS := {
	"admin_gunner": ["gunner", "Out of shot! I'll reload at the Brain!"],
	"admin_samurai": ["samurai", "This is not defeat. It is a withdrawal."],
	"admin_bosun": ["bosun", "Keep your knives close, Lastans. I'll want them back."],
	"admin_shieldmaiden": ["shieldmaiden", "Hold the line at the Brain! Fall back!"],
	"admin_warden": ["warden", "The net will find you again."],
	"admin_fencer": ["fencer", "A draw, Malko. We finish this at the Brain."],
}
## Set when the boarding is over and the story goes back to Phoenix (not yet built).
const DONE_FLAG := "flagship_done"
const AREAS := {"hangar": "FLAGSHIP · HANGAR", "gun_gallery": "FLAGSHIP · GUN DECK", "armoury": "FLAGSHIP · ARMOURY"}
const SOLDIER_ART := "res://assets/art/artichoke/objects/"
## The flagship's crew (GameData "flagship_*") and the art each wears.
const FOE_ART := {
	"flagship_marine": SOLDIER_ART + "republic_soldier_3.png",
	"flagship_lancer": SOLDIER_ART + "republic_soldier_2.png",
	"flagship_rifleman": SOLDIER_ART + "republic_soldier.png",
	"flagship_sergeant": SOLDIER_ART + "republic_guardsman.png",
	"flagship_deckhand": SOLDIER_ART + "republic_battery_soldier_2.png",
}
const RANGED := ["flagship_rifleman"]
## Each fight: its flag, and its waves of [enemy id, marker].
const FIGHTS := {
	"armoury": {"flag": ARMOURY_FLAG, "area": "armoury", "prefix": "arm_", "allies": ["malko", "stipki", "bojko", "dvornik"], "waves": [
		[["flagship_marine", "arm_w1_at"], ["flagship_marine", "arm_w1_at"], ["flagship_lancer", "arm_w2_at"],
			["flagship_lancer", "arm_w2_at"], ["flagship_sergeant", "arm_w1_at"], ["flagship_rifleman", "arm_w2_at"]],
		[["admin_shieldmaiden", "arm_maiden_at"], ["admin_warden", "arm_warden_at"], ["admin_fencer", "arm_fencer_at"],
			["flagship_marine", "arm_w1_at"], ["flagship_lancer", "arm_w2_at"]],
	]},
	"gun_deck": {"flag": GUN_DECK_FLAG, "area": "gun_gallery", "prefix": "gg_", "allies": [], "waves": [
		[["flagship_marine", "gg_w1_at"], ["flagship_marine", "gg_w1_at"], ["flagship_lancer", "gg_w2_at"],
			["flagship_lancer", "gg_w2_at"], ["flagship_rifleman", "gg_w2_at"], ["flagship_deckhand", "gg_w1_at"]],
		[["admin_gunner", "gg_gunner_at"], ["admin_samurai", "gg_samurai_at"], ["admin_bosun", "gg_bosun_at"],
			["flagship_marine", "gg_w2_at"], ["flagship_rifleman", "gg_w1_at"]],
	]},
	"hangar": {"flag": HANGAR_FLAG, "area": "hangar", "prefix": "hangar_", "allies": ["malko", "stipki", "bojko", "dvornik", "breecian_1", "breecian_2", "breecian_3", "breecian_4"], "waves": [
		[["flagship_marine", "hangar_w1_at"], ["flagship_marine", "hangar_w1_at"], ["flagship_lancer", "hangar_w1_at"],
			["flagship_lancer", "hangar_w1_at"], ["flagship_deckhand", "hangar_w1b_at"], ["flagship_deckhand", "hangar_w1b_at"],
			["flagship_deckhand", "hangar_w1b_at"], ["flagship_rifleman", "hangar_w2b_at"], ["flagship_rifleman", "hangar_w2b_at"]],
		[["flagship_sergeant", "hangar_w2_at"], ["flagship_marine", "hangar_w2_at"], ["flagship_marine", "hangar_w2_at"],
			["flagship_lancer", "hangar_w2_at"], ["flagship_lancer", "hangar_w2_at"], ["flagship_marine", "hangar_w2_at"],
			["flagship_rifleman", "hangar_w2b_at"], ["flagship_rifleman", "hangar_w2b_at"], ["flagship_rifleman", "hangar_w2b_at"]],
		[["flagship_sergeant", "hangar_w3_at"], ["flagship_sergeant", "hangar_w1_at"], ["flagship_marine", "hangar_w3_at"],
			["flagship_marine", "hangar_w3_at"], ["flagship_lancer", "hangar_w3_at"], ["flagship_lancer", "hangar_w3_at"],
			["flagship_marine", "hangar_w1_at"], ["flagship_lancer", "hangar_w1_at"], ["flagship_rifleman", "hangar_w3b_at"],
			["flagship_rifleman", "hangar_w3b_at"]],
	]},
}
## The Breecians who board with the party: id -> [name, marker, kind]. "kud"
## kinds are the KUD's own fighters (KudFighter); the rest are plain Enemies
## on team 0 (GameData "flagship_breecian", "flagship_dvornik").
const ALLIES := {
	"malko": ["Malko", "hangar_malko_at", "kud"],
	"stipki": ["Štipki", "hangar_stipki_at", "kud"],
	"bojko": ["Bojko", "hangar_bojko_at", "kud"],
	"dvornik": ["Dvornik", "hangar_dvornik_at", "flagship_dvornik"],
	"breecian_1": ["Breecian Soldier", "hangar_breecian_1_at", "flagship_breecian"],
	"breecian_2": ["Breecian Soldier", "hangar_breecian_2_at", "flagship_breecian"],
	"breecian_3": ["Breecian Soldier", "hangar_breecian_3_at", "flagship_breecian"],
	"breecian_4": ["Breecian Soldier", "hangar_breecian_4_at", "flagship_breecian"],
}
const ALLY_ART := {
	"flagship_dvornik": "res://assets/art/dvornik/dvornik_plain.png",
	"flagship_breecian": "res://assets/art/phoenix/soldier_cossack.png",
}

const HOOK_LINES := [
	["", "The Lasta's hooks bite into the flagship's flank. Metal screams, the hull tears open, and a gangway slams down into the light of a hangar."],
	["Veki", "(On the radio.) Hooks holding! I'll keep her steady. The rest is yours. Don't make me come in after you."],
	["", "Across the hangar a second breach bursts open: Bojko's warship has hooked her too. Breecian soldiers pour through it."],
	["Malko", "Breecia! With me!"],
	["Dvornik", "(In his plain coat, among the Breecians.) Sevina left me on a burning dock. I know this ship: the bridge is at the top, past the guns and the Brain."],
	["Donat", "Dvornik, on our side. Today's full of surprises."],
	["Republic Officer", "Boarders in the hangar! Marines, form up! Push them back into the hole they came from!"],
]
const WAVE_LINES := [
	[],
	[["", "Doors bang open behind the escorts on the left. A sergeant leads his squad out, and riflemen climb onto the crane gantry by the launch bay."],
		["Bojko", "Left side! Štipki, take the gantry."]],
	[["", "The last of the hangar's crew come from the right and from the launch bay at once, two sergeants in front."],
		["Malko", "Last of them! Hold together!"]],
]
const WON_LINES := [
	["", "The last marine drops his rifle and runs for the launch bay. The hangar is quiet but for the hiss of the torn hull."],
	["Malko", "Hangar's ours. Breecia, hold this deck."],
	["Dvornik", "The gun deck is above us. Sevina will have heard the hooks. She'll be waiting on the bridge, and she won't be alone."],
	["Donat", "Then let's not keep her waiting."],
]
## After the hangar: the squad splits.
const SPLIT_LINES := [
	["Malko", "Two ways up from here: the armoury and the gun deck. The KUD takes the armoury."],
	["Bojko", "Dvornik, with us. You know where they keep the good locks."],
	["Malko", "Lastans, the gun deck is yours. Or come up and help us first, if you'd rather. We meet at the Brain."],
	["", "Malko, Štipki, Bojko and Dvornik climb the right-hand ladder to the armoury."],
]
const GUN_DECK_INTRO := [
	["", "The gun deck: five cannons at their ports, the battle flashing outside. Crew turn from the guns as the Lastans climb in."],
	["Donat", "Gunners. They'll have someone better than gunners up here."],
]
const GUN_DECK_WAVE_LINES := [
	[],
	[["", "A bell rings along the deck. Three Admins in navy coats step out between the cannons."],
		["Gunner", "(Hefting a cannonball.) Boarders on my deck? I'll load you myself."],
		["Samurai", "Three of them. One each, then."],
		["Bosun", "(Turning a violet knife in his fingers.) Hackers, two of them. I brought something for hackers."],
		["Opto", "That knife's wrong. Keep away from the purple one!"]],
]
const GUN_DECK_WON_LINES := [
	["", "The last of the gun crew goes down. The three Admins are gone through the far door, towards the heart of the ship."],
	["Donat", "They ran. Admins don't run unless someone tells them to."],
	["Opto", "(On the radio.) Malko says the armoury's theirs. He says the Brain is next, and that it's very quiet."],
	["Donat", "Quiet. Lovely."],
]
## The gun deck won before the KUD have the armoury.
const GUN_DECK_WON_EARLY := [
	["", "The last of the gun crew goes down. The three Admins are gone through the far door, towards the armoury."],
	["Donat", "They ran. Admins don't run unless someone tells them to."],
	["Opto", "(On the radio.) The KUD are still at it in the armoury, through that door. Three Admins in there with them."],
]
const ARMOURY_WAVE_LINES := [
	[],
	[["", "The blast door at the back of the armoury grinds open. The Shieldmaiden, the Net & Trident warden and the Fencing Master step through, a squad behind them."],
		["Malko", "Admins. Finally, someone worth the climb."],
		["Fencing Master", "Malko of the KUD. I've read about you. I expected someone taller."]],
]
const ARMOURY_WON_LINES := [
	["", "The last of the armoury's guard goes down. The three Admins are gone through the blast door at the back."],
	["Malko", "That's the armoury. The Brain is through that door, and their Admins ran straight for it."],
	["Bojko", "All of them, the same way. Someone is calling them in."],
]
const ARMOURY_RADIO := "Malko (on the radio): The armoury is ours. Their Admins ran for the Brain."
const ARMOURY_ADMINS_RADIO := "Malko (on the radio): Three Admins just came into the armoury. We'll hold them."
const LOST_LINES := [
	["", "A rifle butt catches you on the jaw and the hangar spins round you."],
	["Donat", "Up! Get up! If we lose this deck they'll cut the hooks and we'll all be floating home."],
]

var markers: Dictionary = {}
var area_rects: Dictionary = {}
var teams: AmbarTeams
var party: TravelParty
var party_donat: DonatFighter
var party_opto: OptoFighter
## The fight on ("" between fights) and the wave it is on.
var fight := ""
var wave := 0
var foes: Array[Enemy] = []
var allies: Dictionary = {}
## The fight on in another room at the same time (the KUD's armoury), on its
## own: its wave, foes and allies. The MC may go and join it.
var side_fight := ""
var side_wave := 0
var side_foes: Array[Enemy] = []
var side_allies: Dictionary = {}
var _side_ending := false
var _confine_left := 0.0
var _fight_held := false
var _fight_ending := false
var _saved_bodies: Dictionary = {}
## Companions banished in the fight on (FlagshipAdmin's Banishing knife): out until it ends.
var banished: Array[RaidSoldier] = []
var _spawned := 0
## The party's place in Phoenix (at the Lasta's door), kept for saves made aboard.
var _phoenix_position := Vector2.ZERO
var _camera_area := ""

func _ready() -> void:
	add_to_group("game_world")
	_phoenix_position = GameState.player_position
	actors_root = Node2D.new()
	actors_root.name = "Actors"
	add_child(actors_root)
	tiled_loader = TiledLoader.new()
	tiled_loader.name = "TiledWorld"
	add_child(tiled_loader)
	if not tiled_loader.load_map(FLAGSHIP_MAP):
		push_error("Flagship map could not be loaded.")
		return
	move_child(tiled_loader, 0)
	var dark := ColorRect.new()
	dark.name = "Dark"
	dark.color = Color.BLACK
	dark.position = Vector2(-640, -360)
	dark.size = tiled_loader.map_size + Vector2(1280, 720)
	dark.z_index = -20
	add_child(dark)
	move_child(dark, 0)
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FLAGSHIP_MAP))
	for layer: Dictionary in data["layers"]:
		if layer["name"] == "Markers":
			for point: Dictionary in layer["objects"]:
				markers[point["name"]] = Vector2(point["x"], point["y"])
	for id: String in AREAS:
		area_rects[id] = Rect2(marker(id + "_rect_origin"), marker(id + "_rect_end") - marker(id + "_rect_origin"))
	teams = AmbarTeams.new(self)
	add_child(teams)
	process_physics_priority = ArenaTeams.SLOT_START - 50
	_spawn_player(marker("hangar_mc_at"), "res://art/concepts/source/player.png")
	player.respawn_position = marker("hangar_mc_at")
	player.respawn_location_name = "the hangar"
	teams.mc = player
	_sync_party()
	_build_doors()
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
	party_donat.configure("donat", "Donat", "res://assets/art/smokva/donat.png", _walkable(marker("hangar_donat_at")), "sword", 0, self)
	party_donat.max_health = 320
	party_donat.health = 320
	party_donat.armor = 3
	party_donat.speed = 92.0
	party_donat.strike_damage = int(GameData.enemy("donat_duel").get("damage", 28))
	party_donat.apply_ledomat_reward()
	party_donat.strike_cooldown = 1.1
	actors_root.add_child(party_donat)
	party_donat._refresh_health_bar()
	party_donat.set_talk(func() -> void: _tell("Donat", "Keep your head down and your sword up. Sevina's somewhere above us."))
	party.add_companion(party_donat)
	party_opto = OptoFighter.create(self, _walkable(marker("hangar_opto_at")), 1)
	actors_root.add_child(party_opto)
	party_opto._refresh_health_bar()
	party_opto.set_talk(func() -> void: _tell("Opto", "I'll keep the shield up. You keep them off it."))
	party_opto.add_to_group("opto")
	party_opto.return_point = marker("hangar_mc_at")
	party.add_companion(party_opto)
	GameState.apply_companion_health("donat", party_donat)
	party.select(0)
	party.player_order = "follow"

func _companions() -> Array[RaidSoldier]:
	var out: Array[RaidSoldier] = []
	for companion in [party_donat, party_opto]:
		if is_instance_valid(companion):
			out.append(companion)
	return out

## Puts the party where a room's fight starts (`prefix` + mc_at, donat_at,
## opto_at), on its feet.
func _place_party(prefix: String = "hangar_", with_mc: bool = true) -> void:
	if with_mc:
		party.select(0)
		move_player(_walkable(marker(prefix + "mc_at")))
	for pair: Array in [[party_donat, prefix + "donat_at"], [party_opto, prefix + "opto_at"]]:
		var companion := pair[0] as RaidSoldier
		if is_instance_valid(companion):
			companion.revive(companion.max_health)
			companion.place(_walkable(marker(String(pair[1]))))
			companion.set_order("follow")

func _camera_on(body: Node2D) -> void:
	if _camera == null or not is_instance_valid(body) or _camera.get_parent() == body:
		return
	_camera.reparent(body)
	_camera.position = Vector2(0, -24)
	_camera.make_current()
	refresh_camera()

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

# ---------- places, camera, saves ----------


func move_player(to: Vector2) -> void:
	if party != null:
		party.move_all(to)
	else:
		player.global_position = to
		player.velocity = Vector2.ZERO
	refresh_camera()

## Which room `at` is in (the controlled body by default), or "".
func area(at: Vector2 = Vector2.INF) -> String:
	var spot := controlled_actor().global_position if at == Vector2.INF and player != null else at
	for id: String in area_rects:
		if (area_rects[id] as Rect2).grow(32.0).has_point(spot):
			return id
	return ""

func refresh_camera() -> void:
	if _camera == null:
		return
	var id := area()
	var rect: Rect2 = area_rects.get(id, area_rects.get("hangar", Rect2()))
	var view := get_viewport_rect().size / _camera.zoom
	var grow := Vector2(maxf(0.0, view.x - rect.size.x), maxf(0.0, view.y - rect.size.y)) / 2.0
	_camera.limit_left = int(rect.position.x - grow.x)
	_camera.limit_right = int(rect.end.x + grow.x)
	_camera.limit_top = int(rect.position.y - grow.y)
	_camera.limit_bottom = int(rect.end.y + grow.y)
	_camera.reset_smoothing()

func location_title() -> String:
	return String(AREAS.get(area(), "SEVINA'S FLAGSHIP"))

func story_status_text() -> String:
	if fight == "hangar":
		return "Boarding Sevina's flagship. Clear the hangar with the Breecians: wave %d of %d." % [wave + 1, (FIGHTS["hangar"]["waves"] as Array).size()]
	if fight == "gun_deck" and side_fight == "":
		return story_deck_text()
	if side_fight == "armoury" and area() == "armoury":
		return "Fighting beside the KUD in the armoury (wave %d of %d). Its doors open once it is won." % [side_wave + 1, (FIGHTS["armoury"]["waves"] as Array).size()]
	if side_fight == "armoury":
		if fight == "gun_deck":
			return story_deck_text() + " The KUD are fighting in the armoury next door (wave %d of %d)." % [side_wave + 1, (FIGHTS["armoury"]["waves"] as Array).size()]
		return "The KUD are fighting in the armoury (wave %d of %d). Go and help them, or leave it to them. %s" % [side_wave + 1, (FIGHTS["armoury"]["waves"] as Array).size(), "" if has_flag(GUN_DECK_FLAG) else "The gun deck is up the left ladder in the hangar."]
	if has_flag(GUN_DECK_FLAG) and not has_flag(ARMOURY_FLAG):
		return "The gun deck is clear. The KUD's armoury is through the far door."
	if has_flag(ARMOURY_FLAG) and not has_flag(GUN_DECK_FLAG) and has_flag(HANGAR_FLAG):
		return "The armoury is won. The gun deck is still the Republic's: through the armoury's left door, or up the left ladder in the hangar."
	if has_flag(GUN_DECK_FLAG) and has_flag(ARMOURY_FLAG):
		return "The gun deck is clear and the KUD have the armoury. The Brain is next; it is not built yet."
	if has_flag(HANGAR_FLAG):
		return "The hangar is taken. " + SPLIT_HINT
	return "Boarding Sevina's flagship."

func story_deck_text() -> String:
	return "The gun deck, the Lastans alone. Watch the Gunner's red rings, and keep Donat and Opto away from the Bosun's violet knife." if wave > 0 else "The gun deck, the Lastans alone. Clear the gun crew."

## Saves made aboard keep the party's place in Phoenix; the flags say where the boarding is.
func capture_player_position() -> void:
	GameState.player_position = _phoenix_position
	for id: String in GameState.COMPANIONS:
		GameState.capture_companion_health(id)

## A knockout in a fight never reloads: the fight starts again from its wave.
func fight_blocks_reload() -> bool:
	return fight != "" or side_fight != ""

func apply_loaded_state() -> void:
	_end_side()
	_end_fight()
	_place_party()
	# Main cancels any scene after this call when it leaves the old world, so
	# the opening waits until the switch is over.
	_open.call_deferred()

func _open() -> void:
	if not has_flag(HANGAR_FLAG):
		_hold_party(true)
		_scene(_lines(HOOK_LINES), func() -> void:
			_hold_party(false)
			start_fight("hangar"))
		return
	# A load between the rooms: the party in the hangar, the KUD at it if
	# the armoury is not won; the gun deck starts when they go up to it.
	if has_flag(GUN_DECK_FLAG):
		_place_party("gg_")
	if not has_flag(ARMOURY_FLAG) and markers.has("arm_door_at"):
		start_side("armoury")
	_refresh_status()
	GameState.notify(story_status_text())

## Keeps the party still while a scene plays before any fight has begun.
func _hold_party(on: bool) -> void:
	for companion in _companions():
		companion.set_physics_process(not on)
		companion.velocity = Vector2.ZERO

# ---------- fights ----------


func start_fight(id: String) -> void:
	if not FIGHTS.has(id) or party == null or has_flag(String(FIGHTS[id]["flag"])):
		return
	var again := fight == id
	_end_fight(false)
	fight = id
	if not again:
		wave = 0
	_fight_ending = false
	GameState.restore_health()
	teams.mc = player
	teams.mc_beaten = false
	_join_team(player)
	for companion in _companions():
		companion.revive(companion.max_health)
		_join_team(companion)
		companion.set_order("attack")
	var info: Dictionary = FIGHTS[id]
	if again:
		_place_party(String(info["prefix"]))
		for companion in _companions():
			companion.set_order("attack")
	allies = _spawn_allies(info["allies"], String(info["prefix"]))
	foes = _spawn_foes(id, wave)
	_hold_fight(true)
	var lines := [_line("", "Back on your feet. The fight goes on.")] if again else [_line("", "Wave %d. The marines come on." % (wave + 1))]
	if not again and wave > 0 and wave < _wave_lines(id).size():
		lines = _lines(_wave_lines(id)[wave])
	_scene(lines, func() -> void:
		_hold_fight(false)
		_refresh_status())

## The Breecians who fight beside the party, on team 0, each at `prefix` + id +
## "_at". Their kills help, but only the fight's own foes decide a wave.
func _spawn_allies(ids: Array, prefix: String) -> Dictionary:
	if ids.has("malko"):
		KudFighter.reset_shared()
	var out := {}
	for id: String in ids:
		var entry: Array = ALLIES[id]
		var at := _walkable(marker(prefix + id + "_at"))
		var ally: Enemy
		match id:
			"malko":
				ally = KudMalko.create(at)
			"stipki":
				ally = KudStipki.create(at)
			"bojko":
				ally = KudBojko.create(at)
			_:
				_spawned += 1
				ally = Enemy.new()
				ally.configure(String(entry[2]), String(ALLY_ART[entry[2]]), at, "story_flagship_ally_%s_%d" % [id, _spawned])
				ally.relentless = true
		ally.name = "Ally_" + id
		teams.register(ally, 0, false, String(entry[0]), id)
		actors_root.add_child(ally)
		out[id] = ally
	return out

## The foes of fight `id`'s wave `at_wave`, on team 1.
func _spawn_foes(id: String, at_wave: int) -> Array[Enemy]:
	var out: Array[Enemy] = []
	var waves: Array = FIGHTS[id]["waves"]
	var from_spot: Dictionary = {}
	for pair: Array in waves[at_wave]:
		var spot := String(pair[1])
		var count := int(from_spot.get(spot, 0))
		from_spot[spot] = count + 1
		var at := _walkable(marker(spot) + Vector2(-24 + 16 * (count % 4), -8 + 14 * (count / 4)))
		var foe := _make_foe(String(pair[0]), at, id)
		teams.register(foe, 1, true, String(foe.definition.get("name", foe.enemy_id)), foe.enemy_id)
		actors_root.add_child(foe)
		out.append(foe)
	_refresh_status()
	return out

func _make_foe(enemy_id: String, at: Vector2, id: String) -> Enemy:
	_spawned += 1
	if ADMINS.has(enemy_id):
		var admin := FlagshipAdmin.new()
		admin.configure(enemy_id, ADMIN_ART % ADMINS[enemy_id][0], at, "story_flagship_%s_%d" % [enemy_id, _spawned])
		admin.escape_line = String(ADMINS[enemy_id][1])
		admin.exit_point = _walkable(marker(String(FIGHTS[id]["prefix"]) + "exit_at"))
		return admin
	var foe := Enemy.new()
	foe.configure(enemy_id, String(FOE_ART[enemy_id]), at, "story_flagship_%s_%d" % [enemy_id, _spawned])
	foe.relentless = true
	if enemy_id in RANGED:
		foe.hold_ground = true
	return foe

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
		if node is Projectile or node is OptoFighter.OptoShield:
			nodes.append(node)
	for node in nodes:
		if is_instance_valid(node):
			node.set_physics_process(not on)
			if node is CharacterBody2D:
				(node as CharacterBody2D).velocity = Vector2.ZERO

## The Banishing knife landed on a hacker of the party: out of the rest of this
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

## Takes both teams' fighters off the map (the allies come back with the next
## try), puts the party's bodies back as they were; `all` also forgets the
## fight and its wave.
func _end_fight(all: bool = true) -> void:
	if side_fight != "":
		# The other room's fight goes on: only this one's people leave.
		for node in foes + allies.values():
			if is_instance_valid(node):
				node.queue_free()
		foes.clear()
		allies.clear()
		_unbanish()
		_fight_held = false
		_fight_ending = false
		if all:
			fight = ""
			wave = 0
		return
	for node in actors_root.get_children():
		if node is Enemy or node is Projectile or node is OptoFighter.OptoShield or node is SlashArc or node.is_in_group(FlagshipAdmin.FX_GROUP):
			node.queue_free()
	foes.clear()
	allies.clear()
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
	if all:
		fight = ""
		wave = 0

## Team 1 beaten: the next wave, or the fight is won.
func _check_wave() -> void:
	if fight == "" or _fight_held or _fight_ending:
		return
	teams._drop_freed()
	if _standing(foes) > 0:
		return
	var waves: Array = FIGHTS[fight]["waves"]
	if wave + 1 < waves.size():
		wave += 1
		for foe in foes:
			if is_instance_valid(foe):
				foe.queue_free()
		foes = _spawn_foes(fight, wave)
		_hold_fight(true)
		_scene(_lines(_wave_lines(fight)[wave]), func() -> void:
			_hold_fight(false)
			_refresh_status())
		return
	_fight_ending = true
	_fight_won.call_deferred(fight)

func _fight_won(id: String) -> void:
	set_flag(String(FIGHTS[id]["flag"]))
	_hold_fight(true)
	capture_player_position()
	GameState.save_game(false)
	if id == "hangar":
		_scene(_lines(WON_LINES + SPLIT_LINES), func() -> void:
			_end_fight()
			_split())
		return
	_scene(_lines(GUN_DECK_WON_LINES if has_flag(ARMOURY_FLAG) else GUN_DECK_WON_EARLY), func() -> void:
		_end_fight()
		_refresh_status()
		GameState.notify(story_status_text()))

func _wave_lines(id: String) -> Array:
	return GUN_DECK_WAVE_LINES if id == "gun_deck" else WAVE_LINES

## After the hangar: the KUD go to the armoury and fight it; the Lastans may
## go up either ladder.
func _split() -> void:
	if not has_flag(ARMOURY_FLAG) and markers.has("arm_door_at"):
		start_side("armoury")
	_refresh_status()
	GameState.notify(SPLIT_HINT)

## Onto the gun deck for its fight: the scene, then the crew.
func _to_gun_deck() -> void:
	player.respawn_position = marker("gg_mc_at")
	player.respawn_location_name = "the gun deck"
	_hold_party(true)
	_scene(_lines(GUN_DECK_INTRO), func() -> void:
		_hold_party(false)
		start_fight("gun_deck"))

func _on_health_changed(health: int, max_health: int) -> void:
	if health > 0:
		return
	# Down in the KUD's room: they never leave anyone on the floor.
	if side_fight != "" and area() == String(FIGHTS[side_fight]["area"]):
		GameState.health = maxi(1, max_health / 2)
		GameState.health_changed.emit.call_deferred(GameState.health, max_health)
		GameState.notify("Malko hauls you up by the collar: \"On your feet, Lastan. The KUD leaves nobody on the floor.\"")
		return
	if fight == "" or _fight_ending:
		return
	GameState.health = 1
	GameState.health_changed.emit.call_deferred(1, max_health)
	_fight_ending = true
	_fight_lost.call_deferred()

func _fight_lost() -> void:
	var id := fight
	if id == "":
		return
	_hold_fight(true)
	_scene(_lines(LOST_LINES), func() -> void: start_fight(id))

# ---------- the side fight (the KUD's armoury) ----------


## Starts the fight in another room that goes on at the same time as the
## party's own: its allies fight it alone unless the MC comes.
func start_side(id: String) -> void:
	if not FIGHTS.has(id) or has_flag(String(FIGHTS[id]["flag"])) or side_fight == id:
		return
	side_fight = id
	side_wave = 0
	_side_ending = false
	teams.mc = player
	_join_team(player)
	for companion in _companions():
		_join_team(companion)
	var info: Dictionary = FIGHTS[id]
	side_allies = _spawn_allies(info["allies"], String(info["prefix"]))
	side_foes = _spawn_foes(id, 0)
	_refresh_status()

func _check_side() -> void:
	if side_fight == "" or _fight_held or _side_ending:
		return
	if _standing(side_foes) > 0:
		return
	var info: Dictionary = FIGHTS[side_fight]
	var waves: Array = info["waves"]
	if side_wave + 1 < waves.size():
		side_wave += 1
		for foe in side_foes:
			if is_instance_valid(foe):
				foe.queue_free()
		side_foes = _spawn_foes(side_fight, side_wave)
		if area() == String(info["area"]):
			_hold_fight(true)
			_scene(_lines(ARMOURY_WAVE_LINES[side_wave]), func() -> void:
				_hold_fight(false)
				_refresh_status())
		else:
			GameState.notify(ARMOURY_ADMINS_RADIO)
		return
	_side_ending = true
	_side_won.call_deferred()

func _side_won() -> void:
	var id := side_fight
	if id == "":
		return
	set_flag(String(FIGHTS[id]["flag"]))
	capture_player_position()
	GameState.save_game(false)
	var here := area() == String(FIGHTS[id]["area"])
	_end_side()
	if fight == "":
		_end_fight()
	if here:
		_scene(_lines(ARMOURY_WON_LINES), func() -> void:
			_refresh_status()
			GameState.notify(story_status_text()))
	else:
		GameState.notify(ARMOURY_RADIO)
	_refresh_status()

## The side fight's people leave the map.
func _end_side() -> void:
	for node in side_foes + side_allies.values():
		if is_instance_valid(node):
			node.queue_free()
	side_foes.clear()
	side_allies.clear()
	side_fight = ""
	side_wave = 0
	_side_ending = false

func _standing(list: Array) -> int:
	var count := 0
	for f in list:
		# Freed foes stay in the list; check before treating one as an Enemy.
		if is_instance_valid(f) and not (f as Node).is_queued_for_deletion() and (f as Enemy).health > 0:
			count += 1
	return count

## Each fight stays in its own room: a fighter goes for the nearest of the
## other side in its room, and with nobody there it holds its ground.
func _confine() -> void:
	for id: String in [fight, side_fight]:
		if id == "":
			continue
		var room := String(FIGHTS[id]["area"])
		var ours: Array = [player] + _companions() + allies.values() + side_allies.values()
		var here: Array = []
		for n in ours:
			if is_instance_valid(n) and (n as Node2D).visible and n.get("down") != true and (not n is Enemy or (n as Enemy).health > 0) and area((n as Node2D).global_position) == room:
				here.append(n)
		ours = here
		var theirs: Array = []
		for f in (foes if id == fight else side_foes):
			if is_instance_valid(f) and (f as Enemy).health > 0 and not (f is SokolEnemy and (f as SokolEnemy).has_escaped):
				theirs.append(f)
		for foe: Enemy in theirs:
			_aim_at(foe, _nearest(foe, ours))
		for ally in (allies if id == fight else side_allies).values():
			if is_instance_valid(ally):
				_aim_at(ally, _nearest(ally, theirs))

func _aim_at(fighter: Enemy, target: Node2D) -> void:
	if target == null:
		if fighter.guard_radius != 1.0:
			fighter.guard_radius = 1.0
			fighter.spawn_position = fighter.global_position
		fighter.focus_target = null
		return
	fighter.guard_radius = 0.0
	fighter.focus_target = target

func _nearest(from: Node2D, among: Array) -> Node2D:
	var best: Node2D = null
	var best_distance := INF
	for node: Node2D in among:
		var distance := from.global_position.distance_to(node.global_position)
		if distance < best_distance:
			best = node
			best_distance = distance
	return best

# ---------- doors ----------


## A door between rooms (E). The gun deck must be won before its far door
## opens (the user's call): the party fights its own room first, then may go
## and help the KUD, whose armoury fight has gone on all along.
class Door extends Node2D:
	var title := ""
	var action: Callable

	func _init(id: String, prompt: String, at: Vector2, on_use: Callable) -> void:
		name = id
		title = prompt
		action = on_use
		position = at

	func _ready() -> void:
		add_to_group("interactable")

	func get_interaction_text() -> String:
		return title

	func get_interaction_position() -> Vector2:
		return global_position

	func interact(_actor: Node) -> void:
		if action.is_valid():
			action.call()

func _build_doors() -> void:
	for id: String in DOORS:
		var entry: Array = DOORS[id]
		if markers.has(id) and markers.has(String(entry[0])):
			actors_root.add_child(Door.new("Door_" + id, String(entry[1]), marker(id), go_through.bind(id)))

## True while the room the party is in has its fight on: its doors stay shut.
func room_fight_on() -> bool:
	var room := area()
	return (fight != "" and room == String(FIGHTS[fight]["area"])) or (side_fight != "" and room == String(FIGHTS[side_fight]["area"]))

func go_through(id: String) -> void:
	if room_fight_on():
		GameState.notify("Not while this room's fight is on. Finish it first.")
		return
	var entry: Array = DOORS[id]
	move_player(_walkable(marker(String(entry[0])) + (entry[2] as Vector2)))
	_refresh_status()
	var room := area()
	# Onto the gun deck: its fight starts. Into the armoury: Donat and Opto join the KUD.
	if room == "gun_gallery" and fight == "" and not has_flag(GUN_DECK_FLAG):
		_to_gun_deck()
	elif room == String(FIGHTS["armoury"]["area"]) and side_fight == "armoury":
		for companion in _companions():
			_join_team(companion)
			companion.set_order("attack")

## The warden's net holds whom it lands on.
func movement_factor(_at: Vector2, mover: Node = null) -> float:
	return 0.0 if FlagshipAdmin.netted(mover) else 1.0

## During a fight a fighter never picks someone of its own team.
func nearest_hostile(origin: Vector2, radius: float) -> Enemy:
	var nearest: Enemy
	var best := radius
	for node in get_tree().get_nodes_in_group("damageable"):
		if not node is Enemy or not node.visible or node.is_queued_for_deletion():
			continue
		if (fight != "" or side_fight != "") and teams.team_of(node) == 0:
			continue
		if area((node as Node2D).global_position) != area(origin):
			continue
		var distance := origin.distance_to((node as Node2D).global_position)
		if distance < best:
			nearest = node
			best = distance
	return nearest

func _physics_process(delta: float) -> void:
	if player != null and not get_tree().paused:
		_check_wave()
		_check_side()
		_confine_left -= delta
		if _confine_left <= 0.0 and not _fight_held:
			_confine_left = 0.2
			_confine()
	if fight != "" or side_fight != "":
		teams.step_shields(delta)
	if _camera != null and player != null:
		var id := area()
		if id != _camera_area:
			_camera_area = id
			refresh_camera()
			_refresh_status()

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
		_:
			for id: String in ALLIES:
				for group: Dictionary in [allies, side_allies]:
					if ALLIES[id][0] == speaker and group.has(id) and is_instance_valid(group[id]):
						focus = group[id]
			for foe in foes + side_foes:
				if is_instance_valid(foe) and String(foe.definition.get("name", "")) == speaker:
					focus = foe
	return {"speaker": speaker, "text": text, "focus": focus}

func _lines(pairs: Array) -> Array:
	return pairs.map(func(pair: Array) -> Dictionary: return _line(pair[0], pair[1]))

func _scene(lines: Array, finished: Callable = Callable()) -> void:
	var ui := _ui()
	if ui != null:
		ui.play_scene(lines, finished)
	else:
		for line: Dictionary in lines:
			GameState.notify(String(line["text"]))
		if finished.is_valid():
			finished.call()

func _tell(speaker: String, text: String) -> void:
	_scene([_line(speaker, text)])
