extends Enemy

const DOUBLE_AT := 13.0
const TRIPLE_AT := 25.0
const FOLLOWUP := 0.54
const SWING := 0.25
const REACH := 35.0
const IMPACT := 46.0
const LANE := 16.0
const GOLD := Color("ffe274")
const RED := Color("ff674a")

var deck: Node2D
var mc: Player
var elapsed := 0.0
var move := "advance"
var left := 1.2
var vertical := false
var aim := Vector2.ZERO
var slash_dir := Vector2.LEFT
var jump_from := Vector2.ZERO
var jump_time := 0.0
var jumps := 0
var body_rest := Vector2.ZERO
var side := -1.0
var chain := 0
var swings := 0
var heading := 0.0
var stroke := 1.0
var blows := 0
var punches := 0
var buried := 0
var counter := false
var fist_time := 0.0
var blade: Sprite2D
var fist: Sprite2D
var stopped := false

func _ready() -> void:
	enemy_id = "oliver"
	max_health = 2400
	health = max_health
	_build("res://assets/art/oliver/oliver.png")
	body_rest = _sprite.position
	add_to_group("damageable")
	blade = Sprite2D.new()
	blade.texture = preload("res://assets/art/oliver/light_sword_b.png")
	blade.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	blade.offset = Vector2(17, 0)
	add_child(blade)
	fist = Sprite2D.new()
	fist.texture = _sprite.texture
	fist.region_enabled = true
	fist.region_rect = Rect2(14, 25, 8, 6)
	fist.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	fist.visible = false
	add_child(fist)
	_label.position = Vector2(-85, -55)
	_label.size = Vector2(170, 15)
	_label.add_theme_font_size_override("font_size", 10)
	_pose()

func trap_hold() -> float:
	return float(GameData.GLITCH.trap_boss_seconds)

func _physics_process(delta: float) -> void:
	if stopped or mc.ui_is_open():
		return
	elapsed += delta
	left -= delta
	fist_time = maxf(0, fist_time - delta)
	match move:
		"advance":
			side = -1.0 if mc.position.x < position.x else 1.0
			if not GroundGlitch.trapped(self):
				var to := mc.position - position
				velocity = to.normalized() * 62.0 if to.length() > 32 else Vector2.ZERO
				move_and_slide()
			if left <= 0:
				if vertical:
					aim = mc.position
					slash_dir = position.direction_to(aim)
					if slash_dir.is_zero_approx():
						slash_dir = Vector2(side, 0)
					if buried % 2 == 1:
						move = "jump"
						jump_from = position
						jump_time = 1.04 if elapsed < DOUBLE_AT else 0.88
						left = jump_time
						collision_layer = 0
						GameAudio.play("swing")
					else:
						move = "lift"
						left = 0.86 if elapsed < DOUBLE_AT else 0.64
				else:
					move = "sweep"
					chain = 3 if elapsed >= TRIPLE_AT else (2 if elapsed >= DOUBLE_AT else 1)
					left = 0.86 if chain == 1 else 0.65
					heading = (mc.position - position).angle()
					stroke = side
		"sweep":
			if left <= 0:
				move = "swing"
				left = SWING
				GameAudio.play("swing")
		"swing":
			if left < 0:
				swings += 1
				deck.sweep(position, heading, chain == 3)
				chain -= 1
				stroke *= -1
				if chain > 0:
					move = "sweep"
					left = FOLLOWUP - SWING
				else:
					_recover(true)
		"lift":
			if left <= 0:
				var struck := in_lane(mc.position)
				deck.break_floor(position, slash_dir)
				_bury(false, struck)
		"jump":
			var progress := clampf(1.0 - left / jump_time, 0, 1)
			position = jump_from.lerp(aim, smoothstep(0.0, 0.86, progress))
			if left <= 0:
				jumps += 1
				var struck := mc.position.distance_to(aim) <= IMPACT
				deck.break_floor(aim, Vector2.ZERO)
				position = deck.footing(aim - slash_dir * 42, mc.position)
				collision_layer = 8
				_sprite.position = body_rest
				_bury(true, struck)
		"stuck":
			if counter and fist_time <= 0 and mc.position.distance_to(position) <= REACH:
				_punch()
			if left <= 0:
				_recover(false)
	position = deck.constrain(position)
	if not stopped:
		_pose()
		deck.queue_redraw()

func in_lane(point: Vector2) -> bool:
	var offset := point - position
	return offset.dot(slash_dir) >= -4 and absf(offset.cross(slash_dir)) <= LANE

