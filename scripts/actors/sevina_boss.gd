class_name SevinaBoss
extends SokolEnemy

## Sevina, the Republic's Kizaru, on the bridge of her flagship, alone against
## the MC (FlagshipWorld "bridge"; her moves as the user approved them in
## tools/create_sevina_fight_concept.py). Level 17 (GameData "boss_sevina").
## Every power shows its warning first, and she stands still while she casts
## (her casting pose); between powers she fights with her spear (Enemy).
##
## - Spear ring (RING_WARN): a gold ring under her target; then spears rise in
##   it, "ring_damage" to whoever is still inside. Step out.
## - Phalanx (PHALANX_WARN): a block of flying spears forms up beside her and
##   its lane is marked on the floor towards her target; then it charges down
##   the lane, "phalanx_damage" to whoever is in it as it passes. Leave the lane.
## - Camera strike: she aims through one of the bridge's big screens (the
##   world gives `screens`): a red line, then a spear down it
##   (FlagshipWorld.CameraSpear).
## - Spear field, from half her health on, every FIELD_EVERY-th power: spears
##   burst out of the floor all round her in a ripple, the nearest first and
##   each ring a little later (FIELD_RING_SECONDS per FIELD_STEP of distance),
##   like turbulence in water; gold sparks show each spear just before it
##   comes. FIELD_GAPS straight paths through the field stay clear, so the MC
##   can weave in to her. A spear hits for "field_damage" whoever stands on it
##   as it comes up, once per field.
## At a third of her health she stops fighting (SokolEnemy.escaped): the world
## plays her run to the escape pod.

const ART := "res://assets/art/republic/sevina.png"
const CAST_ART := "res://assets/art/flagship/sevina/sevina_cast.png"
const SPEAR_ART := "res://assets/art/republic/spear.png"
const GOLD := Color(1.0, 0.84, 0.3)
const SPARK := Color(1.0, 0.96, 0.62)
## Pause between her powers, and the first one.
const POWER_GAP := 2.4
const FIRST_POWER := 1.5
const RING_WARN := 1.0
const RING_RADIUS := 22.0
const PHALANX_WARN := 1.1
const PHALANX_LENGTH := 320.0
const PHALANX_WIDTH := 34.0
const PHALANX_SPEED := 280.0
const FIELD_EVERY := 3
const FIELD_RX := 150.0
const FIELD_RY := 96.0
const FIELD_STEP := 14.0
const FIELD_RING_SECONDS := 0.15
const FIELD_SPARK_SECONDS := 0.35
const FIELD_STAND_SECONDS := 1.6
const FIELD_GAPS := 3
const FIELD_GAP_WIDTH := 13.0
const FIELD_CLEAR := 26.0
const FIELD_HIT := 8.0
const FLAT := 0.62

## The screens she aims her camera strike through (the world sets them).
var screens: Array[Vector2] = []
var powers_used := 0
var _gap_left := FIRST_POWER
var _casting := 0.0
var _cast_art: Texture2D
var _base_art: Texture2D

func configure(kind: String, texture_path: String, position_in_world: Vector2, stable_id: String) -> void:
	super.configure(kind, texture_path, position_in_world, stable_id)
	relentless = true
	_base_art = _sprite.texture
	_cast_art = load(CAST_ART) as Texture2D

func _physics_process(delta: float) -> void:
	if has_escaped or health <= 0:
		super._physics_process(delta)
		return
	if _casting > 0.0:
		_casting -= delta
		velocity = Vector2.ZERO
		if _casting <= 0.0:
			_sprite.texture = _base_art
		return
	_gap_left -= delta
	if _gap_left <= 0.0:
		var target := _target()
		if target != null:
			_cast(target)
			return
	super._physics_process(delta)

func _target() -> Node2D:
	var best: Node2D = null
	var best_distance := INF
	for node in _hostiles():
		var distance := global_position.distance_to(node.global_position)
		if distance < best_distance:
			best = node
			best_distance = distance
	return best

## Below half her health every FIELD_EVERY-th power is the spear field.
func next_power() -> String:
	if health * 2 <= max_health and powers_used % FIELD_EVERY == FIELD_EVERY - 1:
		return "field"
	return ["ring", "phalanx", "camera"][powers_used % 3]

