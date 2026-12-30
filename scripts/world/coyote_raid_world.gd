class_name CoyoteRaidWorld
extends GameWorld

## The Dust Coyotes' raid on the Lasta, on the way home from Breecia through
## Republic space (docs/story/after_the_flagship.md, beat 2 of the journey).
## The journey's own start is not built yet: a Phoenix save with
## FLAG_PREFIX + JOURNEY_FLAG and without DONE_FLAG opens here
## (Main.world_area), and tools/godot/play_coyotes.tscn sets that flag on the
## save it loads. Like FlagshipWorld, GameState.current_planet stays "phoenix"
## and saves keep the party's place there (capture_player_position).
##
## The map is maps/coyote_raid.tmj (tools/build_coyote_raid_world.py): the
## Lasta's top deck in flight with the Coyotes' skiffs roped alongside.
##
## 1. The ship battle (CoyotesBattle): the Coyotes ride the Lasta down on
##    skiffs. It always ends with them boarding; how many plain riders got
##    across is kept in the flag RIDERS_FLAG + count, with BOARDED_FLAG, and
##    saved, so a load goes straight to the deck.
## 2. The deck fight: the MC, Donat and Opto against Sundown, Lasso, Dolly and
##    Deadeye (DustCoyote) and every rider who got aboard (an Enemy with a
##    sabre). Veki watches from the hatch. Sundown yields at a fifth of his
##    health instead of going down; the fight is won when he has yielded and
##    the rest are down. A knockout starts the deck fight again.
## 3. Won: Sundown lets slip why they came (BugBeard wants Donat, and has put
##    the word out across the Republic), and Donat tells who BugBeard is
##    (WON_LINES). DONE_FLAG, saved. The Coyotes' skiffs ride off (MOORED:
##    placed by this script, not drawn into the map, so they can go), and the
##    Lasta, damaged, puts down on the rock (rock_requested: KrizmaniRockWorld).
##
## The fight is in the Ambar style, as on the flagship: the party is team 0 and
## the Coyotes team 1 (AmbarTeams).

const MAP := "res://maps/coyote_raid.tmj"
const FLAG_PREFIX := PhoenixWorld.FLAG_PREFIX
const JOURNEY_FLAG := "journey_started"
const BOARDED_FLAG := "coyotes_boarded"
const RIDERS_FLAG := "coyotes_riders_"
const DONE_FLAG := "coyotes_done"
const ART := "res://assets/art/coyotes/%s.png"
const VEKI_ART := "res://assets/art/iskra/npcs/veki.png"
const NAMED := ["sundown", "lasso", "dolly", "deadeye"]
const SKIFF_ART := "res://assets/art/ship_battle/coyote_skiff_%s.png"
const ROPE := Color("d6ba78")
## The skiffs roped alongside: [kind, top-left in the deck area's pixels, the rail's y].
const MOORED := [["sundown", Vector2(380, 84), 108], ["lasso", Vector2(300, 82), 108], ["rider", Vector2(196, 84), 108],
	["dolly", Vector2(360, 342), 336], ["deadeye", Vector2(270, 344), 336], ["rider", Vector2(160, 342), 336]]
const SKIFFS_LEAVE_SECONDS := 1.6

## The Coyotes are beaten and gone: the Lasta puts down on the rock (Main opens KrizmaniRockWorld).
signal rock_requested

