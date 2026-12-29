class_name Player
extends CharacterBody2D

signal prompt_changed(text: String)
signal position_changed(position: Vector2)
signal respawned
## Emitted with "evade", "combo", "repeat", "phase_strike", "ground_trap",
## "ground_wave" or "ground_wall" when that glitch move starts (not when it is refused). The Lasta training drills listen to it.
signal glitch_move_used(move: String)
## Emitted when the copy left by Repeat strikes: `target` is what its blow (or
## its arrow) hit, or null for a swing at nothing; `from` is where the copy
## stands.
signal repeat_struck(target: Node2D, from: Vector2)

const SPEED := 90.0
const INTERACTION_DISTANCE := 31.0
const RESPAWN_POSITION := Vector2(838, 1388)

var facing := Vector2.DOWN
var map_bounds := Rect2(0, 0, 640, 368)
var respawn_position := RESPAWN_POSITION
var respawn_location_name := "Paprika village"
## Replaces the usual "woke up safely" notice when it is not empty, for places
## where being downed does not end safely, such as a ship under attack.
var respawn_notice := ""
var _sprite: Sprite2D
var _armor_overlay: Sprite2D
var _held_mine_icon: Sprite2D
var _attack_cooldown := 0.0
var _invulnerability := 0.0
## Two taps of one direction this close together are a double tap.
const DOUBLE_TAP_SECONDS := 0.25
var _shift_alone := false
var _last_tap := ""
var _last_tap_at := -10.0
var _position_report_timer := 0.0
var _prompt_scan_timer := 0.0
var _current_interactable: Node2D
var _last_prompt := ""
var _built := false
var _holding_field_mine := false
var damage_scale := 1.0
var _costume_texture_path := ""
var _brine_eye: ColorRect
## Glitching (see GameData.GLITCH). The meter starts full and refills over time;
## Evade and Combo spend it. It is not saved.
var glitch_meter: float = float(GameData.GLITCH.meter_max)
## The share of GLITCH.refill_per_second the meter refills at, and the seconds
## left until it is back to 1. Gregorio's Brine Cutter lowers it
## (slow_glitch_refill); the HUD shows the meter in red meanwhile.
var _refill_share := 1.0
var _refill_slow_left := 0.0
## Seconds of Evade left. While it runs no hit lands and other bodies pass
## through the MC (his collision layer is 0); walls still block him.
var _evade_left := 0.0
var _layer_before_evade := 2
## A Combo in progress: strikes still to come, the index of the next one, and
## the time until it.
var _combo_strikes_left := 0
var _combo_index := 0
var _combo_wait := 0.0
var _glitch_short_notice := 0.0
## Glitching II. The last attack, which Repeat can copy while
## _repeat_window_left runs: where it was made, the way the MC faced, and what
## it was (GlitchEcho.strike reads it).
var _last_blow := {}
var _repeat_window_left := 0.0
## Seconds left in which the next blow is a Phase Strike, and the cyan blade
## shown meanwhile.
var _phase_left := 0.0
var _phase_blade: Line2D
## HeeMob's glove has pulled his weapon out of his hands (HeemobBoss.DroppedWeapon): he can't
## attack until he picks it up. What he owns and has equipped stays as it is.
var disarmed := false
## A Lasta drill sets this to "repeat" while it teaches Repeat, so Z works
## before the move is learned.
var glitch_practice := ""
## Seconds left before each Glitching III move can be used again.
var _ground_cooldowns := {"ground_trap": 0.0, "ground_wave": 0.0, "ground_wall": 0.0}
## The Glitching III moves and their input actions.
## The marker of a Ground Trap being aimed (F held), or null.
var _trap_aim: GroundAim
## The outline of a Ground Wall being placed (B held past wall_aim_delay), or null.
var _wall_aim: GroundAim
## True from B pressed until it is let go or its outline shows; how long it has
## been held.
var _wall_pending := false
var _wall_held := 0.0
## The same for Ground Wave on Y: held past wall_aim_delay it becomes a snake
## wave the player steers while Y stays down.
var _snake: GroundGlitch
var _wave_pending := false
var _wave_held := 0.0
const GROUND_KEYS := {"glitch_trap": "ground_trap", "glitch_wave": "ground_wave", "glitch_wall": "ground_wall"}

func configure(texture_path: String, spawn_position: Vector2, bounds: Rect2) -> void:
	global_position = spawn_position
	map_bounds = bounds
	_build(texture_path)

func _ready() -> void:
	add_to_group("player")
	add_to_group("party_target")
	if not _built:
		_build("res://art/concepts/source/player.png")
	GameState.equipment_changed.connect(_refresh_appearance)
	GameState.military_changed.connect(_refresh_appearance)
	_refresh_appearance()

func _build(texture_path: String) -> void:
	if _built:
		return
	_built = true
	collision_layer = 2
	collision_mask = 1 | 16
	_sprite = Sprite2D.new()
	_sprite.name = "Sprite"
	_sprite.texture = load(texture_path) as Texture2D
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.centered = false
	if _sprite.texture != null:
		_sprite.position = Vector2(-_sprite.texture.get_width() * 0.5, -_sprite.texture.get_height() + 2)
	add_child(_sprite)
	_armor_overlay = Sprite2D.new()
	_armor_overlay.name = "ArmorOverlay"
	_armor_overlay.position = _sprite.position
	_armor_overlay.centered = false
	_armor_overlay.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_armor_overlay.visible = false
	add_child(_armor_overlay)
	# After the merge with the Voice the MC's eye turns white. Every player
	# sprite has its eye at pixel (8, 6).
	_brine_eye = ColorRect.new()
	_brine_eye.name = "BrineEye"
	_brine_eye.color = Color(0.94, 0.98, 1.0)
	_brine_eye.size = Vector2.ONE
	_brine_eye.position = _sprite.position + Vector2(8, 6)
	_brine_eye.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_brine_eye.visible = false
	add_child(_brine_eye)
	_held_mine_icon = Sprite2D.new()
	_held_mine_icon.name = "HeldPracticeMine"
	_held_mine_icon.texture = load("res://assets/art/space_military_base/station_mine_icon.png") as Texture2D
	_held_mine_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_held_mine_icon.centered = false
	_held_mine_icon.position = Vector2(-4, -31)
	_held_mine_icon.z_index = 10
	_held_mine_icon.visible = false
	add_child(_held_mine_icon)
	var collision := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(8, 6)
	collision.shape = shape
	collision.position = Vector2(0, -3)
	add_child(collision)
	var camera := Camera2D.new()
	camera.name = "Camera"
	camera.position = Vector2(0, -24)
	camera.position_smoothing_enabled = false
	camera.limit_left = int(map_bounds.position.x)
	camera.limit_top = int(map_bounds.position.y)
	camera.limit_right = int(map_bounds.end.x)
	camera.limit_bottom = int(map_bounds.end.y)
	camera.limit_smoothed = false
	add_child(camera)

