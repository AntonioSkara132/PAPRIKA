class_name ArenaWorld
extends GameWorld

## The floor of the hacker arena: the Lasta's top deck from the Smokva map, with
## its walls, walk grid and art (loaded the way SmokvaWorld loads it). The deck is
## closed on every side, so nobody walks, dashes or is pushed off it.
## It answers the questions the actors ask their world, with the two teams of
## ArenaTeams in mind:
##   - nearest_hostile: the nearest Enemy in "damageable" (the other team's
##     hackers while a party fighter moves), skipping Sandro in disguise and a
##     Turtle in a snow cloud seen from too far, as SmokvaWorld does.
##   - movement_factor: Sandro's paint (0.6), Scoot's hype ring for his own team's
##     Kiwis, Flaps' yolk (0.45) and Roko's tar (0.5) for the other team only.
##   - drive_player_body: the MC is moved by ArenaMcAi, or by the keyboard
##     while the user plays him (see play); the hidden stand-in player is not
##     moved at all.
## Pumpoo's ice makes anyone on it slide, as on the Lasta (_slide_on_ice).
## Opto's shield bubbles are run here too (ArenaTeams.step_shields), before the
## fighters move.
## The companions need a world.player to fight at all, so when the MC is not in
## the fight a hidden, frozen stand-in Player plays that part. It is nobody's
## target (ArenaTeams keeps it out of "party_target"). It sits one node down
## (StandInHolder), so Player finds this world as its parent's parent, as it
## finds any world from the actors' node.
##
## Playing the Lastans (play): the user takes one team's MC, Donat, Davor and
## Opto. Keys 1-4 put them in the MC's, Donat's, Davor's or Opto's body, in that
## order, skipping whoever is not in the fight; the body they are in moves with
## the movement keys and fights with the game's own keys (Space, the Shift and
## Ctrl chords, X, C, Z, G), and the others keep their AI. A body in the
## player's hands follows the story's rules: Donat, Davor and Opto have half
## their health while played (RaidSoldier.halve_when_controlled), and the MC,
## when he is on the same team, has double health meanwhile. When the played
## body is beaten the keys move to the next one standing.
## The fighting keys are not acted on when pressed: they are kept and replayed
## in the played team's party slot (PlayKeys), so a blow looks for targets in
## that slot's view of the teams and an arrow joins the right team, as the AI's
## blows and arrows do.

## While the user plays the MC his Evade also goes off by itself just before a blow
## lands (PlayKeys._auto_evade), as in his second fight with Bojko.

## The places the arena can fight on, each a part of a story map:
## - "map": the map loaded;
## - "deck": the open part (the walkable cells of the Walls layer);
## - "centre": the middle of it, where the camera looks;
## - "off": inside a wall, where the stand-in waits and a beaten MC goes;
## - "spots": the start spots [left x, right x, top y, bottom y]
##   (HackerArena._start_spot).
## The Phoenix stadium is the oval field in the upper town (maps/phoenix.tmj),
## where the MC meets Gregorio before the storm.
const GROUNDS := {
	"lasta": {"name": "the Lasta's top deck", "map": "res://maps/smokva.tmj", "deck": Rect2(240, 2240, 384, 160),
		"centre": Vector2(432, 2320), "off": Vector2(200, 2200), "spots": [290.0, 574.0, 2298.0, 2344.0]},
	"phoenix": {"name": "the stadium in Phoenix", "map": "res://maps/phoenix.tmj", "deck": Rect2(168, 208, 336, 184),
		"centre": Vector2(336, 296), "off": Vector2(64, 260), "spots": [194.0, 478.0, 274.0, 320.0]},
}
const GROUND_ORDER := ["lasta", "phoenix"]

## Which of GROUNDS this world is; set before it enters the tree.
var ground := "lasta"
var deck: Rect2
var centre: Vector2
var off_deck: Vector2
const ICE_GRIP := 1.4
const ICE_SLIDE := 0.9
## Flaps' yolk, as SkampWorld.YOLK_SLOW (copied, so the arena does not load that world).
const YOLK_SLOW := 0.45