const BOARD_LINES := [
	["", "Grapples bite into the Lasta's rails. Skiffs bump along her hull, and figures in dusters swing over the rail one after another."],
	["Sundown", "Afternoon. Nobody move and nobody gets hurt. Well. Somebody gets hurt. Him."],
	["Donat", "Sundown. You've come a long way to rob a ship with nothing on it."],
	["Sundown", "Oh, there's something on it. You. Somebody wants you very badly, and he pays in a currency I like."],
	["Lasso", "Boss, can I rope the little one? He looks like he'd spin."],
	["Opto", "I'm not little. I'm compact."],
	["Dolly", "Can I blow something up yet?"],
	["Sundown", "Coyotes! The deserter alive. Everyone else, however they come."],
]
const BOARD_HINT := "Sundown fans six bolts, then stands open while his wands recharge. Step out of Lasso's rope ring, away from Dolly's burning fuse, and off Deadeye's red line once it holds still."
const WON_LINES := [
	["", "Sundown's wands clatter onto the planks. He sits down on a coil of rope and puts his hands up."],
	["Sundown", "Fine. Fine! You win. Don't sink my skiff, I only just stole it."],
	["You", "Who sent you?"],
	["Sundown", "Nobody sends the Coyotes. We heard, that's all. Everybody's heard."],
	["Sundown", "BugBeard has put the word out across the whole Republic: whoever brings him his deserter gets a place on his ship. (He nods at Donat.) That's you, sunshine."],
	["Sundown", "Half the crews this side of the Republic are out looking for a little white ship. We just found you first."],
	["", "Donat has gone very still."],
	["Opto", "Who's BugBeard?"],
	["Donat", "The Third Hacker Lord. The worst of us. Julius ran a business. BugBeard doesn't run anything. He raids, he takes what he likes, he kills whoever is standing there, and he never loses a minute's sleep over any of it."],
	["Donat", "He isn't afraid of the Republic. The Republic is the one with the problem. The last Istrator they sent to bring him in was found on a rock with his head where his stomach should be."],
	["Opto", "Where his stomach... how do you even..."],
	["Donat", "Don't picture it."],
	["You", "And you flew with him."],
	["Donat", "I left. Nobody leaves BugBeard. (He looks out past the rail, at the dark.) So now he's coming to tell me so himself."],
	["Sundown", "Nothing personal, deserter. Just business. And if we found you, somebody worse will."],
	["Veki", "(From the hatch.) Nobody's finding anybody until I patch her. She's leaking air in three places and the port engine's coughing. I'm putting her down on the first rock I see."],
	["", "The Coyotes climb back over the rail to their skiffs. Sundown goes last, and tips his hat to Donat."],
	["Sundown", "If BugBeard gets to you first, it was nice knowing you."],
]
const LOST_LINES := [
	["", "You go down flat on the planks. Veki hauls you up by the collar."],
	["Veki", "Up! It's my deck and I want them off it!"],
]

var markers: Dictionary = {}
var area_rect := Rect2()
var teams: AmbarTeams
var party: TravelParty
var party_donat: DonatFighter
var party_opto: OptoFighter
var fight := ""
var foes: Array[Enemy] = []
var sundown: DustCoyote
var veki_figure: Sprite2D
var battle: CoyotesBattle
## The skiffs alongside, each with its two ropes, until they ride off.
var skiffs: Array[Node2D] = []
## A bot that plays the MC (ArenaMcAi), for simulations; null in play.
var bot: ArenaMcAi

var _fight_held := false
var _fight_ending := false
var _saved_bodies: Dictionary = {}
var _phoenix_position := Vector2.ZERO
var _spawned := 0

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
		push_error("Coyote raid map could not be loaded.")
		return
	move_child(tiled_loader, 0)
	var dark := ColorRect.new()
	dark.name = "Dark"
	dark.color = Color("110f26")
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
	area_rect = Rect2(marker("deck_rect_origin"), marker("deck_rect_end") - marker("deck_rect_origin"))
	teams = AmbarTeams.new(self)
	add_child(teams)
	process_physics_priority = ArenaTeams.SLOT_START - 50
	_spawn_player(marker("deck_mc_at"), "res://art/concepts/source/player.png")
	player.respawn_position = marker("deck_mc_at")
	player.respawn_location_name = "the Lasta's deck"
	teams.mc = player
	_sync_party()
	veki_figure = Sprite2D.new()
	veki_figure.texture = load(VEKI_ART)
	veki_figure.offset = Vector2(0, -veki_figure.texture.get_height() / 2.0)
	veki_figure.position = marker("deck_veki_at")
	veki_figure.z_index = 100 + int(veki_figure.position.y)
	actors_root.add_child(veki_figure)
	_moor_skiffs()
	GameState.health_changed.connect(_on_health_changed)
	# Main calls apply_loaded_state.

## The skiffs roped to her rails, unless the Coyotes have gone.
func _moor_skiffs() -> void:
	if has_flag(DONE_FLAG):
		return
	var origin := marker("deck_rect_origin")
	for entry: Array in MOORED:
		var holder := Node2D.new()
		holder.name = "Skiff_" + String(entry[0])
		var at: Vector2 = origin + (entry[1] as Vector2)
		var sprite := Sprite2D.new()
		sprite.texture = load(SKIFF_ART % String(entry[0]))
		sprite.centered = false
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		holder.add_child(sprite)
		var rail := origin.y + float(entry[2]) - at.y
		for pair: Array in [[Vector2(10, 9), Vector2(4, rail)], [Vector2(24, 9), Vector2(30, rail)]]:
			var rope := Line2D.new()
			rope.name = "Rope"
			rope.width = 1.0
			rope.default_color = ROPE
			rope.points = PackedVector2Array([pair[0], pair[1]])
			holder.add_child(rope)
		holder.position = at
		holder.z_index = 100 + int(at.y + sprite.texture.get_height())
		actors_root.add_child(holder)
		skiffs.append(holder)

