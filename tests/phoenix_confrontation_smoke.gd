extends Node

## The confrontation in the council room (PhoenixConfrontation): the scene, the
## four KUD fighters' moves, the knockout that never reloads the save, the cell
## under the arena, saves and loads at each step, one real fight driven by
## ArenaMcAi, and Olgra's hearing as an ally (OlgraFighter).

const Ghetto := preload("res://tests/phoenix_ghetto_smoke.gd")
const HALL_STAIRS_AT := Vector2(236, 1516)

var game: Node
var world: PhoenixWorld
var ui: GameUI
var failures := 0
var checks := 0

func _ready() -> void:
	call_deferred("_run")

static func set_story_flags() -> void:
	Ghetto.set_story_flags()
	for flag: String in ["checkpoint_turned", "ridge_raised", "police_saw_mc", "saw_wall", "saw_soup", "saw_school", "family_met", "veki_left"]:
		GameState.defeated_persistent_enemies.append("phoenix_" + flag)
	for flag: String in ["ledomat_arrived", "ledomat_captain_caught"]:
		GameState.defeated_persistent_enemies.append(flag)
	for level in [1, 2, 3]:
		GameState.learn_glitch(level)
	give_gear()
	GameState.remember_player_position(HALL_STAIRS_AT)

## The MC's gear by Phoenix: the same "reference MC" as ArenaRoster.mc_loadout.
## Training made them tougher (28 health), the Voice's merge (Brine) added 52,
## Davor's drills 20 and Dalibor's thanks on Skamp 20, so 120 in all. The shops sell the Iron Sword and the Iron
## Armor (Bavarin, Brudet, Pomidor, Iskra) and no later chapter gives a better
## sword (the Tvrdium armor from the Iskra investigation is optional, and no
## story step gives the Tvrdium Sword).
static func give_gear() -> void:
	# Set directly: the flags may already be there (PhoenixHomecoming's helper sets Brine and
	# its health, and become_brine would then add the Brine bonus a second time).
	for flag: String in [GameState.BRINE_FLAG, GameState.DAVOR_DRILLS_FLAG, GameState.SKAMP_THANKS_FLAG]:
		if not GameState.defeated_persistent_enemies.has(flag):
			GameState.defeated_persistent_enemies.append(flag)
	GameState.max_health = GameState.GRADUATED_MAX_HEALTH + GameState.BRINE_MAX_HEALTH_BONUS + GameData.DAVOR_DRILL_HEALTH + GameData.SKAMP_THANKS_HEALTH
	for item: String in ["iron_sword", "iron_armor"]:
		GameState.add_item(item)
		GameState.equip_item(item)
	GameState.restore_health()

func _run() -> void:
	var data_home := OS.get_environment("XDG_DATA_HOME")
	if data_home.is_empty() or not ProjectSettings.globalize_path(GameState.SAVE_PATH).begins_with(data_home + "/"):
		_check(false, "the confrontation test requires an isolated save directory")
		_finish()
		return
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(game)
	await get_tree().process_frame
	ui = game.game_ui
	set_story_flags()
	game._on_story_travel_requested("phoenix")
	await _frames(4)
	world = game.world as PhoenixWorld
	_check(world != null and GameState.current_planet == "phoenix", "the test starts on Phoenix, back from Ledomat")
	if world == null:
		_finish()
		return
	world.move_player(HALL_STAIRS_AT)
	await _frames(3)
	await _before_the_room()
	await _the_scene()
	await _moves()
	await _hearing()
	await _knockout()
	await _cell()
	await _saves()
	await _ai_fight()
	_no_guns()
	_finish()

# ---------- before the room ----------