func _physics_process(delta: float) -> void:
	_attack_cooldown = maxf(0.0, _attack_cooldown - delta)
	glitch_meter = minf(glitch_meter_max(), glitch_meter + glitch_refill_per_second() * delta)
	if _refill_slow_left > 0.0:
		_refill_slow_left -= delta
		if _refill_slow_left <= 0.0:
			_refill_slow_left = 0.0
			_refill_share = 1.0
	_glitch_short_notice = maxf(0.0, _glitch_short_notice - delta)
	if _evade_left > 0.0:
		_evade_left -= delta
		if _evade_left <= 0.0:
			_end_evade()
	_repeat_window_left = maxf(0.0, _repeat_window_left - delta)
	for move in _ground_cooldowns:
		_ground_cooldowns[move] = maxf(0.0, float(_ground_cooldowns[move]) - delta)
	if _phase_left > 0.0:
		_phase_left -= delta
		if _phase_left <= 0.0:
			_end_phase_strike()
		elif _phase_blade != null:
			_phase_blade.visible = int(_phase_left * 20.0) % 3 != 0
			_phase_blade.points = PackedVector2Array([facing * 4.0 + Vector2(0, -7), facing * 13.0 + Vector2(0, -7)])
	if _combo_strikes_left > 0:
		_combo_wait -= delta
		if _combo_wait <= 0.0:
			_combo_strike()
	_invulnerability = maxf(0.0, _invulnerability - delta)
	_prompt_scan_timer -= delta
	if _prompt_scan_timer <= 0.0:
		_prompt_scan_timer = 0.10
		_update_nearest_interactable()
	var world := get_parent().get_parent() as GameWorld
	if ground_aiming() and (_ui_is_open() or KizaruSeal.stops(self) or (world != null and world.controlled_actor() != self)):
		cancel_ground_aims()
	if _wave_pending:
		_wave_held += delta
		if _wave_held >= float(GameData.GLITCH.wall_aim_delay):
			_start_snake()
	if _wall_pending:
		_wall_held += delta
		if _wall_held >= float(GameData.GLITCH.wall_aim_delay):
			_begin_wall_aim()
	if world != null and world.drive_player_body(self, delta):
		pass
	elif world != null and GameState.squad_deployed and GameState.controlled_member_id != "player":
		world.step_squad_actor(self, delta)
	else:
		if _ui_is_open():
			velocity = Vector2.ZERO
			return
		var input_direction := Input.get_vector("move_left", "move_right", "move_up", "move_down")
		if steering_wave():
			_snake.steer = input_direction
			velocity = Vector2.ZERO
			z_index = 100 + int(global_position.y)
			return
		if aiming_trap() or placing_wall():
			_step_ground_aim(_trap_aim if aiming_trap() else _wall_aim, float(GameData.GLITCH.trap_reach if aiming_trap() else GameData.GLITCH.wall_reach), input_direction, delta)
			velocity = Vector2.ZERO
			z_index = 100 + int(global_position.y)
			return
		var training_run := GameState.current_planet == "station" and String(GameState.military_stage) == "run"
		var sprinting := training_run and Input.is_action_pressed("station_sprint")
		velocity = input_direction * (SPEED * 1.55 if sprinting else SPEED) * GameState.move_speed_scale()
		if is_phasing():
			velocity *= float(GameData.GLITCH.evade_speed_share)
		if world != null:
			velocity *= world.movement_factor(global_position, self)
		if input_direction.length_squared() > 0.01:
			facing = _cardinal(input_direction)
		move_and_slide()
		global_position.x = clampf(global_position.x, map_bounds.position.x + 6, map_bounds.end.x - 6)
		global_position.y = clampf(global_position.y, map_bounds.position.y + 8, map_bounds.end.y - 6)
	z_index = 100 + int(global_position.y)
	_position_report_timer -= delta
	if _position_report_timer <= 0.0:
		_position_report_timer = 0.5
		GameState.player_position = global_position
		position_changed.emit(global_position)

func _unhandled_input(event: InputEvent) -> void:
	# Escape while aiming a ground move cancels it instead of pausing.
	if ground_aiming() and event.is_action_pressed("pause"):
		cancel_ground_aims()
		get_viewport().set_input_as_handled()
		return
	if (_wave_pending or steering_wave()) and event.is_action_released("glitch_wave"):
		if _ui_is_open() or get_tree().paused:
			cancel_wave_aim()
		else:
			release_wave()
		get_viewport().set_input_as_handled()
		return
	if aiming_trap() and event.is_action_released("glitch_trap"):
		if _ui_is_open() or get_tree().paused:
			cancel_trap_aim()
		else:
			release_trap_aim()
		get_viewport().set_input_as_handled()
		return
	if (_wall_pending or placing_wall()) and event.is_action_released("glitch_wall"):
		if _ui_is_open() or get_tree().paused:
			cancel_wall_aim()
		else:
			release_wall()
		get_viewport().set_input_as_handled()
		return
	if _ui_is_open() or get_tree().paused:
		return
	var world := get_parent().get_parent() as GameWorld
	var active: CharacterBody2D = world.controlled_actor() if world != null else self
	# In the dream only walking and talking work.
	if world != null and world.has_method("only_walk_and_talk") and world.call("only_walk_and_talk") and not event.is_action_pressed("interact"):
		return
	if event is InputEventKey and _glitch_chord(event as InputEventKey, active, world):
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("interact"):
		_update_nearest_interactable()
		if is_instance_valid(_current_interactable) and _current_interactable.has_method("interact"):
			_current_interactable.interact(active)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("attack"):
		if active == self and _holding_field_mine and world != null and world.has_method("place_field_mine"):
			world.call("place_field_mine")
		elif active == self and GameState.military_trap_equipped:
			if world != null and world.has_method("place_practice_mine"):
				world.call("place_practice_mine")
			else:
				GameState.notify("Toy practice mine placement is only available outside at the station.")
		elif active == self:
			_attack()
		elif world != null:
			world.attack_as(active)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("davor_cut") and GameState.knows_davor_cut():
		if active is DonatFighter:
			(active as DonatFighter).davor_cut()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("switch_weapon"):
		if active == self and GameState.cycle_weapon():
			if _holding_field_mine:
				hold_field_mine(false)
			if GameState.military_trap_equipped:
				GameState.military_equip_practice_mine(false)
		get_viewport().set_input_as_handled()
	elif _ground_action(event) != "":
		# Glitching III is the MC's own; in a companion's body these do nothing.
		if active == self:
			var action := _ground_action(event)
			# Ground Trap is aimed while F is held and springs when it is let go.
			if action == "glitch_trap":
				if aiming_trap():
					release_trap_aim()
				else:
					begin_trap_aim()
			# Ground Wall: a tap raises it ahead, a longer hold places it.
			elif action == "glitch_wall":
				if _wall_pending or placing_wall():
					release_wall()
				else:
					press_wall()
			# Ground Wave: a tap sends it ahead, a longer hold aims it.
			elif action == "glitch_wave":
				if _wave_pending or steering_wave():
					release_wave()
				else:
					press_wave()
			else:
				_glitch_key(action, active)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("glitch_repeat") or event.is_action_pressed("glitch_phase"):
		_glitch_key("glitch_repeat" if event.is_action_pressed("glitch_repeat") else "glitch_phase", active)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("glitch_evade") or event.is_action_pressed("glitch_combo") or event.is_action_pressed("glitch_dash"):
		_glitch_key("glitch_evade" if event.is_action_pressed("glitch_evade") else ("glitch_combo" if event.is_action_pressed("glitch_combo") else "glitch_dash"), active)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("use_food"):
		for food_id in ["bread", "stew", "rye_bread", "berry_pie", "smoked_fish", "olive_bread", "fish_stew", "citrus", "kelp_broth", "shellfish_stew", "greenhouse_salad", "dock_dumplings", "copper_pot_roast", "grilled_langoustines", "dried_figs", "toast", "burek", "cevapi", "bandage"]:
			if active == self and GameState.use_food(food_id):
				break
			if active is Villager and GameState.heal_recruit(active.villager_id, food_id):
				break
		get_viewport().set_input_as_handled()