## The Coyotes cast off: the ropes drop and the skiffs ride away from the rails and fade.
func skiffs_leave() -> void:
	var middle := area_rect.get_center().y
	for skiff in skiffs:
		if not is_instance_valid(skiff):
			continue
		for rope in skiff.get_children():
			if rope is Line2D:
				rope.queue_free()
		var away := Vector2(-140, -90 if skiff.position.y < middle else 90)
		var tween := skiff.create_tween().set_parallel()
		tween.tween_property(skiff, "position", skiff.position + away, SKIFFS_LEAVE_SECONDS).set_ease(Tween.EASE_IN)
		tween.tween_property(skiff, "modulate:a", 0.0, SKIFFS_LEAVE_SECONDS)
		tween.chain().tween_callback(skiff.queue_free)
	skiffs.clear()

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

## How many plain riders got aboard in the ship battle (from the flags).
func boarded_riders() -> int:
	for count in range(CoyotesBattle.RIDERS, -1, -1):
		if has_flag(RIDERS_FLAG + str(count)):
			return count
	return 0

# ---------- the party ----------

func _sync_party() -> void:
	if party != null:
		return
	party = TravelParty.new(self)
	add_child(party)
	party_donat = DonatFighter.new()
	party_donat.name = "PartyDonat"
	party_donat.configure("donat", "Donat", "res://assets/art/smokva/donat.png", _walkable(marker("deck_donat_at")), "sword", 0, self)
	party_donat.max_health = 320
	party_donat.health = 320
	party_donat.armor = 3
	party_donat.speed = 92.0
	party_donat.strike_damage = int(GameData.enemy("donat_duel").get("damage", 28))
	party_donat.apply_ledomat_reward()
	party_donat.strike_cooldown = 1.1
	actors_root.add_child(party_donat)
	party_donat._refresh_health_bar()
	party_donat.set_talk(func() -> void: _tell("Donat", "Coyotes. They don't kill for fun. They kill for money, which is worse, because it's reliable."))
	party.add_companion(party_donat)
	party_opto = OptoFighter.create(self, _walkable(marker("deck_opto_at")), 1)
	actors_root.add_child(party_opto)
	party_opto._refresh_health_bar()
	party_opto.set_talk(func() -> void: _tell("Opto", "I'll keep the shield up. Arrows and bolts stop at it."))
	party_opto.add_to_group("opto")
	party_opto.return_point = marker("deck_mc_at")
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

func _place_party() -> void:
	party.select(0)
	move_player(_walkable(marker("deck_mc_at")))
	for pair: Array in [[party_donat, "deck_donat_at"], [party_opto, "deck_opto_at"]]:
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
	return "THE LASTA · TOP DECK"

func story_status_text() -> String:
	if fight == "deck":
		return "The Dust Coyotes are on the deck (%d left). %s" % [_standing(), BOARD_HINT]
	if has_flag(DONE_FLAG):
		return "The Coyotes are beaten, and BugBeard is hunting Donat. The Lasta is damaged: Veki is putting her down on the first rock she sees."
	if has_flag(BOARDED_FLAG):
		return "The Dust Coyotes boarded the Lasta. Throw them off her deck."
	return "Flying home through Republic space. Riders are coming up on both sides."

## Saves made aboard keep the party's place in Phoenix; the flags say where the journey is.
func capture_player_position() -> void:
	GameState.player_position = _phoenix_position
	for id: String in GameState.COMPANIONS:
		GameState.capture_companion_health(id)

## A knockout on the deck never reloads: the fight starts again.
func fight_blocks_reload() -> bool:
	return fight != ""

func apply_loaded_state() -> void:
	_end_fight()
	_place_party()
	# Main cancels any scene after this call when it switches worlds.
	_open.call_deferred()

func _open() -> void:
	if has_flag(DONE_FLAG):
		_refresh_status()
		rock_requested.emit()
		return
	if not has_flag(BOARDED_FLAG):
		open_battle()
		return
	start_fight(true)

# ---------- the ship battle ----------

func open_battle() -> CoyotesBattle:
	battle = CoyotesBattle.new()
	open_ship_battle("coyote_skiff_sundown", CoyotesBattle.LINES, CoyotesBattle.CREW, _battle_finished, "lasta", battle)
	return battle

func _battle_finished(_result: String) -> void:
	var riders := battle.boarded_riders if is_instance_valid(battle) else CoyotesBattle.RIDERS
	battle = null
	set_flag(BOARDED_FLAG)
	set_flag(RIDERS_FLAG + str(riders))
	capture_player_position()
	GameState.save_game(false)
	start_fight(true)