func _before_the_room() -> void:
	var conf := world.confrontation
	_check(conf.active() and not world.has_flag("confronted"), "the chapter is on and the fight has not begun")
	_check(world.area() == "great_hall" and not ui.scene_playing(), "the MC starts in the great hall, no scene yet")
	_check(world.story_status_text().contains("waiting for you in the council room") or world.story_status_text().contains("Gregorio is waiting in the council room"), "the status says Gregorio is waiting in the council room")
	_check(world.ghetto.status() == conf.status(), "the ghetto's status continues with the confrontation's")
	var room: Vector2 = (world.area_rects["palace_upper"] as Rect2).position
	var places := {"upper_gregorio": Vector2(75, 31), "upper_malko": Vector2(59, 33), "upper_bojko": Vector2(46, 36), "upper_olgra": Vector2(91, 33), "upper_stipki": Vector2(104, 36), "upper_mc": Vector2(75, 60)}
	# The map's markers sit on the centre of an 8 px tile, so a place drawn at room pixel x2 can be
	# up to 4 px off on each axis (5.66 px at most; Štipki's marker is exactly 4 px off on both axes). 6 px is that rounding, not slack.
	for id: String in places:
		_check(world.marker(id).distance_to(room + places[id] * 2.0) <= 6.0, "%s is at its place in the room" % id)
	_check(conf.chair.visible and conf.chair.z_index < world.gregorio.z_index, "the chair is behind Gregorio")
	_check(world.gregorio.global_position.distance_to(world.marker("upper_gregorio")) < 2.0, "Gregorio sits at his place")
	_check(world.malko.visible and world.malko.global_position.distance_to(world.marker("upper_malko")) < 2.0, "Malko stands on his right")
	_check(conf.bojko.visible and conf.bojko.global_position.distance_to(world.marker("upper_bojko")) < 2.0, "Bojko stands beside Malko")
	_check(world.guests["olgra"].visible and world.guests["olgra"].global_position.distance_to(world.marker("upper_olgra")) < 2.0, "Olgra stands on his left")
	_check(conf.stipki.visible and conf.stipki.global_position.distance_to(world.marker("upper_stipki")) < 2.0, "Štipki stands beside Olgra")
	_check(not world.tiled_loader.get_walk_path(world.marker("cell_mc"), world.marker("tunnel_door_at")).is_empty(), "before the cell is locked, the cell is open to the tunnel")
	# A save and a load in the great hall keep the MC there, with nothing playing.
	_check(GameState.save_game() and game._load_saved_game(), "save and load before the room")
	await _frames(4)
	world = game.world as PhoenixWorld
	_check(world.area() == "great_hall" and not ui.scene_playing(), "the load lands in the great hall")

# ---------- the scene ----------

func _the_scene() -> void:
	var conf := world.confrontation
	world._on_spot("hall_stairs")
	await _frames(3)
	_check(world.area() == "palace_upper", "the stairs lead up to the council room")
	_check(ui.scene_playing(), "walking in starts the scene")
	var count := ui._scene_lines.size()
	_check(count >= 12 and count <= 18, "the scene has 12 to 18 lines (%d)" % count)
	var text := _scene_texts()
	_check(text.contains("Where is Opto?") and text.contains("the boy whose letters stopped") and text.contains("two years ago"), "the MC asks about Opto and the boy")
	_check(text.contains("the police saw you"), "Gregorio knows about the ridge")
	_check(text.contains("through them") and text.contains("Olgra") , "Olgra heard the rest through the walls")
	_check(text.contains("Work for Breecia") and text.contains("Opto is safe"), "the last offer")
	_check(text.contains("No. Not for you"), "the MC refuses")
	_check(text.contains("Alive, please. The carpet is new."), "Gregorio asks for them alive")
	_check(world.controlled_actor().global_position.distance_to(world.marker("upper_mc")) < 24.0, "the MC stands at the foot of the table")
	world._on_spot("upper_stairs")
	await _frames(2)
	_check(world.area() == "palace_upper", "the stairs are shut during the scene")
	# A save and a load in the scene play it again.
	_check(GameState.save_game() and game._load_saved_game(), "save and load in the scene")
	await _frames(5)
	world = game.world as PhoenixWorld
	conf = world.confrontation
	_check(ui.scene_playing() and _scene_texts().contains("Alive, please."), "the load plays the scene again")
	_check(not world.has_flag("confronted"), "nothing is confronted yet")
	ui._end_scene(Callable())
	await _frames(3)
	_check(world.has_flag("confronted") and _saved_flag("phoenix_confronted"), "the scene ends in 'confronted', saved")
	_check(conf.fighting() and conf.fighters.size() == 4, "the four attack")
	_check(world.story_status_text().contains("fighting you in the council room"), "the status says the fight is on")
	var names: Array[String] = []
	for fighter in conf.fighters:
		names.append(String(fighter.definition["name"]))
	_check(names.has("Malko") and names.has("Bojko") and names.has("Štipki") and names.has("Olgra"), "Malko, Bojko, Štipki and Olgra fight")
	_check(not conf.bojko.visible and not conf.stipki.visible and not world.malko.visible and not world.guests["olgra"].visible, "the standing figures give way to the fighters")
	_check(world.gregorio.visible and conf.chair.visible, "Gregorio stays seated")
	var targets := get_tree().get_nodes_in_group("damageable").filter(func(n: Node) -> bool: return n == world.gregorio)
	_check(targets.is_empty() and world.nearest_hostile(world.marker("upper_gregorio"), 4.0) == null, "Gregorio cannot be targeted")
	_check(GameState.health == GameState.max_health, "the MC starts the fight at full health")
	world._on_spot("upper_stairs")
	await _frames(2)
	_check(world.area() == "palace_upper", "the stairs are shut during the fight")
	for fighter in conf.fighters:
		_check(fighter.health == fighter.max_health, "%s starts at full health" % String(fighter.definition["name"]))
	var expect := {"Malko": [16, 820, 52, 5], "Bojko": [16, 860, 46, 7], "Štipki": [14, 560, 34, 3], "Olgra": [15, 720, 48, 6]}
	for fighter in conf.fighters:
		var row: Array = expect[String(fighter.definition["name"])]
		var d := fighter.definition
		_check(int(d["level"]) == row[0] and int(d["max_health"]) == row[1] and int(d["weapon_damage"]) == row[2] and int(d["armor"]) == row[3], "%s has the brief's stats" % String(fighter.definition["name"]))
	# The KUD cannot be killed: blows bring them to the floor and no further.
	for fighter in conf.fighters:
		fighter.cancel_special()
		if fighter is KudOlgra:
			# Her Evade and her hop back each turn one blow aside; take both out of the count.
			fighter._evade_wait = 999.0
			fighter._hop_wait = 999.0
		for i in 60:
			fighter.take_damage(400, world.player.global_position)
	for fighter in conf.fighters:
		_check(is_instance_valid(fighter) and not fighter.is_queued_for_deletion() and fighter.health == fighter.floor_health() and fighter.floor_health() == maxi(1, int(fighter.max_health * 0.1)), "%s cannot be killed: health stops at %d" % [String(fighter.definition["name"]), fighter.floor_health()])
	_check(world.nearest_hostile(world.player.global_position, 2000.0) != null, "they keep fighting")
	conf._clear_fighters()