## The glitch moves on Shift and Ctrl, beside their own keys (X, C, Z, G):
## - Shift + Space: Combo (X). Shift pressed just after a blow, while Repeat
##   can still copy it (can_repeat), in the MC's own body: Repeat (Z).
## - Ctrl + Space: Phase Strike (G) and the blow at once. Ctrl + a direction:
##   Evade (C).
## - Shift tapped on its own (let go before any other key), or the same
##   direction tapped twice within DOUBLE_TAP_SECONDS: the body's own move,
##   glitch_dash (Donat's Dash, Opto's shield, Davor's leap).
## In the station run drill Shift is the sprint, so it does nothing else there.
## True when the key was used here.
func _glitch_chord(key: InputEventKey, active: CharacterBody2D, world: GameWorld) -> bool:
	var training_run := GameState.current_planet == "station" and String(GameState.military_stage) == "run"
	if key.physical_keycode == KEY_SHIFT or key.keycode == KEY_SHIFT:
		if training_run:
			return false
		if key.pressed and not key.echo:
			if active == self and can_repeat() and GameState.knows_glitch_move("repeat"):
				_shift_alone = false
				glitch_repeat()
			else:
				_shift_alone = true
		elif not key.pressed and _shift_alone:
			_shift_alone = false
			_glitch_key("glitch_dash", active)
		return true
	if not key.pressed or key.echo:
		return false
	_shift_alone = false
	var direction := ""
	for action in ["move_left", "move_right", "move_up", "move_down"]:
		if key.is_action(action):
			direction = action
	var attack := key.is_action("attack")
	if key.shift_pressed and not training_run and attack:
		_glitch_key("glitch_combo", active)
		return true
	if key.ctrl_pressed and (attack or direction != ""):
		if attack:
			_glitch_key("glitch_phase", active)
			if active == self:
				_attack()
			elif world != null:
				world.attack_as(active)
		else:
			_glitch_key("glitch_evade", active)
		return attack
	if direction == "" or key.shift_pressed or key.ctrl_pressed or key.alt_pressed:
		return false
	var now := Time.get_ticks_msec() / 1000.0
	if direction == _last_tap and now - _last_tap_at <= DOUBLE_TAP_SECONDS:
		_last_tap = ""
		_glitch_key("glitch_dash", active)
	else:
		_last_tap = direction
		_last_tap_at = now
	return false

## Runs the glitch move `move` (an input action name) in the body the player
## controls.
func _glitch_key(move: String, active: CharacterBody2D) -> void:
	if GROUND_KEYS.has(move):
		if active == self:
			glitch_ground(String(GROUND_KEYS[move]))
		return
	if move in ["glitch_repeat", "glitch_phase"]:
		# Glitching II is the MC's own. A companion's body with a move of that
		# name (Olgra's Chat Overflow and Ear to the wall) gets the key; the
		# other companions have none (Opto reads G and Z in his own _input).
		if active == self:
			if move == "glitch_repeat":
				glitch_repeat()
			else:
				glitch_phase_strike()
		elif active != null and active.has_method(move):
			active.call(move)
		return
	if active == self:
		# Dash is Donat's own move; in the MC's body it does nothing.
		if move == "glitch_evade":
			glitch_evade()
		elif move == "glitch_combo":
			glitch_combo()
	elif active != null and active.has_method(move):
		active.call(move)
	elif move == "glitch_dash" and active != null and active.has_method("raise_shield"):
		# Opto's own move is his shield.
		active.call("raise_shield")
	elif move == "glitch_dash" and active != null and active.has_method("controlled_leap"):
		# Davor has no Dash; his own move is his leap.
		active.call("controlled_leap")

func _attack(preferred_target: Node2D = null) -> void:
	if _attack_cooldown > 0.0 or is_comboing() or _empty_handed():
		return
	var weapon := GameState.weapon_definition()
	if weapon.is_empty():
		GameState.notify("Equip a weapon before attacking.")
		return
	var attack_damage := GameState.brine_damage(GameData.weapon_damage(weapon))
	var reach := float(weapon.get("reach", 24.0))
	_attack_cooldown = _weapon_cooldown(weapon)
	var phased := _take_phase_strike()
	if bool(weapon.get("ranged", false)):
		_remember_arrow(_fire_arrow(reach, phased))
	else:
		var target := preferred_target if preferred_target != null else _nearest_damageable(reach)
		if target != null and global_position.distance_to(target.global_position) <= reach:
			land_blow(target, attack_damage, global_position, phased)
		_show_melee_swing(reach, phased)
		_remember_blow({"ranged": false, "damage": attack_damage, "reach": reach, "phased": phased})