var markers: Dictionary = {}
var teams: ArenaTeams
var mc_ai := ArenaMcAi.new()
var stand_in: Player
var _ice_drift: Dictionary = {}
## The bodies the user can play, in the order of keys 1-4 (empty when the AI
## fights for everyone), the team they are on, and the one the keys move now.
var play_bodies: Array[Node2D] = []
var play_team := -1
var played: Node2D
var _play_keys: PlayKeys

func _ready() -> void:
	add_to_group("game_world")
	var place: Dictionary = GROUNDS.get(ground, GROUNDS["lasta"])
	deck = place["deck"]
	centre = place["centre"]
	off_deck = place["off"]
	var map_path := String(place["map"])
	actors_root = Node2D.new()
	actors_root.name = "Actors"
	add_child(actors_root)
	tiled_loader = TiledLoader.new()
	tiled_loader.name = "TiledWorld"
	add_child(tiled_loader)
	if not tiled_loader.load_map(map_path):
		push_error("The map %s could not be loaded for the arena." % map_path)
		return
	move_child(tiled_loader, 0)
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(map_path))
	for layer: Dictionary in data["layers"]:
		if layer["name"] == "Markers":
			for point: Dictionary in layer["objects"]:
				markers[point["name"]] = Vector2(point["x"], point["y"])
	teams = ArenaTeams.new(self)
	add_child(teams)
	process_physics_priority = ArenaTeams.SLOT_START - 50
	_make_stand_in()

func add_camera() -> void:
	_camera = Camera2D.new()
	_camera.name = "Camera"
	_camera.position = centre + Vector2(0, -12)
	add_child(_camera)
	_camera.make_current()

func _make_stand_in() -> void:
	stand_in = Player.new()
	stand_in.name = "StandIn"
	stand_in.configure("res://art/concepts/source/player.png", off_deck, Rect2(off_deck, Vector2(8, 8)))
	stand_in.process_mode = Node.PROCESS_MODE_DISABLED
	stand_in.visible = false
	stand_in.collision_layer = 0
	stand_in.collision_mask = 0
	var holder := Node.new()
	holder.name = "StandInHolder"
	add_child(holder)
	holder.add_child(stand_in)
	stand_in.set_process_unhandled_input(false)
	stand_in.remove_from_group("party_target")
	player = stand_in

## Makes `mc` the world's player for one fight, or hands the part back to the
## stand-in when `mc` is null.
func use_mc(mc: Player) -> void:
	if mc != null:
		stand_in.remove_from_group("player")
		player = mc
	else:
		if not stand_in.is_in_group("player"):
			stand_in.add_to_group("player")
		player = stand_in

# ---------- playing the Lastans ----------

## The keys the arena itself reads during a fight, which are never a fighter's.
const ARENA_KEYS := [KEY_P, KEY_R, KEY_TAB, KEY_ESCAPE]
## The fighters the user can play, in key order.
const PLAYABLE := ["mc", "donat", "davor", "opto", "olgra"]

## Hands team `team`'s Lastans to the user, the first of them under the keys.
## Returns false when that team has none. Call it once the fight is spawned.
func play(team: int) -> bool:
	stop_playing()
	var by_id := {}
	var mc_here := false
	for entry in teams.fighters:
		var id := ArenaRoster.base_id(String(entry["id"]))
		if int(entry["team"]) == team and PLAYABLE.has(id) and bool(entry["counts"]):
			by_id[id] = entry["node"]
			mc_here = mc_here or id == "mc"
	for id: String in PLAYABLE:
		if by_id.has(id):
			play_bodies.append(by_id[id])
	if play_bodies.is_empty():
		return false
	play_team = team
	for body in play_bodies:
		if body is RaidSoldier:
			# The MC's double health is for the MC on the user's side only.
			(body as RaidSoldier).doubles_player_body = mc_here
	if mc_here:
		# A save's squad would take the MC's movement keys (Player._physics_process).
		GameState.squad_deployed = false
	_play_keys = PlayKeys.new()
	_play_keys.world = self
	_play_keys.process_physics_priority = ArenaTeams.slot_base(team, ArenaTeams.PARTY) + 5
	add_child(_play_keys)
	select_body(0)
	return true