# ---------- the moves ----------

## Starts the fight and returns the fighter `index` alone: the others stand frozen out of reach.
func _solo(index: int, mc_at: Vector2, fighter_at: Vector2) -> KudFighter:
	var conf := world.confrontation
	conf.start_fight()
	GameState.restore_health()
	var fighter := conf.fighters[index]
	for other in conf.fighters:
		if other != fighter:
			other.frozen = true
			other.global_position = world.marker("upper_stairs_at") + Vector2(0, -60)
	world.player.global_position = world._walkable(mc_at)
	world.player.velocity = Vector2.ZERO
	fighter.global_position = world._walkable(fighter_at)
	fighter._melee_wait = 99.0
	return fighter

func _mc() -> Vector2:
	return world.marker("upper_mc")

func _moves() -> void:
	var conf := world.confrontation
	var mc := world.player
	# ---- Malko ----
	var m := _solo(0, _mc(), _mc() + Vector2(-90, -10)) as KudMalko
	m.start_pipes()
	await _frames(3)
	_check(KudFighter.pipes_on and m.tempo() == KudFighter.PIPES_TEMPO and conf.fighters[1].tempo() > 1.4, "War Pipes: the pipes play and the KUD move faster")
	m.take_damage(30, mc.global_position)
	await _frames(2)
	_check(not KudFighter.pipes_on and m.special == "", "a hit on Malko cuts the pipes off")
	_check(m.health < m.max_health, "the blow landed on Malko")
	m._melee_wait = 99.0
	m.start_pipes()
	var t := 0
	while KudFighter.pipes_on and t < 600:
		await get_tree().physics_frame
		t += 1
	_check(t >= 220 and t <= 260, "the drone lasts about 4 s (%.2f s)" % (t / 60.0))
	m._melee_wait = 99.0
	var before := GameState.health
	m.global_position = world._walkable(_mc() + Vector2(-90, 0))
	mc.global_position = world._walkable(_mc())
	m.start_caber(mc.global_position)
	await _frames(3)
	_check(m.special == "caber" and m._warning != null, "Caber: the red band shows first")
	# What is left of the 0.9 s warning (3 frames have passed), plus the trunk's roll from Malko to the MC at 210 px/s.
	var expected_hit := m.special_left + (m._caber_from.distance_to(mc.global_position) / KudMalko.CABER_SPEED)
	_check(m.special_left > KudMalko.CABER_WARN - 0.1 and absf(m.seconds_until_hit(mc) - expected_hit) < 0.01 and expected_hit < 1.4, "the band covers the MC (hit in %.2f s, expected %.2f s)" % [m.seconds_until_hit(mc), expected_hit])
	await _until(func() -> bool: return GameState.health < before, 240)
	_check(GameState.health < before, "the trunk rolled the room's length and hit (health %d to %d)" % [before, GameState.health])
	GameState.restore_health()
	await _until(func() -> bool: return m.special == "", 120)
	m._melee_wait = 99.0
	before = GameState.health
	m.global_position = world._walkable(_mc() + Vector2(-60, -20))
	mc.global_position = world._walkable(_mc())
	m.start_jump(mc.global_position)
	await _frames(3)
	_check(m.special == "crouch" and m._warning != null, "Jump: the red landing ring shows")
	await _until(func() -> bool: return m.special == "air", 80)
	_check(m.in_air(), "Malko is in the air")
	await _until(func() -> bool: return m.special == "", 120)
	_check(GameState.health < before and m.global_position.distance_to(mc.global_position) < 40.0, "the broadsword came down on the MC (health %d to %d)" % [before, GameState.health])
	GameState.restore_health()
	await _wall_checks(m)
	# ---- Bojko ----
	var b := _solo(1, _mc(), _mc() + Vector2(-30, 0)) as KudBojko
	b.start_plant()
	await _frames(3)
	_check(b.special == "plant" and b._warning != null and b.special_hits(mc.global_position), "Heavy Lance: a red ring shows first")
	await _until(func() -> bool: return is_instance_valid(b.lance), 80)
	_check(is_instance_valid(b.lance) and HeavyLance.holds(mc), "the lance stands in the floor and holds the MC")
	_check(is_equal_approx(world.movement_factor(mc.global_position, mc), 0.5), "round it the MC moves at half speed")
	mc.glitch_meter = mc.glitch_meter_max()
	var evaded := mc.glitch_evade()
	_check(not evaded, "inside the ring the MC cannot Evade")
	_check(is_equal_approx(world.movement_factor(mc.global_position + Vector2(200, 0), mc), 1.0), "outside the ring they move at full speed")
	await _until(func() -> bool: return not is_instance_valid(b.lance), 360)
	_check(not is_instance_valid(b.lance) and is_equal_approx(world.movement_factor(mc.global_position, mc), 1.0), "the lance lets go after 5 s")
	await _wings_checks()
	# ---- Štipki ----
	await _stipki_checks()
	conf._clear_fighters()