## True when `point` lies in the strip Davor's Cut goes through, from `origin` towards `toward`.
static func in_cut(origin: Vector2, toward: Vector2, point: Vector2) -> bool:
	var offset := point - origin
	var ahead := offset.dot(toward)
	return ahead > 0.0 and ahead <= float(GameData.DAVOR_CUT.reach) and absf(offset.cross(toward)) <= float(GameData.DAVOR_CUT.half_width)

## A thin white line from `origin` along `facing`, there at once and gone at once.
static func show_cut(world: Node, origin: Vector2, facing: Vector2) -> void:
	GameAudio.play("swing")
	var from := origin + facing * 6.0 + Vector2(0, -7)
	var to := origin + facing * float(GameData.DAVOR_CUT.reach) + Vector2(0, -7)
	for look: Array in [[7.0, Color(0.72, 0.84, 1.0, 0.45)], [2.0, Color.WHITE]]:
		var line := Line2D.new()
		line.width = look[0]
		line.default_color = look[1]
		line.points = PackedVector2Array([from, from.lerp(to, 0.5), to])
		var taper := Curve.new()
		for point: Vector2 in [Vector2(0, 0.2), Vector2(0.6, 1), Vector2(1, 0)]:
			taper.add_point(point)
		line.width_curve = taper
		line.z_index = 950
		world.add_child(line)
		var tween := line.create_tween()
		tween.tween_property(line, "modulate:a", 0.0, 0.22)
		tween.tween_callback(line.queue_free)

## True, with a notice, while his weapon lies on the floor.
func _empty_handed() -> bool:
	if disarmed:
		_attack_cooldown = 0.4
		GameState.notify("Your weapon is on the floor. Walk over it to pick it up.")
	return disarmed

## The weapon's cooldown, shortened after Davor's drills.
func _weapon_cooldown(weapon: Dictionary) -> float:
	return float(weapon.get("cooldown", 0.5)) / GameState.attack_speed_scale()

## Looses one arrow the way the MC faces. A paid arrow is used up.
func _fire_arrow(reach: float, phased: bool = false) -> Projectile:
	GameAudio.play("bow")
	var projectile := Projectile.new()
	get_parent().add_child(projectile)
	projectile.configure(global_position + facing * 10.0 + Vector2(0, -7), facing, GameState.brine_damage(GameState.fire_arrow_damage()), 190.0, reach, true)
	if GameState.last_fired_arrow == "fire_arrow":
		var bolt := GameData.item("fire_arrow")
		projectile.set_blast(GameState.brine_damage(int(bolt["blast_damage"])), float(bolt["blast_radius"]))
	projectile.phased = phased
	return projectile

## Deals `amount` to `target` as a blow from `from`. A phased blow (Phase
## Strike) goes through armor and Dvornik's plate in full: GameData.phased_blow
## is true for the length of the call.
static func land_blow(target: Node, amount: int, from: Vector2, phased: bool) -> void:
	GameData.phased_blow = phased
	target.take_damage(amount, from)
	GameData.phased_blow = false

## Keeps an arrow just fired for Repeat: the copy fires one with the same
## damage and burst, and takes nothing from the pack.
func _remember_arrow(projectile: Projectile) -> void:
	_remember_blow({"ranged": true, "damage": projectile.damage, "reach": projectile.max_distance, "blast_damage": projectile.blast_damage, "blast_radius": projectile.blast_radius, "phased": projectile.phased})

func _remember_blow(blow: Dictionary) -> void:
	blow["at"] = global_position
	blow["facing"] = facing
	_last_blow = blow
	_repeat_window_left = float(GameData.GLITCH.repeat_window)

## True while Repeat can still copy the last attack.
func can_repeat() -> bool:
	return _repeat_window_left > 0.0 and not _last_blow.is_empty()

## Repeat (Glitching II). Right after an attack, a see-through cyan copy of the
## MC stays where the attack was made and makes it again
## GLITCH.repeat_delay seconds later (GlitchEcho); the MC is free to move.
## Returns false if the move is unknown, there is no attack to copy, or the
## meter is short.
func glitch_repeat() -> bool:
	if not (GameState.knows_glitch_move("repeat") or glitch_practice == "repeat") or KizaruSeal.stops(self):
		return false
	if not can_repeat():
		if _glitch_short_notice <= 0.0:
			_glitch_short_notice = 1.0
			GameState.notify("Repeat copies an attack: press Z or Shift just after one.")
		return false
	if not _spend_glitch(float(GameData.GLITCH.repeat_cost)):
		return false
	var blow := _last_blow
	_last_blow = {}
	_repeat_window_left = 0.0
	GlitchEcho.leave(self, _sprite, blow)
	glitch_move_used.emit("repeat")
	KizaruSeal.power_used(self, "repeat")
	return true

## Phase Strike (Glitching II). For GLITCH.phase_seconds the weapon flickers
## cyan; the next blow in that time (a strike, a combo's first strike or an
## arrow) goes through armor and shields in full.
func glitch_phase_strike() -> bool:
	if not GameState.knows_glitch_move("phase_strike") or phase_strike_ready() or KizaruSeal.stops(self):
		return false
	if not _spend_glitch(float(GameData.GLITCH.phase_strike_cost)):
		return false
	_phase_left = float(GameData.GLITCH.phase_seconds)
	if _phase_blade == null:
		_phase_blade = Line2D.new()
		_phase_blade.name = "PhaseBlade"
		_phase_blade.width = 2.0
		_phase_blade.default_color = GlitchFx.CYAN
		_phase_blade.z_index = 951
		add_child(_phase_blade)
	_phase_blade.points = PackedVector2Array([facing * 4.0 + Vector2(0, -7), facing * 13.0 + Vector2(0, -7)])
	_phase_blade.visible = true
	glitch_move_used.emit("phase_strike")
	KizaruSeal.power_used(self, "phase_strike")
	return true

## The Glitching III input action `event` presses ("glitch_trap", ...), or ""
## if it presses none or the MC does not know that move. F and B are other
## worlds' keys too (Iskra's Banishing arrow, Ambar's ice order), so they are
## left to the world until the move is learned.
func _ground_action(event: InputEvent) -> String:
	for action: String in GROUND_KEYS:
		if InputMap.has_action(action) and event.is_action_pressed(action):
			var move := String(GROUND_KEYS[action])
			if GameState.knows_glitch_move(move) or glitch_practice == move:
				return action
	return ""