func _cast(target: Node2D) -> void:
	var power := next_power()
	powers_used += 1
	_gap_left = POWER_GAP
	velocity = Vector2.ZERO
	_sprite.texture = _cast_art
	match power:
		"ring":
			_casting = 0.5
			_fx(SpearRing.new(self, target.global_position))
		"phalanx":
			_casting = PHALANX_WARN
			_fx(Phalanx.new(self, global_position, (target.global_position - global_position).normalized()))
		"camera":
			_casting = 0.5
			var world := get_tree().get_first_node_in_group("game_world")
			if world is FlagshipWorld:
				var from := global_position + Vector2(0, -20)
				var best := INF
				for screen in screens:
					var d := screen.distance_to(target.global_position)
					if d < best:
						best = d
						from = screen
				_fx(FlagshipWorld.CameraSpear.new(world, from, target.global_position + Vector2(0, -8)))
			shout("I see you.")
		"field":
			_casting = 1.2
			_fx(SpearField.new(self, global_position, (target.global_position - global_position).angle()))
			shout("Mind your step.")

func _fx(node: Node2D) -> Node2D:
	node.add_to_group(FlagshipAdmin.FX_GROUP)
	get_parent().add_child(node)
	return node

## True while her shots and spears should move: she is processing (the world
## stops her for scenes) and has not run.
func active() -> bool:
	return is_inside_tree() and is_physics_processing() and not has_escaped

static func draw_spear(item: CanvasItem, tex: Texture2D, foot: Vector2, length: float) -> void:
	# A spear standing in the floor, tip up, `length` of it out of the floor.
	var shown := clampf(length, 0.0, float(tex.get_height()))
	if shown <= 0.0:
		return
	item.draw_texture_rect_region(tex, Rect2(foot + Vector2(-2, -shown), Vector2(5, shown)), Rect2(0, 0, 5, shown))

# ---------- the spear ring ----------

class SpearRing extends Node2D:
	var boss: SevinaBoss
	var warn := SevinaBoss.RING_WARN
	var up := 0.0
	var hit := false
	var tex: Texture2D

	func _init(by: SevinaBoss, at: Vector2) -> void:
		boss = by
		position = at
		z_index = 60
		tex = load(SevinaBoss.SPEAR_ART) as Texture2D

	func _physics_process(delta: float) -> void:
		if not is_instance_valid(boss):
			queue_free()
			return
		if not boss.is_physics_processing():
			return
		if warn > 0.0:
			warn -= delta
		else:
			if not hit:
				hit = true
				z_index = 100 + int(position.y)
				for node in boss._hostiles():
					var off := node.global_position - global_position
					if Vector2(off.x, off.y / SevinaBoss.FLAT).length() <= SevinaBoss.RING_RADIUS:
						node.take_damage(int(boss.definition.get("ring_damage", 34)), global_position)
			up += delta
			if up > 0.7:
				queue_free()
		queue_redraw()

	func _draw() -> void:
		var r := SevinaBoss.RING_RADIUS
		var pts := PackedVector2Array()
		for i in 32:
			pts.append(Vector2.from_angle(TAU * i / 32.0) * Vector2(r, r * SevinaBoss.FLAT))
		if warn > 0.0:
			draw_colored_polygon(pts, Color(SevinaBoss.GOLD, 0.15))
			draw_polyline(pts + PackedVector2Array([pts[0]]), Color(SevinaBoss.GOLD, 0.9), 1.0)
			for i in 8:
				draw_rect(Rect2(pts[i * 4] + Vector2(0, -1), Vector2.ONE), SevinaBoss.SPARK)
			return
		for i in 7:
			var foot := Vector2.from_angle(TAU * i / 7.0 + 0.3) * Vector2(r - 3, (r - 3) * SevinaBoss.FLAT)
			SevinaBoss.draw_spear(self, tex, foot, minf(1.0, up / 0.12) * 20.0)

# ---------- the phalanx ----------

class Phalanx extends Node2D:
	var boss: SevinaBoss
	var dir := Vector2.RIGHT
	var start := Vector2.ZERO
	var warn := SevinaBoss.PHALANX_WARN
	var travelled := 0.0
	var hit_ids := {}
	var tex: Texture2D

	func _init(by: SevinaBoss, from: Vector2, toward: Vector2) -> void:
		boss = by
		dir = toward if toward.length() > 0.1 else Vector2.DOWN
		start = from + dir * 16.0
		z_index = 899
		tex = load(SevinaBoss.SPEAR_ART) as Texture2D

	func _physics_process(delta: float) -> void:
		if not is_instance_valid(boss):
			queue_free()
			return
		if not boss.is_physics_processing():
			return
		if warn > 0.0:
			warn -= delta
		else:
			travelled += SevinaBoss.PHALANX_SPEED * delta
			var front := start + dir * travelled
			for node in boss._hostiles():
				var off := node.global_position + Vector2(0, -8) - front
				var along := off.dot(dir)
				if along <= 4.0 and along >= -30.0 and absf(off.dot(dir.orthogonal())) <= SevinaBoss.PHALANX_WIDTH * 0.5 and not hit_ids.has(node.get_instance_id()):
					hit_ids[node.get_instance_id()] = true
					node.take_damage(int(boss.definition.get("phalanx_damage", 30)), front)
			if travelled >= SevinaBoss.PHALANX_LENGTH:
				queue_free()
		queue_redraw()

	func _draw() -> void:
		var side := dir.orthogonal() * SevinaBoss.PHALANX_WIDTH * 0.5
		if warn > 0.0:
			# The lane, dashed in gold on the floor.
			var end := start + dir * SevinaBoss.PHALANX_LENGTH
			for edge in [side, -side]:
				for i in 20:
					if i % 2 == 0:
						draw_line(start + edge + (end - start) * i / 20.0, start + edge + (end - start) * (i + 1) / 20.0, Color(SevinaBoss.GOLD, 0.6), 1.0)
		var front := start + dir * travelled
		for rank in 3:
			for file in 4:
				var at := front - dir * (rank * 10.0) + dir.orthogonal() * ((file - 1.5) * 8.0) + Vector2(0, -10)
				draw_set_transform(at, dir.angle() + PI / 2.0)
				draw_texture_rect_region(tex, Rect2(Vector2(-2, -13), Vector2(5, 27)), Rect2(0, 0, 5, 27))
				draw_set_transform(Vector2.ZERO, 0.0)