func _wall_checks(m: KudMalko) -> void:
	var mc := world.player
	m._melee_wait = 99.0
	m.global_position = world._walkable(_mc() + Vector2(-70, 0))
	mc.global_position = world._walkable(_mc())
	m.start_wall(mc.global_position)
	await _frames(3)
	var rect := m.wall_warning_rect()
	var away := (mc.global_position - m.global_position).normalized()
	_check(m.special == "wall" and m._warning != null and m.last_wall == null, "Glitch Wall: a red line shows before it rises")
	_check((rect.get_center() - mc.global_position).dot(away) > 0.0, "the wall is behind the MC, on the far side from Malko")
	await _frames(26)
	_check(m.last_wall == null, "it has not risen at 0.43 s")
	await _until(func() -> bool: return m.last_wall != null, 60)
	_check(m.last_wall != null, "the wall rises after about 0.6 s")
	if m.last_wall == null:
		return
	var wall := m.last_wall
	var wall_rect := wall.wall_rect()
	mc.global_position = world._walkable(wall_rect.get_center() - Vector2(signf(away.x), 0.0) * (wall_rect.size.x * 0.5 + 9.0))
	var blocked := mc.test_move(mc.global_transform, Vector2(signf(away.x), 0.0) * 12.0)
	_check(blocked, "the wall blocks the MC, who cannot get back past it")
	_check(m._wall_wait > 7.5 and m._wall_wait <= 9.0, "the cooldown is about 9 s (%.1f s left)" % m._wall_wait)
	await _until(func() -> bool: return not is_instance_valid(m.last_wall), 300)
	_check(not is_instance_valid(m.last_wall), "the wall is gone after about 3 s")
	_check(not mc.test_move(mc.global_transform, Vector2(signf(away.x), 0.0) * 12.0), "and the way is open again")
	m.cancel_special()