## Gives every body back to the AI.
func stop_playing() -> void:
	for body in play_bodies:
		if is_instance_valid(body) and body is RaidSoldier:
			(body as RaidSoldier).controlled = false
	play_bodies.clear()
	play_team = -1
	played = null
	if _play_keys != null:
		_play_keys.queue_free()
		_play_keys = null

func playing() -> bool:
	return not play_bodies.is_empty()

## Puts the user in body `index` of play_bodies. A beaten body cannot be taken.
func select_body(index: int) -> bool:
	if index < 0 or index >= play_bodies.size():
		return false
	var body := play_bodies[index]
	if teams.is_beaten(body):
		return false
	if body == played:
		return true
	if is_instance_valid(played):
		if played is RaidSoldier:
			(played as RaidSoldier).controlled = false
		(played as CharacterBody2D).velocity = Vector2.ZERO
	played = body
	if body is RaidSoldier:
		(body as RaidSoldier).controlled = true
	(body as CharacterBody2D).velocity = Vector2.ZERO
	return true

## When the played body is beaten, the keys move to the next one standing.
func _keep_a_body() -> void:
	if not playing() or (played != null and not teams.is_beaten(played)):
		return
	var start := maxi(0, play_bodies.find(played))
	for step in play_bodies.size():
		if select_body((start + step) % play_bodies.size()):
			return
	if played is RaidSoldier and is_instance_valid(played):
		(played as RaidSoldier).controlled = false
	played = null

func controlled_actor() -> CharacterBody2D:
	if playing() and is_instance_valid(played):
		return played as CharacterBody2D
	return player

## The attack key in a companion's body, as TravelParty.attack_as: Donat slashes,
## the others strike at the nearest opponent in reach or the way they face.
func attack_as(actor: CharacterBody2D) -> void:
	var companion := actor as RaidSoldier
	if companion == null or not play_bodies.has(companion) or companion.down:
		return
	# Pressing attack while chained pulls at the chain instead (LedomatWorld).
	if companion == played and LedomatHackers.break_chain(companion):
		return
	if companion is DonatFighter:
		companion._strike(null)
		return
	var target := nearest_hostile(companion.global_position, companion._reach())
	if target != null:
		companion.facing = (target.global_position - companion.global_position).normalized()
	companion._strike(target)

## Keys 1-4 change bodies at once; the other fighting keys wait for PlayKeys.
## The arena's own keys go on to the arena.
func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if not playing() or key == null or ARENA_KEYS.has(key.keycode):
		return
	var index := TravelParty.body_key(event)
	if index >= 0:
		select_body(index)
	elif _play_keys != null:
		_play_keys.pending.append(event)
	get_viewport().set_input_as_handled()

## Replays the user's fighting keys in their team's party slot, through the
## played MC, or through the stand-in for a companion's body (Player reads
## the chords and calls controlled_actor and attack_as).
class PlayKeys extends Node:
	var world: ArenaWorld
	var pending: Array[InputEvent] = []
	## How many times the played MC's Evade went off by itself, for the tests.
	var auto_evades := 0
	var _eyes := ArenaMcAi.new()

	func _init() -> void:
		_eyes.reads_party = true

	## The MC's Evade just before a hit he has had time to see lands on him, as in
	## KalafatSecondFight. It costs the same glitch as a pressed one, so an empty meter means no Evade.
	func _auto_evade(mc: Player, delta: float) -> void:
		var left := _eyes.watch(mc, world, delta)
		if left <= KalafatSecondFight.AUTO_EVADE_LEAD and mc.glitch_meter >= float(GameData.GLITCH.evade_cost) and mc.glitch_evade():
			auto_evades += 1

	func _physics_process(delta: float) -> void:
		world._keep_a_body()
		var keys := pending
		pending = []
		if world.played == null:
			return
		if world.played is Player:
			_auto_evade(world.played as Player, delta)
		var reader: Player = world.played as Player if world.played is Player else world.stand_in
		for event in keys:
			reader._unhandled_input(event)