## Runs the Glitching III move `move` ("ground_trap", "ground_wave" or
## "ground_wall"). They are the MC's own moves, used in his own body on any
## world. Each costs meter and then has a cooldown (GameData.GLITCH). Returns
## false if the move is unknown, sealed, cooling down, or the meter is short.
## Ground Trap springs at `at` (global), or trap_aim_start ahead of the MC when
## `at` is Vector2.INF; with F the player aims it (begin_trap_aim). Ground Wall
## stands with its middle at `at`, or wall_distance ahead of the MC; with B
## held the player places it (press_wall). Ground Wave runs along `toward`,
## or the way the MC faces when it is zero; with Y held the player steers it
## as a snake (press_wave).
func glitch_ground(move: String, at: Vector2 = Vector2.INF, toward: Vector2 = Vector2.ZERO) -> bool:
	if not _ground_usable(move):
		return false
	var short := move.trim_prefix("ground_")
	if not _spend_glitch(float(GameData.GLITCH[short + "_cost"])):
		return false
	_ground_cooldowns[move] = float(GameData.GLITCH[short + "_cooldown"])
	var holder := get_parent()
	match move:
		"ground_trap":
			if at == Vector2.INF:
				at = global_position + facing * float(GameData.GLITCH.trap_aim_start)
			GroundGlitch.trap(holder, at, self)
		"ground_wave":
			var weapon := GameState.weapon_definition()
			var amount := GameState.brine_damage(int(GameData.GLITCH.wave_damage) + roundi(GameData.weapon_damage(weapon) * float(GameData.GLITCH.wave_weapon_share)))
			var line := facing if toward.length_squared() < 0.01 else toward.normalized()
			GroundGlitch.wave(holder, global_position + line * 8.0, line, amount, self)
		"ground_wall":
			var world := get_parent().get_parent()
			var loader: TiledLoader = world.get("tiled_loader") as TiledLoader if world != null else null
			# `at` is the wall's middle; GroundGlitch.wall takes the point it stands
			# wall_distance in front of.
			var from_point := global_position if at == Vector2.INF else at - facing * float(GameData.GLITCH.wall_distance)
			var shape := wall_shape(from_point + facing * float(GameData.GLITCH.wall_distance))
			GroundGlitch.wall(holder, from_point, facing, loader, self, float(shape["seconds"]), int(shape["cells"]))
	glitch_move_used.emit(move)
	KizaruSeal.power_used(self, move)
	return true

## How many tiles a Ground Wall with its middle at `at` has and how long it stands. A world may set
## its own (`ground_wall_shape`): in the grain tunnels it closes the passage from side to side.
func wall_shape(at: Vector2) -> Dictionary:
	var world := get_parent().get_parent() if get_parent() != null else null
	if world != null and world.has_method("ground_wall_shape"):
		return world.call("ground_wall_shape", at, facing)
	return {"cells": int(GameData.GLITCH.wall_cells), "seconds": float(GameData.GLITCH.wall_seconds)}

## True when the MC can use the Glitching III move `move` now: known (or being
## practised), not sealed, not cooling down (with a notice) and enough meter
## for it (with a notice).
func _ground_usable(move: String) -> bool:
	if not _ground_cooldowns.has(move):
		return false
	if not (GameState.knows_glitch_move(move) or glitch_practice == move) or KizaruSeal.stops(self):
		return false
	if float(_ground_cooldowns[move]) > 0.0:
		if _glitch_short_notice <= 0.0:
			_glitch_short_notice = 1.0
			GameState.notify("%s is not ready (%.1f s)." % [move.capitalize(), float(_ground_cooldowns[move])])
		return false
	var cost := float(GameData.GLITCH[move.trim_prefix("ground_") + "_cost"])
	if glitch_meter < cost:
		return _spend_glitch(cost)
	return true

func aiming_trap() -> bool:
	return is_instance_valid(_trap_aim)

## F pressed: the trap marker appears trap_aim_start ahead of the MC. Nothing
## is spent until the trap springs (release_trap_aim). False when Ground Trap
## cannot be used now.
func begin_trap_aim() -> bool:
	if aiming_trap() or not _ground_usable("ground_trap"):
		return false
	_trap_aim = GroundAim.new()
	_trap_aim.by = self
	_trap_aim.move = "ground_trap"
	get_parent().add_child(_trap_aim)
	_trap_aim.global_position = global_position + facing * float(GameData.GLITCH.trap_aim_start)
	velocity = Vector2.ZERO
	return true

## F let go: the trap springs under the marker.
func release_trap_aim() -> bool:
	if not aiming_trap():
		return false
	var at := _trap_aim.global_position
	cancel_trap_aim()
	return glitch_ground("ground_trap", at)

## The marker goes without a trap: a panel opened, the seal, or the player left
## the MC's body.
func cancel_trap_aim() -> void:
	if is_instance_valid(_trap_aim):
		_trap_aim.queue_free()
	_trap_aim = null

## One step of aiming `aim`: the movement keys move it, no further than `reach`
## from the MC, and the MC turns to face it.
func _step_ground_aim(aim: GroundAim, reach: float, input_direction: Vector2, delta: float) -> void:
	var at := aim.global_position + input_direction * float(GameData.GLITCH.trap_aim_speed) * delta
	var offset := at - global_position
	if offset.length() > reach:
		offset = offset.normalized() * reach
	aim.global_position = global_position + offset
	if offset.length_squared() > 4.0:
		facing = _cardinal(offset)

func placing_wall() -> bool:
	return is_instance_valid(_wall_aim)

## B pressed: starts counting how long it is held. Nothing is spent yet.
func press_wall() -> bool:
	if _wall_pending or placing_wall() or not _ground_usable("ground_wall"):
		return false
	_wall_pending = true
	_wall_held = 0.0
	return true

## B held past wall_aim_delay: the wall's outline shows where a tap would raise
## it, and the movement keys move it while the MC stands still.
func _begin_wall_aim() -> void:
	_wall_pending = false
	_wall_aim = GroundAim.new()
	_wall_aim.by = self
	_wall_aim.move = "ground_wall"
	get_parent().add_child(_wall_aim)
	_wall_aim.global_position = global_position + facing * float(GameData.GLITCH.wall_distance)
	velocity = Vector2.ZERO

## B let go: the wall rises ahead of the MC after a tap, or on its outline.
func release_wall() -> bool:
	if placing_wall():
		var at := _wall_aim.global_position
		cancel_wall_aim()
		return glitch_ground("ground_wall", at)
	if _wall_pending:
		cancel_wall_aim()
		return glitch_ground("ground_wall")
	return false

## True while any ground move is being aimed or its key is held for a hold.
func ground_aiming() -> bool:
	return aiming_trap() or _wall_pending or placing_wall() or _wave_pending or steering_wave()

func cancel_ground_aims() -> void:
	cancel_trap_aim()
	cancel_wall_aim()
	cancel_wave_aim()

## True while a snake wave runs and the player steers it (Y held).
func steering_wave() -> bool:
	return is_instance_valid(_snake) and _snake.snaking()