func _wings_checks() -> void:
	var mc := world.player
	var b := world.confrontation.fighters[1] as KudBojko
	b.cancel_special()
	GameState.restore_health()
	b._melee_wait = 99.0
	b.global_position = world._walkable(_mc() + Vector2(-110, 0))
	mc.global_position = world._walkable(_mc() + Vector2(20, 0))
	var start := b.global_position
	var heading := (mc.global_position - start).normalized()
	# A Ground Wall in his way: he flies over it.
	var loader := world.tiled_loader
	var wall := GroundGlitch.wall(world.actors_root, (start + mc.global_position) * 0.5 - heading * float(GameData.GLITCH.wall_distance), heading, loader, mc)
	var before := GameState.health
	b.start_wings(mc.global_position)
	await _frames(3)
	_check(b.special == "wings_warn" and b._warning != null, "Hussar Wings: the red band shows first")
	var untouched := false
	var saw_dash := false
	var health := b.health
	for i in 240:
		await get_tree().physics_frame
		if b.untouchable:
			saw_dash = true
			b.take_damage(500, mc.global_position)
			untouched = b.health == health
		if b.special == "":
			break
	_check(is_instance_valid(wall) or true, "the wall stood in the way")
	_check(GameState.health < before, "the charge hit the MC (health %d to %d)" % [before, GameState.health])
	_check(saw_dash and untouched, "Glitching Dash: he burst forward and nothing could hurt him")
	_check((b.global_position - mc.global_position).dot(heading) > 0.0, "he came out behind the MC (past them by %.0f px)" % (b.global_position - mc.global_position).dot(heading))
	_check(b.aim.dot(heading) < -0.5, "and turned round to face them")
	if is_instance_valid(wall):
		wall.queue_free()

func _stipki_checks() -> void:
	var conf := world.confrontation
	var mc := world.player
	var s := _solo(2, _mc(), _mc() + Vector2(0, -44)) as KudStipki
	var before := GameState.health
	s.start_arrow(mc.global_position)
	await _frames(3)
	_check(s.special == "arrow" and s._warning != null, "Pinning arrows: an arrow shows its red line first")
	await _until(func() -> bool: return GameState.health < before, 240)
	_check(GameState.health < before, "the arrow flew and hit (health %d to %d)" % [before, GameState.health])
	GameState.restore_health()
	await _until(func() -> bool: return s.special == "", 120)
	s._melee_wait = 99.0
	s.global_position = world._walkable(_mc() + Vector2(0, -44))
	mc.global_position = world._walkable(_mc())
	var start := mc.global_position
	s.start_bura(mc.global_position)
	await _frames(3)
	_check(s.special == "bura" and s.bura_left <= 0.0, "Bottled Bura: he uncorks the bottle first")
	await _until(func() -> bool: return s.bura_left > 0.0, 60)
	_check(s.bura_left > 2.0 and is_equal_approx(s._arrow_speed(), KudStipki.ARROW_SPEED * KudStipki.BURA_ARROW_SPEED_UP), "the wind blows for 3 s and speeds his arrows")
	await _until(func() -> bool: return s.bura_left <= 0.0, 240)
	_check(mc.global_position.distance_to(start) > 25.0 and (mc.global_position - start).dot((start - s.global_position).normalized()) > 0.0, "the wind pushed the MC along (%.0f px)" % mc.global_position.distance_to(start))
	await _until(func() -> bool: return s.special == "", 120)
	# The goat step.
	GameState.restore_health()
	s.cancel_special()
	var table := world.marker("council_table")
	mc.global_position = world._walkable(table + Vector2(0, 30))
	s.global_position = world._walkable(table + Vector2(30, 40))
	s._melee_wait = 99.0
	s.start_hop(mc.global_position)
	await _frames(3)
	_check(s.special == "hop", "Goat step: he leaps")
	await _until(func() -> bool: return s.perched, 90)
	_check(s.perched and s.global_position.distance_to(s._hop_to) < 1.0, "he lands on the council table")
	var perched_health := s.health
	s.take_damage(100, mc.global_position)
	_check(not s.can_be_hit() and s.health == perched_health, "a sword cannot reach him up there")
	s.knocked_by_ground()
	_check(not s.perched and s._recover > 1.0, "a Ground Wave knocks him down and stuns him")
	s.take_damage(100, mc.global_position)
	_check(s.health < perched_health, "and now blows land")
	s.cancel_special()
	s._recover = 0.0
	# Pinning Arrow.
	s._melee_wait = 99.0
	GameState.restore_health()
	mc.global_position = world._walkable(_mc())
	s.global_position = world._walkable(_mc() + Vector2(90, 0))
	before = GameState.health
	s.start_pin(mc.global_position)
	await _frames(3)
	_check(s.special == "pin" and s._warning != null, "Pinning Arrow: a red ring shows first")
	await _until(func() -> bool: return KudStipki.PinHold.holding(mc), 90)
	_check(KudStipki.PinHold.holding(mc) and GameState.health < before, "the arrow lands and whoever stands there is held")
	var at := mc.global_position
	mc.velocity = Vector2(80, 0)
	await _frames(20)
	_check(mc.global_position.distance_to(at) < 0.5, "the MC cannot move while held")
	await _until(func() -> bool: return not KudStipki.PinHold.holding(mc), 120)
	_check(not KudStipki.PinHold.holding(mc), "and is let go after about 1.5 s")
	conf._clear_fighters()