func _bury(jumped: bool, struck: bool) -> void:
	buried += 1
	move = "stuck"
	side = -1.0 if aim.x < position.x else 1.0
	left = 1.6 if elapsed < DOUBLE_AT else 1.18
	if jumped:
		left += 0.42
	counter = elapsed >= TRIPLE_AT or (elapsed >= DOUBLE_AT and buried % 2 == 0)
	if struck:
		_hit(56 if jumped else 46)

func _recover(next_vertical: bool) -> void:
	vertical = next_vertical
	move = "advance"
	left = 0.89 if elapsed < TRIPLE_AT else 0.38

func _punch() -> void:
	punches += 1
	fist_time = 0.44
	var direction := position.direction_to(mc.position)
	fist.position = direction * 19 + Vector2.UP * 10
	deck.punch(position, mc.position)
	if punches == 1:
		GameState.notify("Oliver: Did you think I needed the sword?")
	_hit(36)
	if not stopped and not mc.is_phasing():
		mc.move_and_collide(direction * 27)

func _hit(raw: int) -> void:
	if mc.is_phasing() or mc._invulnerability > 0 or stopped:
		return
	var hp := GameState.health
	var damage := GameData.armored_damage(roundi(raw * mc.damage_scale), GameState.armor_protection())
	if elapsed >= TRIPLE_AT and damage >= hp + GameState.potion_health:
		# Opto intercepts the finishing blow before Player._respawn can heal the MC.
		stopped = true
		if hp + GameState.potion_health > 1:
			GameState.damage_player(hp + GameState.potion_health - 1, true)
		deck.blood(mc.position)
		deck.rescue()
		return
	mc.take_damage(raw, position)
	if not stopped and GameState.health < hp:
		deck.blood(mc.position)

func take_damage(amount: int, from: Vector2 = Vector2.ZERO) -> void:
	if stopped or amount <= 0 or move != "stuck":
		return
	if counter and position.distance_to(mc.position) <= REACH:
		if fist_time <= 0 and from != Vector2.ZERO:
			_punch()
		return
	var wound := GameData.armored_damage(amount, 6)
	health = maxi(1, health - wound)
	blows += 1
	deck.blood(position)
	GameAudio.play("hit")
	_sprite.modulate = RED
	create_tween().tween_property(_sprite, "modulate", Color.WHITE, 0.18)
	queue_redraw()

func _pose() -> void:
	z_index = mini(4000, 100 + int(position.y))
	_sprite.position = body_rest
	_sprite.flip_h = side > 0
	blade.position = Vector2(side * 6, -8)
	blade.scale.x = side
	blade.rotation = side * 0.18
	fist.visible = fist_time > 0.23
	_label.visible = move in ["lift", "stuck"]
	_label.modulate = GOLD
	match move:
		"jump":
			var rise := sin(PI * (1.0 - left / jump_time)) * 65
			_sprite.position.y -= rise
			blade.position.y -= rise
			blade.rotation = -side * 1.33 if left > 0.13 else side * 0.76
			z_index = 3900
		"lift":
			blade.rotation = -side * 1.44
			_label.text = "MOVE ASIDE"
			_label.modulate = RED
		"sweep", "swing":
			var progress := 0.0 if move == "sweep" else 1.0 - left / SWING
			blade.scale.x = 1.0
			blade.rotation = heading + stroke * PI * (progress - 0.5)
			blade.position = Vector2(0, -8) + Vector2.from_angle(blade.rotation) * 5
		"stuck":
			blade.scale.x = 1.0
			blade.rotation = (slash_dir * 29 + Vector2.DOWN * 11).angle()
			_label.text = "FIST" if counter else "BLADE STUCK"
			_label.modulate = RED if counter else Color("aaefa0")
	queue_redraw()

func _draw() -> void:
	for n in mini(blows, 8):
		draw_rect(Rect2((n * 7) % 13 - 6, _sprite.position.y - body_rest.y - 14 + n % 6, 3, 3), Color("a91e37"))
	if stopped:
		return
	if move == "sweep":
		var tip := blade.position + Vector2.from_angle(blade.rotation) * 37
		draw_circle(tip, 4 + 8 * clampf(1 - left / 0.45, 0, 1), Color(1, 0.8, 0.2, 0.45))
	elif move == "swing":
		var start := heading - stroke * PI / 2
		draw_arc(Vector2(0, -8), 37, start, blade.rotation, 48, Color(1, 0.7, 0.1, 0.36), 13)
		draw_arc(Vector2(0, -8), 42, start, blade.rotation, 48, GOLD, 5)
		draw_arc(Vector2(0, -8), 42, start, blade.rotation, 48, Color.WHITE, 2)
