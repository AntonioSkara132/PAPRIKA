class_name Player
extends CharacterBody2D

signal prompt_changed(text: String)
signal position_changed(position: Vector2)
signal respawned
## Emitted with "evade", "combo", "repeat" or "phase_strike" when that glitch
## move starts (not when it is refused). The Lasta training drills listen to it.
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
## A Lasta drill sets this to "repeat" while it teaches Repeat, so Z works
## before the move is learned.
var glitch_practice := ""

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
	glitch_meter = minf(glitch_meter_max(), glitch_meter + float(GameData.GLITCH.refill_per_second) * delta)
	_glitch_short_notice = maxf(0.0, _glitch_short_notice - delta)
	if _evade_left > 0.0:
		_evade_left -= delta
		if _evade_left <= 0.0:
			_end_evade()
	_repeat_window_left = maxf(0.0, _repeat_window_left - delta)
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
	if world != null and world.drive_player_body(self, delta):
		pass
	elif world != null and GameState.squad_deployed and GameState.controlled_member_id != "player":
		world.step_squad_actor(self, delta)
	else:
		if _ui_is_open():
			velocity = Vector2.ZERO
			return
		var input_direction := Input.get_vector("move_left", "move_right", "move_up", "move_down")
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
	if _ui_is_open() or get_tree().paused:
		return
	var world := get_parent().get_parent() as GameWorld
	var active: CharacterBody2D = world.controlled_actor() if world != null else self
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
	elif event.is_action_pressed("switch_weapon"):
		if active == self and GameState.cycle_weapon():
			if _holding_field_mine:
				hold_field_mine(false)
			if GameState.military_trap_equipped:
				GameState.military_equip_practice_mine(false)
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
	if move in ["glitch_repeat", "glitch_phase"]:
		# Glitching II is the MC's own; in a companion's body these do nothing.
		if active == self:
			if move == "glitch_repeat":
				glitch_repeat()
			else:
				glitch_phase_strike()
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
	if _attack_cooldown > 0.0 or is_comboing():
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

## The weapon's cooldown, shortened after Davor's drills.
func _weapon_cooldown(weapon: Dictionary) -> float:
	return float(weapon.get("cooldown", 0.5)) / GameState.attack_speed_scale()

## Looses one arrow the way the MC faces. A paid arrow is used up.
func _fire_arrow(reach: float, phased: bool = false) -> Projectile:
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

## True while Evade runs: hits do not land and bodies pass through.
func is_phasing() -> bool:
	return _evade_left > 0.0

func is_comboing() -> bool:
	return _combo_strikes_left > 0

## Evade (Glitching I). Returns false and does nothing if the MC has not learned
## it, has too little glitch, or is already phasing.
func glitch_evade() -> bool:
	if not GameState.knows_glitch_move("evade") or is_phasing() or KizaruSeal.stops(self) or not _spend_glitch(float(GameData.GLITCH.evade_cost)):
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
	if not GameState.knows_glitch_move("combo") or is_comboing() or KizaruSeal.stops(self):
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
	if weapon.is_empty():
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
## goes where he is: nobody aims at him, but a blow there still lands.
static func nearest_damageable(tree: SceneTree, origin: Vector2, toward: Vector2, reach: float) -> Node2D:
	var best: Node2D
	var best_distance := reach + 0.01
	var candidates := tree.get_nodes_in_group("damageable")
	for unseen in tree.get_nodes_in_group("unseen"):
		if unseen is CenaBoss and (unseen as CenaBoss).health > 0 and not candidates.has(unseen):
			candidates.append(unseen)
	for candidate in candidates:
		if not candidate is Node2D or not is_instance_valid(candidate):
			continue
		var node := candidate as Node2D
		if not node.is_visible_in_tree():
			continue
		var offset := node.global_position - origin
		var distance := offset.length()
		if distance <= best_distance and distance > 0.01 and toward.dot(offset.normalized()) >= 0.15:
			best = node
			best_distance = distance
	return best

func _show_melee_swing(reach: float, phased: bool = false) -> void:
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
		_brine_eye.visible = GameState.is_brine()
	if not _costume_texture_path.is_empty() and ResourceLoader.exists(_costume_texture_path):
		_sprite.texture = load(_costume_texture_path) as Texture2D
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
	_armor_overlay.visible = not armor_id.is_empty()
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