## Y pressed: starts counting how long it is held. Nothing is spent yet.
func press_wave() -> bool:
	if _wave_pending or steering_wave() or not _ground_usable("ground_wave"):
		return false
	_wave_pending = true
	_wave_held = 0.0
	return true

## Y held past wall_aim_delay: the snake wave starts out the way the MC faces,
## paid for now like any wave; the movement keys steer it while Y stays down.
func _start_snake() -> void:
	_wave_pending = false
	_wave_held = 0.0
	var short := "wave"
	if not _ground_usable("ground_wave") or not _spend_glitch(float(GameData.GLITCH[short + "_cost"])):
		return
	_ground_cooldowns["ground_wave"] = float(GameData.GLITCH.wave_cooldown)
	var weapon := GameState.weapon_definition()
	var amount := GameState.brine_damage(int(GameData.GLITCH.wave_damage) + roundi(GameData.weapon_damage(weapon) * float(GameData.GLITCH.wave_weapon_share)))
	_snake = GroundGlitch.snake(get_parent(), global_position + facing * 8.0, facing, amount, self)
	velocity = Vector2.ZERO
	glitch_move_used.emit("ground_wave")
	KizaruSeal.power_used(self, "ground_wave")

## Y let go: after a tap the wave runs the way the MC faces; a snake wave stops
## where its head is.
func release_wave() -> bool:
	if steering_wave():
		_snake.end_snake()
		_snake = null
		return true
	if _wave_pending:
		cancel_wave_aim()
		return glitch_ground("ground_wave")
	return false

## Escape, a panel, the seal or another body: a wave not yet sent is dropped
## with nothing spent; a snake wave stops where its head is.
func cancel_wave_aim() -> void:
	_wave_pending = false
	_wave_held = 0.0
	if is_instance_valid(_snake):
		_snake.end_snake()
	_snake = null

func cancel_wall_aim() -> void:
	_wall_pending = false
	_wall_held = 0.0
	if is_instance_valid(_wall_aim):
		_wall_aim.queue_free()
	_wall_aim = null

## Seconds before `move` (a Glitching III move) can be used again.
func ground_cooldown(move: String) -> float:
	return float(_ground_cooldowns.get(move, 0.0))

## True while a Phase Strike waits for its blow.
func phase_strike_ready() -> bool:
	return _phase_left > 0.0

## Uses up a waiting Phase Strike: true if this blow is phased.
func _take_phase_strike() -> bool:
	if not phase_strike_ready():
		return false
	_end_phase_strike()
	return true

func _end_phase_strike() -> void:
	_phase_left = 0.0
	if _phase_blade != null:
		_phase_blade.queue_free()
		_phase_blade = null

func glitch_meter_max() -> float:
	return float(GameData.GLITCH.meter_max)

## Takes up to `amount` from the glitch meter (never below 0) and returns what
## it took. Gregorio's Brine Cutter uses it.
func drain_glitch(amount: float) -> float:
	var taken := clampf(amount, 0.0, glitch_meter)
	glitch_meter -= taken
	return taken

## For `seconds` the meter refills at `share` of its usual rate. A new call
## replaces the old one, so a second hit restarts the time.
func slow_glitch_refill(share: float, seconds: float) -> void:
	_refill_share = clampf(share, 0.0, 1.0)
	_refill_slow_left = maxf(0.0, seconds)
	if _refill_slow_left <= 0.0:
		_refill_share = 1.0

## True while the meter refills more slowly than usual (slow_glitch_refill).
func glitch_refill_slowed() -> bool:
	return _refill_slow_left > 0.0

## How much the meter refills each second now.
func glitch_refill_per_second() -> float:
	return float(GameData.GLITCH.refill_per_second) * _refill_share

## True while Evade runs: hits do not land and bodies pass through.
func is_phasing() -> bool:
	return _evade_left > 0.0

func is_comboing() -> bool:
	return _combo_strikes_left > 0

## Evade (Glitching I). Returns false and does nothing if the MC has not learned
## it, has too little glitch, or is already phasing.
func glitch_evade() -> bool:
	if not GameState.knows_glitch_move("evade") or is_phasing() or KizaruSeal.stops(self):
		return false
	# Bojko's planted Heavy Lance holds everyone in its ring, Evade included.
	if HeavyLance.holds(self):
		if _glitch_short_notice <= 0.0:
			_glitch_short_notice = 1.0
			GameState.notify("The Heavy Lance holds you: you cannot Evade inside its ring.")
		return false
	if not _spend_glitch(float(GameData.GLITCH.evade_cost)):
		return false
	_evade_left = float(GameData.GLITCH.evade_seconds)
	_layer_before_evade = collision_layer
	collision_layer = 0
	GlitchFx.phase(self, _sprite, _evade_left)
	glitch_move_used.emit("evade")
	KizaruSeal.power_used(self, "evade")
	return true

func _end_evade() -> void:
	_evade_left = 0.0
	collision_layer = _layer_before_evade

## Combo (Glitching I). With a sword: GLITCH.combo_hits strikes in quick
## succession, each harder than the one before. With a bow: that many arrows in
## a row. The ordinary attack cooldown starts after the last one. The glitch
## look plays during it, but it gives no protection; only Evade does that.
func glitch_combo() -> bool:
	if not GameState.knows_glitch_move("combo") or is_comboing() or KizaruSeal.stops(self) or _empty_handed():
		return false
	if GameState.weapon_definition().is_empty():
		GameState.notify("Equip a weapon before attacking.")
		return false
	if not _spend_glitch(float(GameData.GLITCH.combo_cost)):
		return false
	_combo_strikes_left = int(GameData.GLITCH.combo_hits)
	_combo_index = 0
	_combo_wait = 0.0
	GlitchFx.phase(self, _sprite, _combo_strikes_left * float(GameData.GLITCH.combo_step_seconds) + 0.1)
	_combo_strike()
	glitch_move_used.emit("combo")
	KizaruSeal.power_used(self, "combo")
	return true

func _combo_strike() -> void:
	var weapon := GameState.weapon_definition()
	if weapon.is_empty() or disarmed:
		_combo_strikes_left = 0
		return
	var reach := float(weapon.get("reach", 24.0))
	var phased := _take_phase_strike()
	if bool(weapon.get("ranged", false)):
		_remember_arrow(_fire_arrow(reach, phased))
	else:
		var growth := 1.0 + float(GameData.GLITCH.combo_growth) * _combo_index
		var strike_damage := GameState.brine_damage(roundi(GameData.weapon_damage(weapon) * growth))
		var target := _nearest_damageable(reach)
		if target != null:
			land_blow(target, strike_damage, global_position, phased)
		_show_melee_swing(reach, phased)
		_remember_blow({"ranged": false, "damage": strike_damage, "reach": reach, "phased": phased})
	_combo_index += 1
	_combo_strikes_left -= 1
	_combo_wait = float(GameData.GLITCH.combo_step_seconds)
	if _combo_strikes_left == 0:
		_attack_cooldown = _weapon_cooldown(weapon)