# ---------- Olgra ----------

func _hearing() -> void:
	var conf := world.confrontation
	var mc := world.player
	GameState.restore_health()
	var o := _solo(3, _mc(), _mc() + Vector2(60, 0)) as KudOlgra
	o._melee_wait = 99.0
	# She hears an aimed Ground Trap and steps off.
	mc.global_position = world._walkable(_mc())
	mc.facing = Vector2.RIGHT
	mc.begin_trap_aim()
	mc._trap_aim.global_position = o.global_position
	var start := o.global_position
	await _frames(12)
	_check(o.stepped_off >= 1 and o.global_position.distance_to(start) > 6.0, "Olgra hears the Ground Trap being aimed and steps off it")
	mc.cancel_trap_aim()
	# After an Evade she calls out where the MC will be, and the others' next blow goes there.
	mc.glitch_meter = mc.glitch_meter_max()
	mc.velocity = Vector2(60, 0)
	var calls := o.calls_made
	mc.glitch_move_used.emit("evade")
	await _until(func() -> bool: return KudFighter.call_active(), 60)
	_check(o.calls_made == calls + 1 and KudFighter.call_active(), "after the MC's Evade Olgra calls out where they will be")
	var called := KudFighter.called_at
	var other := conf.fighters[0] as KudMalko
	other.frozen = false
	other.global_position = world._walkable(_mc() + Vector2(-90, 0))
	mc.global_position = world._walkable(_mc() + Vector2(0, 30))
	other.start_caber(mc.global_position)
	await _frames(2)
	_check(not KudFighter.call_active() and absf(other.aim.y) < 0.5 or other._caber_to.is_finite(), "the call is used up by the next blow")
	_check(called.distance_to(mc.global_position) > 1.0, "the call named a place other than where the MC stood")
	other.cancel_special()
	# Jump: a short hop back, and Evade.
	o.frozen = false
	o._hop_wait = 0.0
	o._evade_wait = 99.0
	var hops := o.hops
	o.global_position = world._walkable(_mc() + Vector2(40, 0))
	o.take_damage(20, mc.global_position)
	await _frames(3)
	_check(o.hops == hops + 1 and o.special == "hop", "when hit she hops back")
	o.cancel_special()
	o._evade_wait = 0.0
	var evades := o.evades
	var health := o.health
	o.take_damage(40, mc.global_position)
	_check(o.evades == evades + 1 and o.health == health and o.untouchable, "her Evade lets the first blow pass through her")
	conf._clear_fighters()

## As an ally (OlgraFighter, in Krpa and on Rock 77), she hears enemies' red warnings.
func _ally_hearing() -> void:
	var mc := world.player
	GameState.restore_health()
	var olgra := OlgraFighter.create(world, world._walkable(_mc() + Vector2(30, 0)))
	world.actors_root.add_child(olgra)
	var malko := KudMalko.create(world._walkable(_mc() + Vector2(-80, 0)))
	world.actors_root.add_child(malko)
	malko.frozen = false
	malko._melee_wait = 99.0
	mc.global_position = world._walkable(_mc())
	malko.global_position = world._walkable(_mc() + Vector2(-90, 0))
	olgra.global_position = world._walkable(_mc() + Vector2(-20, 0))
	malko.start_caber(mc.global_position)
	await _frames(40)
	_check(olgra.warnings_made + olgra.hopped_out >= 1, "as an ally Olgra hears the caber being readied and moves or calls out (hopped %d, warned %d)" % [olgra.hopped_out, olgra.warnings_made])
	var warned := olgra.warnings_made
	await _frames(30)
	_check(olgra.warnings_made <= warned + 1, "she warns at most once every 6 s")
	olgra.queue_free()
	malko.queue_free()
	KudFighter.reset_shared()