# ---------- the deck fight ----------

func start_fight(first: bool = false) -> void:
	if party == null or has_flag(DONE_FLAG):
		return
	_end_fight()
	fight = "deck"
	_fight_ending = false
	_place_party()
	teams.mc = player
	teams.mc_beaten = false
	_join_team(player)
	for companion in _companions():
		companion.revive(companion.max_health)
		_join_team(companion)
		companion.set_order("attack")
	foes = _spawn_foes()
	_hold_fight(true)
	var lines: Array = _lines(BOARD_LINES) if first else _lines(LOST_LINES)
	_scene(lines, func() -> void:
		_hold_fight(false)
		_refresh_status()
		if first:
			GameState.notify(BOARD_HINT))

func _spawn_foes() -> Array[Enemy]:
	var out: Array[Enemy] = []
	for kind: String in NAMED:
		_spawned += 1
		var coyote := DustCoyote.new()
		coyote.configure("coyote_" + kind, ART % kind, _walkable(marker("deck_%s_at" % kind)), "story_coyote_%s_%d" % [kind, _spawned])
		if kind == "sundown":
			sundown = coyote
			coyote.yielded.connect(_on_sundown_yielded)
		out.append(coyote)
	for i in boarded_riders():
		_spawned += 1
		var rider := Enemy.new()
		rider.configure("coyote_rider", ART % "rider", _walkable(marker("deck_rider_%d_at" % (i + 1))), "story_coyote_rider_%d" % _spawned)
		rider.relentless = true
		out.append(rider)
	for foe in out:
		teams.register(foe, 1, true, String(foe.definition.get("name", foe.enemy_id)), foe.enemy_id)
		actors_root.add_child(foe)
	_refresh_status()
	return out

## Sundown yields: out of the fight, standing where he is for the talk.
func _on_sundown_yielded() -> void:
	var entry := teams.entry_of(sundown)
	if not entry.is_empty():
		teams.fighters.erase(entry)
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
	if is_instance_valid(sundown):
		nodes.append(sundown)
	for node in actors_root.get_children():
		if node is Projectile or node is OptoFighter.OptoShield or node.is_in_group(FlagshipAdmin.FX_GROUP):
			nodes.append(node)
	for node in nodes:
		if is_instance_valid(node):
			node.set_physics_process(not on)
			if node is CharacterBody2D:
				(node as CharacterBody2D).velocity = Vector2.ZERO

## Takes the Coyotes off the deck and puts the party's bodies back as they were.
func _end_fight() -> void:
	for node in actors_root.get_children():
		if node is Enemy or node is Projectile or node is OptoFighter.OptoShield or node is SlashArc or node.is_in_group(FlagshipAdmin.FX_GROUP):
			node.queue_free()
	foes.clear()
	sundown = null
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

## The Coyotes still in the fight: Sundown until he yields, the rest until down.
func _standing() -> int:
	var count := 0
	for f in foes:
		if not is_instance_valid(f) or (f as Node).is_queued_for_deletion():
			continue
		if f is DustCoyote and (f as DustCoyote).has_yielded:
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
	_hold_fight(true)
	for node in actors_root.get_children():
		if node is Projectile or node.is_in_group(FlagshipAdmin.FX_GROUP):
			node.queue_free()
	_scene(_lines(WON_LINES), func() -> void:
		set_flag(DONE_FLAG)
		_end_fight()
		capture_player_position()
		GameState.save_game(false)
		_refresh_status()
		GameState.notify(story_status_text())
		skiffs_leave()
		get_tree().create_timer(SKIFFS_LEAVE_SECONDS + 0.6).timeout.connect(func() -> void:
			if is_inside_tree():
				rock_requested.emit()))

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
	GameState.restore_health()
	start_fight(false)

## Lasso's rope holds whom it pulls in.
func movement_factor(_at: Vector2, mover: Node = null) -> float:
	return 0.0 if FlagshipAdmin.netted(mover) else 1.0

## During the fight a fighter never picks someone of its own team.
func nearest_hostile(origin: Vector2, radius: float) -> Enemy:
	var nearest: Enemy
	var best := radius
	for node in get_tree().get_nodes_in_group("damageable"):
		if not node is Enemy or not node.visible or node.is_queued_for_deletion():
			continue
		if fight != "" and teams.team_of(node) == 0:
			continue
		var distance := origin.distance_to((node as Node2D).global_position)
		if distance < best:
			nearest = node
			best = distance
	return nearest

func _physics_process(_delta: float) -> void:
	if player != null and not get_tree().paused:
		_check_fight()
	if fight != "":
		teams.step_shields(_delta)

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
		_:
			for foe in foes:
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