# ---------- the spear field ----------

class SpearField extends Node2D:
	var boss: SevinaBoss
	var t := 0.0
	var spots: Array[Vector2] = []
	var times: Array[float] = []
	var hit_ids := {}
	var last := 0.0
	var tex: Texture2D

	func _init(by: SevinaBoss, at: Vector2, toward: float) -> void:
		boss = by
		position = at
		z_index = 61
		tex = load(SevinaBoss.SPEAR_ART) as Texture2D
		# Straight gaps out from her: one towards the target, the others spread round.
		var gaps: Array[float] = []
		for i in SevinaBoss.FIELD_GAPS:
			gaps.append(toward + TAU * i / SevinaBoss.FIELD_GAPS)
		var y := -SevinaBoss.FIELD_RY
		var row := 0
		while y <= SevinaBoss.FIELD_RY:
			var x := -SevinaBoss.FIELD_RX + (7.0 if row % 2 else 0.0)
			while x <= SevinaBoss.FIELD_RX:
				var p := Vector2(x, y)
				var e := Vector2(x / SevinaBoss.FIELD_RX, y / SevinaBoss.FIELD_RY).length()
				var flat := Vector2(p.x, p.y / SevinaBoss.FLAT)
				var in_gap := false
				for g in gaps:
					var axis := Vector2.from_angle(g)
					if flat.dot(axis) > 0.0 and absf(flat.dot(axis.orthogonal())) < SevinaBoss.FIELD_GAP_WIDTH:
						in_gap = true
				if e <= 1.0 and flat.length() > SevinaBoss.FIELD_CLEAR and not in_gap:
					spots.append(p)
					var when := flat.length() / SevinaBoss.FIELD_STEP * SevinaBoss.FIELD_RING_SECONDS
					times.append(when)
					last = maxf(last, when)
				x += 14.0
			y += 10.0
			row += 1

	func _physics_process(delta: float) -> void:
		if not is_instance_valid(boss):
			queue_free()
			return
		if not boss.is_physics_processing():
			return
		var before := t
		t += delta
		for i in spots.size():
			if times[i] > before and times[i] <= t:
				var at := global_position + spots[i]
				for node in boss._hostiles():
					if node.global_position.distance_to(at) <= SevinaBoss.FIELD_HIT and not hit_ids.has(node.get_instance_id()):
						hit_ids[node.get_instance_id()] = true
						node.take_damage(int(boss.definition.get("field_damage", 28)), at)
		if t > last + SevinaBoss.FIELD_STAND_SECONDS:
			queue_free()
		queue_redraw()

	## How many spears are up now (for tests).
	func standing() -> int:
		var n := 0
		for i in spots.size():
			if t >= times[i] and t <= times[i] + SevinaBoss.FIELD_STAND_SECONDS:
				n += 1
		return n

	func _draw() -> void:
		for i in spots.size():
			var since := t - times[i]
			if since < -SevinaBoss.FIELD_SPARK_SECONDS or since > SevinaBoss.FIELD_STAND_SECONDS:
				continue
			if since < 0.0:
				draw_rect(Rect2(spots[i] + Vector2(-1, -1), Vector2(2, 1)), SevinaBoss.SPARK)
				continue
			var grow := minf(1.0, since / 0.1)
			var sink := maxf(0.0, (since - SevinaBoss.FIELD_STAND_SECONDS + 0.3) / 0.3)
			SevinaBoss.draw_spear(self, tex, spots[i], 16.0 * grow * (1.0 - sink))