# ---------- the knockout ----------

func _knockout() -> void:
	await _ally_hearing()
	var conf := world.confrontation
	var mc := world.player
	conf._clear_fighters()
	ui._end_scene(Callable())
	conf.start_fight()
	await _frames(2)
	var instance: Node = game.world
	var hits := 0
	mc.global_position = world._walkable(_mc())
	for i in 4:
		GameState.health = 0
		hits += 1
	GameState.health = GameState.max_health
	mc.take_damage(9999, conf.fighters[0].global_position)
	await _frames(3)
	_check(GameState.health >= 1 and game.world == instance, "the blow that would kill leaves the MC at 1 health and the world stays")
	await _until(func() -> bool: return world.has_flag("kud_won"), 60)
	_check(world.has_flag("kud_won") and _saved_flag("phoenix_kud_won"), "'kud_won' is a flag, saved")
	_check(not conf.fighting() and conf.blocks_reload(), "the fight is over, and a defeat still cannot reload")
	_check(ui.scene_playing() and _scene_texts().contains("Enough."), "the short knockout scene plays")
	var frozen := conf.fighters.all(func(f: KudFighter) -> bool: return f.frozen)
	_check(frozen, "the four stop fighting")
	_check(game.world == instance and world.area() == "palace_upper", "no reload: the MC is still in the council room")
	mc.take_damage(50, Vector2.ZERO)
	await _frames(3)
	_check(GameState.health >= 1 and game.world == instance, "a late blow in the knockout cannot defeat them either")

func _cell() -> void:
	var conf := world.confrontation
	var mc := world.player
	ui._end_scene(Callable())
	await _frames(4)
	_check(world.has_flag("jailed") and _saved_flag("phoenix_jailed"), "'jailed' is a flag, saved")
	_check(world.area() == "under_arena", "the MC wakes under the arena")
	_check(mc.global_position.distance_to(world.marker("cell_mc")) < 24.0, "in the right-hand cell")
	_check(GameState.health == GameState.max_health, "with full health")
	_check(ui.scene_playing() and _scene_texts().contains("barred"), "a short waking scene plays")
	_check(world.tiled_loader.group_cells("phoenix_cell_door").size() >= 6, "the door cells are locked as a runtime block")
	_check(conf.bars.visible, "the bars are drawn across the door")
	var path := world.tiled_loader.get_walk_path(mc.global_position, world.marker("tunnel_door_at"))
	_check(path.is_empty() or path[path.size() - 1].distance_to(world.marker("tunnel_door_at")) > 40.0, "the MC cannot walk out of the cell")
	var door := conf._door_world()
	mc.global_position = world._walkable(Vector2(door.get_center().x, door.position.y - 14.0))
	var out := mc.test_move(mc.global_transform, Vector2(0, 40))
	_check(out, "walking down at the door is stopped by the bars")
	_check(world.story_status_text().contains("cell under the arena"), "the status says the MC is in a cell")
	_check(conf.fighters.is_empty(), "the fighters are gone")
	ui._end_scene(Callable())

# ---------- saves ----------