## Takes `cost` from the meter if it holds that much. When it does not, says so
## at most once a second.
func _spend_glitch(cost: float) -> bool:
	if glitch_meter < cost:
		if _glitch_short_notice <= 0.0:
			_glitch_short_notice = 1.0
			GameState.notify("Not enough glitch.")
		return false
	glitch_meter -= cost
	return true

func _nearest_damageable(reach: float) -> Node2D:
	return nearest_damageable(get_tree(), global_position, facing, reach)

## The nearest visible damageable body within `reach` of `origin`, roughly in
## front (`facing`). Also used by the copy Repeat leaves. An invisible Cena
## (CenaBoss, in "unseen" and out of "damageable") is hit too when the swing
## goes where he is: nobody aims at him, but a blow there still lands. So is a
## Krizman under his potion (KrizmaniRockWorld).
static func nearest_damageable(tree: SceneTree, origin: Vector2, toward: Vector2, reach: float) -> Node2D:
	var best: Node2D
	var best_distance := reach + 0.01
	for node in strikeable(tree):
		var offset := node.global_position - origin
		var distance := offset.length()
		if distance <= best_distance and distance > 0.01 and toward.dot(offset.normalized()) >= 0.15:
			best = node
			best_distance = distance
	return best

## Everybody a blow can land on: the visible ones in "damageable", and the two kinds in "unseen".
static func strikeable(tree: SceneTree) -> Array[Node2D]:
	var candidates := tree.get_nodes_in_group("damageable")
	for unseen in tree.get_nodes_in_group("unseen"):
		if (unseen is CenaBoss or unseen is Krizman) and (unseen as Enemy).health > 0 and not candidates.has(unseen) and not ArenaTeams.is_own(tree, unseen):
			candidates.append(unseen)
	var out: Array[Node2D] = []
	for candidate in candidates:
		if candidate is Node2D and is_instance_valid(candidate) and (candidate as Node2D).is_visible_in_tree():
			out.append(candidate)
	return out

func _show_melee_swing(reach: float, phased: bool = false) -> void:
	GameAudio.play("swing")
	var line := Line2D.new()
	line.width = 3.0
	line.default_color = GlitchFx.CYAN if phased else (Color("9ed6b5") if GameState.equipment.get("weapon", "") == "tvrdium_sword" else Color(1.0, 0.80, 0.30, 0.9))
	line.points = PackedVector2Array([facing * 7.0 + Vector2(0, -7), facing * reach + Vector2(0, -7)])
	line.z_index = 950
	add_child(line)
	var tween := create_tween()
	tween.tween_property(line, "modulate:a", 0.0, 0.14)
	tween.tween_callback(line.queue_free)

func take_damage(raw_damage: int, source_position: Vector2 = Vector2.ZERO, bypass_armor: bool = false) -> void:
	if _invulnerability > 0.0 or GameState.health <= 0 or is_phasing() or OptoFighter.shielded(self):
		return
	raw_damage = OptoFighter.link_absorbs(self, raw_damage)
	if raw_damage <= 0:
		return
	# Tvrdium armor sends a quarter of every melee hit back to the attacker,
	# however much of the hit the armor stops, as spiked armor would. Hits that
	# go around armor are not returned, and neither are hits dodged by Evade or
	# landing during the short invulnerability after a hit.
	if not bypass_armor and String(GameState.equipment.get("armor", "")) == "tvrdium_armor":
		var attacker := GameState.tvrdium_attacker(get_tree(), source_position, ["damageable"])
		if attacker != null and attacker != self:
			attacker.take_damage(GameState.tvrdium_return(raw_damage), Vector2.ZERO)
	var applied := GameState.damage_player(roundi(raw_damage * damage_scale), bypass_armor)
	if applied <= 0:
		return
	GameAudio.play("hit")
	GameState.note_hit(self, source_position)
	_invulnerability = 0.65
	if _sprite != null:
		_sprite.modulate = Color(1.0, 0.45, 0.45)
		var tween := create_tween()
		tween.tween_property(_sprite, "modulate", Color.WHITE, 0.30)
	if GameState.health <= 0:
		_respawn()

func take_banishing_hit() -> void:
	if GameState.health <= 0:
		return
	# A Banishing Arrow kills through a Life Potion as well.
	GameState.lose_potion_health()
	GameState.damage_player(GameState.health, true)
	_invulnerability = 0.65
	var previous_notice := respawn_notice
	respawn_notice = "The Banishing Arrow hit you. You were defeated."
	_respawn()
	respawn_notice = previous_notice

func _respawn() -> void:
	GameState.set_controlled_member("player")
	if is_phasing():
		_end_evade()
	_combo_strikes_left = 0
	_end_phase_strike()
	_last_blow = {}
	_repeat_window_left = 0.0
	glitch_meter = glitch_meter_max()
	slow_glitch_refill(1.0, 0.0)
	GameState.lose_potion_health()
	global_position = respawn_position
	GameState.player_position = global_position
	GameState.restore_health()
	respawned.emit()
	GameState.notify(respawn_notice if not respawn_notice.is_empty() else "You were defeated and woke up safely in %s." % respawn_location_name)
	GameState.player_defeated.emit()

func _update_nearest_interactable() -> void:
	var world := get_parent().get_parent() as GameWorld
	var active: CharacterBody2D = world.controlled_actor() if world != null else self
	var origin := active.global_position
	var best: Node2D
	var best_distance := 46.0
	var best_priority := 2
	for candidate in get_tree().get_nodes_in_group("interactable"):
		if not candidate is Node2D or candidate == active or not is_instance_valid(candidate):
			continue
		var node := candidate as Node2D
		if not node.is_visible_in_tree():
			continue
		var interaction_position := node.global_position
		if node.has_method("get_interaction_position"):
			interaction_position = node.get_interaction_position()
		var distance := origin.distance_to(interaction_position)
		var allowed_distance := 45.0 if node is Rabbit else INTERACTION_DISTANCE
		var priority := 0 if node is WorldService else 1
		if node is StationStaff and node.service_id == "iskra:inv_davor":
			priority = 2
		if node.has_method("interaction_priority"):
			priority = int(node.interaction_priority())
		if distance <= allowed_distance and (priority < best_priority or (priority == best_priority and distance < best_distance)):
			best = node
			best_distance = distance
			best_priority = priority
	_current_interactable = best
	var next_prompt := ""
	if best != null:
		if best.has_method("get_interaction_text"):
			next_prompt = String(best.get_interaction_text())
		else:
			next_prompt = String(best.get("interaction_text"))
	if next_prompt != _last_prompt:
		_last_prompt = next_prompt
		prompt_changed.emit(next_prompt)