func walkable(at: Vector2) -> Vector2:
	var spot := tiled_loader.nearest_walkable_position(at)
	return spot if spot.is_finite() else at

func drive_player_body(body: Player, delta: float) -> bool:
	if body == stand_in:
		body.velocity = Vector2.ZERO
		return true
	if body == played:
		return false
	mc_ai.step(body, self, delta)
	return true

func party_leader() -> Node2D:
	return player

func nearest_hostile(origin: Vector2, radius: float) -> Enemy:
	var nearest: Enemy
	var best := radius
	for node in get_tree().get_nodes_in_group("damageable"):
		if not node is Enemy or not node.visible or node.is_queued_for_deletion() or node.is_in_group("turtle_disguised"):
			continue
		if SnowTurtle.SnowCloud.hides(get_tree(), (node as Node2D).global_position, origin):
			continue
		var distance := origin.distance_to((node as Node2D).global_position)
		if distance < best:
			nearest = node
			best = distance
	return nearest

func movement_factor(at: Vector2, mover: Node = null) -> float:
	var factor := 1.0
	if SnowTurtle.Paint.on(mover):
		factor *= SnowTurtle.Paint.SLOW
	var team := teams.team_of(mover)
	# The Bailiff's chain holds whoever it caught; the Sleeper's bubble slows
	# the other team.
	if LedomatHackers.chained(mover):
		return 0.0
	for sleeper in get_tree().get_nodes_in_group(LedomatHackers.GROUP):
		if sleeper is LedomatHackers.Sleeper and teams.team_of(sleeper) != team and (sleeper as LedomatHackers.Sleeper).bubble_up() \
				and at.distance_to((sleeper as Node2D).global_position) < LedomatHackers.BUBBLE_RADIUS:
			factor *= LedomatHackers.BUBBLE_SLOW
			break
	if mover is SkampKiwi:
		# "kiwi_hype" holds only the moving team's Scoots during its slot.
		if SkampKiwi.in_hype(get_tree(), at):
			factor *= SkampKiwi.HYPE_SPEED
	for yolk in get_tree().get_nodes_in_group("skamp_yolk"):
		if yolk is SkampKiwi.Yolk and teams.team_of(yolk) != team and (yolk as SkampKiwi.Yolk).covers(at):
			factor *= YOLK_SLOW
			break
	for trail in get_tree().get_nodes_in_group("tar_trail"):
		if trail is IskraTarTrail and teams.team_of(trail.get_parent()) != team and (trail as IskraTarTrail).covers(at):
			factor *= IskraTarTrail.SLOW_FACTOR
			break
	return factor

func _physics_process(delta: float) -> void:
	teams.step_shields(delta)
	for entry in teams.fighters:
		if is_instance_valid(entry["node"]):
			LedomatHackers.step_chain(entry["node"], delta)
	if get_tree().get_nodes_in_group("turtle_ice").is_empty():
		_ice_drift.clear()
		return
	_slide_on_ice(delta)

## On Pumpoo's ice everyone keeps sliding the way they were going, as on the
## Lasta (SmokvaWorld._slide_on_ice), whichever team they are on.
func _slide_on_ice(delta: float) -> void:
	for entry in teams.fighters:
		if not is_instance_valid(entry["node"]) or not entry["node"] is CharacterBody2D or teams.is_beaten(entry["node"]):
			continue
		var mover := entry["node"] as CharacterBody2D
		var id := mover.get_instance_id()
		if not SnowTurtle.IcePatch.under(get_tree(), mover.global_position):
			_ice_drift.erase(id)
			continue
		var drift: Vector2 = _ice_drift.get(id, mover.velocity)
		drift = drift.lerp(mover.velocity, clampf(ICE_GRIP * delta, 0.0, 1.0))
		_ice_drift[id] = drift
		mover.move_and_collide(drift * ICE_SLIDE * delta)