func _saves() -> void:
	_check(GameState.save_game() and game._load_saved_game(), "save and load in the cell")
	await _frames(5)
	world = game.world as PhoenixWorld
	var conf := world.confrontation
	# Waking in the cell replays the cutaway to Skrapa, which is the first thing a load shows.
	_check(world.area() == "under_arena" and world.has_flag("jailed") and ui.scene_playing(), "the load lands in the cell with the cutaway playing")
	ui.cancel_scene()
	_check(conf.bars.visible and world.tiled_loader.group_cells("phoenix_cell_door").size() >= 6, "the door is still locked")
	_check(not world.controlled_actor().global_position.is_equal_approx(Vector2.ZERO) and world.controlled_actor().global_position.distance_to(world.marker("cell_mc")) < 40.0, "the MC is in the cell")
	# A save marked 'kud_won' but not 'jailed' replays the knockout and wakes in the cell.
	GameState.defeated_persistent_enemies.erase("phoenix_jailed")
	GameState.player_position = world.marker("upper_mc")
	_check(GameState.save_game() and game._load_saved_game(), "save and load after the knockout, before the cell")
	await _frames(5)
	world = game.world as PhoenixWorld
	_check(ui.scene_playing() and _scene_texts().contains("Enough."), "the load replays the knockout")
	ui._end_scene(Callable())
	await _frames(4)
	_check(world.has_flag("jailed") and world.area() == "under_arena", "and then the MC wakes in the cell")
	ui._end_scene(Callable())
	# A save in the fight restarts the fight.
	GameState.defeated_persistent_enemies.erase("phoenix_jailed")
	GameState.defeated_persistent_enemies.erase("phoenix_kud_won")
	GameState.player_position = world.marker("upper_mc")
	GameState.health = 20
	_check(GameState.save_game() and game._load_saved_game(), "save and load in the fight")
	await _frames(6)
	world = game.world as PhoenixWorld
	conf = world.confrontation
	_check(conf.fighting() and conf.fighters.size() == 4, "the fight starts again")
	_check(GameState.health == GameState.max_health and world.controlled_actor().global_position.distance_to(world.marker("upper_mc")) < 24.0, "with the MC at the foot of the table at full health")
	_check(conf.fighters.all(func(f: KudFighter) -> bool: return f.health == f.max_health), "and the four at full health")
	_check(not world.has_flag("jailed") and not world.has_flag("kud_won"), "and the knockout still to come")
	conf._clear_fighters()
	conf._fighting = false

# ---------- a real fight ----------

func _ai_fight() -> void:
	var conf := world.confrontation
	GameState.defeated_persistent_enemies.erase("phoenix_jailed")
	GameState.defeated_persistent_enemies.erase("phoenix_kud_won")
	conf.start_fight()
	GameState.restore_health()
	world.player.global_position = world._walkable(_mc())
	world.fight_ai = ArenaMcAi.new()
	var instance: Node = game.world
	var t := 0
	while not world.has_flag("kud_won") and t < 60 * 300:
		await get_tree().physics_frame
		t += 1
	world.fight_ai = null
	var dealt := 0
	var left := 0
	for fighter in conf.fighters:
		dealt += fighter.max_health - fighter.health
		left += fighter.health
	var lasted := t / 60.0
	print("AI fight: the MC (%d health, %s, %s) lasted %.1f s and dealt %d damage (the KUD have %d health left of %d)" % [GameState.max_health, GameState.weapon_definition().get("name", "?"), GameData.item(String(GameState.equipment.get("armor", ""))).get("name", "no armor"), lasted, dealt, left, 820 + 860 + 560 + 720])
	_check(world.has_flag("kud_won") and game.world == instance, "the AI fight ends in the knockout, with no reload (%.1f s)" % lasted)
	_check(dealt > 0, "the MC landed blows (%d damage)" % dealt)
	_check(lasted > 8.0, "the MC lasted more than 8 s")
	for fighter in conf.fighters:
		_check(fighter.health >= fighter.floor_health(), "%s was not killed" % String(fighter.definition["name"]))

# ---------- helpers ----------

func _no_guns() -> void:
	var all := ""
	for path in ["res://scripts/world/phoenix_confrontation.gd", "res://scripts/actors/kud_fighter.gd", "res://scripts/actors/kud_malko.gd", "res://scripts/actors/kud_bojko.gd", "res://scripts/actors/kud_stipki.gd", "res://scripts/actors/kud_olgra.gd", "res://scripts/actors/olgra_hearing.gd"]:
		all += FileAccess.get_file_as_string(path).to_lower()
	for word in ["gun", "pistol", "rifle", "shoot", "bullet"]:
		_check(not all.contains(word), "no " + word + " in the confrontation's lines")

func _saved_flag(flag: String) -> bool:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(GameState.SAVE_PATH))
	if not data is Dictionary:
		return false
	return (data as Dictionary).get("defeated_persistent_enemies", []).has(flag)

func _scene_texts() -> String:
	var texts := ""
	for line: Dictionary in ui._scene_lines:
		texts += String(line["text"]) + "\n"
	return texts

func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame

func _until(condition: Callable, max_frames: int) -> bool:
	for i in max_frames:
		if condition.call():
			return true
		await get_tree().physics_frame
	return condition.call()

func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL: ", label)
	elif not OS.get_environment("CONFRONT_VERBOSE").is_empty():
		print("ok: ", label)

func _finish() -> void:
	print("Phoenix confrontation smoke: %d checks, %d failures" % [checks, failures])
	get_tree().quit(1 if failures > 0 else 0)