func set_costume_texture(texture_path: String) -> void:
	_costume_texture_path = texture_path
	_refresh_appearance()

func _refresh_appearance() -> void:
	if _brine_eye != null:
		_brine_eye.visible = GameState.is_brine() and _costume_texture_path.is_empty()
	if not _costume_texture_path.is_empty() and ResourceLoader.exists(_costume_texture_path):
		# A costume is somebody else's body (the Bjelko flashback): no armor over it.
		_sprite.texture = load(_costume_texture_path) as Texture2D
		_armor_overlay.visible = false
		return
	var outfit := String(GameState.equipment.get("clothing", ""))
	var color_name := String(GameData.item(outfit).get("color", ""))
	var texture_path := "res://assets/art/space_military_base/player_uniform.png" if outfit == "military_uniform" else ("res://assets/art/northern_village/player_purple.png" if color_name == "purple" else "res://assets/art/player_%s.png" % color_name)
	if (not color_name.is_empty() or outfit == "military_uniform") and ResourceLoader.exists(texture_path):
		_sprite.texture = load(texture_path) as Texture2D
	else:
		_sprite.texture = load("res://assets/art/player_plain.png") as Texture2D
	if _held_mine_icon != null:
		_held_mine_icon.visible = GameState.military_trap_equipped or _holding_field_mine
	var armor_id := String(GameState.equipment.get("armor", ""))
	# The Republic uniform is worn over the armor, which still protects.
	_armor_overlay.visible = not armor_id.is_empty() and outfit != "republic_uniform"
	if _armor_overlay.visible:
		_armor_overlay.texture = load("res://assets/art/player_armor_overlay.png") as Texture2D
		match armor_id:
			"wood_armor": _armor_overlay.modulate = Color("ad824f")
			"bronze_armor": _armor_overlay.modulate = Color("e5b578")
			"iron_armor": _armor_overlay.modulate = Color("d7e6ea")
			_: _armor_overlay.modulate = Color.WHITE

## On Artichoke the player can carry a field mine in hand; Space then plants it.
func hold_field_mine(holding: bool) -> void:
	_holding_field_mine = holding
	_refresh_appearance()

func is_holding_field_mine() -> bool:
	return _holding_field_mine

func ui_is_open() -> bool:
	return _ui_is_open()

func _ui_is_open() -> bool:
	for node in get_tree().get_nodes_in_group("ui_modal"):
		if node is CanvasItem and (node as CanvasItem).visible:
			return true
	return false

func _cardinal(value: Vector2) -> Vector2:
	if absf(value.x) > absf(value.y):
		return Vector2.RIGHT if value.x > 0.0 else Vector2.LEFT
	return Vector2.DOWN if value.y > 0.0 else Vector2.UP

## The marker of a ground move being aimed. For Ground Trap ("ground_trap"):
## the trap's patch as a dashed blue and yellow outline, filled brighter when
## an enemy stands inside. For Ground Wall ("ground_wall"): the tiles the wall
## would rise on, across the way the MC faces.
class GroundAim extends Node2D:
	var by: Node2D
	var move := "ground_trap"

	func _ready() -> void:
		name = "GroundAim"
		z_index = 60
		add_to_group("ground_aim")

	func _process(_delta: float) -> void:
		if not is_instance_valid(by):
			queue_free()
			return
		queue_redraw()

	## True when an enemy stands inside the patch the trap would cover.
	func covers_enemy() -> bool:
		var radius := float(GameData.GLITCH.trap_radius)
		for node in get_tree().get_nodes_in_group("damageable"):
			if node == by or not node is Node2D or not (node as Node2D).visible or node.is_in_group("party_target"):
				continue
			var offset := (node as Node2D).global_position - global_position
			if Vector2(offset.x, offset.y / 0.6).length() <= radius:
				return true
		return false

	## The tiles a wall raised here now would stand on, as GroundGlitch.wall
	## picks them, in global coordinates.
	func wall_rect() -> Rect2:
		var tile := Vector2(16, 16)
		var world := by.get_parent().get_parent() if is_instance_valid(by) else null
		var loader: TiledLoader = world.get("tiled_loader") as TiledLoader if world != null else null
		if loader != null:
			tile = Vector2(loader.tile_size)
		var face: Vector2 = (by as Player).facing if by is Player else Vector2.DOWN
		var center := Vector2i((global_position / tile).floor())
		var across := Vector2i(roundi(absf(face.y)), roundi(absf(face.x)))
		var count := int((by as Player).wall_shape(global_position)["cells"]) if by is Player else int(GameData.GLITCH.wall_cells)
		var first := center - across * (count / 2)
		var last := center + across * (count - 1 - count / 2)
		return Rect2(Vector2(first) * tile, Vector2(last - first + Vector2i.ONE) * tile)

	func _draw() -> void:
		var pulse := 0.7 + 0.3 * sin(Time.get_ticks_msec() * 0.01)
		if move == "ground_wall":
			var rect := wall_rect()
			rect.position -= global_position
			draw_rect(rect, Color(GroundGlitch.BLUE, 0.2 * pulse))
			draw_rect(rect, Color(GroundGlitch.YELLOW, pulse), false, 1.0)
			return
		var radius := float(GameData.GLITCH.trap_radius)
		var blue := GroundGlitch.BLUE
		var yellow := GroundGlitch.YELLOW
		var points := PackedVector2Array()
		for k in 24:
			var angle := TAU * k / 24.0
			points.append(Vector2(cos(angle) * radius, sin(angle) * radius * 0.6))
		draw_colored_polygon(points, Color(yellow if covers_enemy() else blue, 0.22 * pulse))
		for k in 24:
			if k % 2 == 0:
				draw_line(points[k], points[(k + 1) % 24], Color(yellow if k % 4 == 0 else blue, pulse), 1.0)
		draw_rect(Rect2(Vector2(-1, -1), Vector2(2, 2)), Color(yellow, pulse))
		if is_instance_valid(by):
			var back := by.global_position - global_position
			var length := back.length()
			var step := 6.0
			var d := radius
			while d < length - 6.0:
				draw_rect(Rect2((back / length * d).round(), Vector2(1, 1)), Color(blue, 0.6 * pulse))
				d += step
