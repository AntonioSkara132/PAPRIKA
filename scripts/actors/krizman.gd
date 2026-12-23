class_name Krizman
extends FlagshipAdmin

## One of the Krizmani, the Republic's assassins, who ambush the Lastans on
## the rock (KrizmaniRockWorld), or their leader Greblo. Their look:
## tools/create_krizmani_concept.py, sprites in assets/art/krizmani/.
##
## - Invisibility potions: they are not gone like Cena, only very hard to see.
##   While the potion works the whole figure shows at HIDDEN_ALPHA (a tenth), without
##   its name, and the party's fighters do not pick them (group "unseen",
##   ArenaTeams); the MC's swings land on them all the same. A hit shows one
##   fully for SEEN_SECONDS, then he drinks again (a violet puff) and fades.
## - Tvrdium armour ("tvrdium" in GameData): a quarter of every melee blow
##   goes back to whoever struck it (Enemy.take_damage).
## - Banishing weapons, deadly to hackers (FlagshipAdmin.try_banish: Opto's
##   shield holds, the MC is a Brine, Kizaru armour holds, a glitching hacker
##   passes through, any other hacker of the party is banished out of the
##   fight). Each shows a violet warning first:
##   * "sabres" (the blades): FlagshipAdmin's double strike, every
##     BANISH_EVERY-th one a Banishing slash;
##   * "knives": FlagshipAdmin's volley, every BANISH_EVERY-th throw a
##     Banishing knife at a hacker;
##   * "crossbow": every CROSSBOW_EVERY seconds a violet line towards a hacker
##     in reach (or the nearest of the other team) for CROSSBOW_WARN, then a
##     Banishing bolt along it, as far as BOLT_RANGE;
##   * "lunge" (Greblo): every LUNGE_EVERY seconds a violet line for LUNGE_WARN,
##     then he rushes LUNGE_LENGTH along it with his Banishing blade, and each
##     of the other team he passes takes it (try_banish). Between lunges he
##     fights with his blade. Greblo wears his Kizaru armour dulled to grey;
##     he is proud: at WITHDRAW_SHARE of his health he calls his men off and
##     withdraws (escape_line), and the fight is won when his men are down.

const HIDDEN_ALPHA := 0.1
const SEEN_SECONDS := 2.5
const CROSSBOW_EVERY := 4.5
const CROSSBOW_WARN := 0.8
const CROSSBOW_REACH := 260.0
const BOLT_SPEED := 260.0
const BOLT_RANGE := 290.0
const LUNGE_EVERY := 5.0
const LUNGE_WARN := 0.6
const LUNGE_LENGTH := 110.0
const LUNGE_SPEED := 300.0
const LUNGE_REACH := 150.0
const LUNGE_HIT := 14.0
const WITHDRAW_SHARE := 0.25

var _seen_left := 0.0
## Standing still on a plinth as one of the memorial's stone statues (set_statue):
## his stone sprite, fully shown, until the ambush.
var statue := false
## As a statue he stands up on his plinth, drawn over it: his position is this far above the
## plinth's foot (KrizmaniRockWorld puts him there), and he draws as if standing at its foot.
const STATUE_RAISE := 12
var _art := ""
var _lunge_left := 0.0
var _lunge_dir := Vector2.ZERO
var _lunge_hit: Array = []
var _lunge_hit_bodies: Array = []

func configure(kind: String, texture_path: String, position_in_world: Vector2, stable_id: String) -> void:
	super.configure(kind, texture_path, position_in_world, stable_id)
	_art = texture_path
	escape_share = WITHDRAW_SHARE if power == "lunge" else 0.0
	escape_line = "Krizmani, back! ...This isn't finished, Brine. The Republic remembers."
	_show()

## Seen: hit a moment ago, or no longer fighting.
func seen() -> bool:
	return _seen_left > 0.0 or has_escaped or health <= 0

func _physics_process(delta: float) -> void:
	if _seen_left > 0.0:
		_seen_left -= delta
		if _seen_left <= 0.0 and health > 0 and not has_escaped:
			_drink()
	_show()
	if _lunge_left > 0.0 and health > 0 and not has_escaped:
		_step_lunge(delta)
		return
	super._physics_process(delta)

## Posing as a statue (his "_stone" sprite, as the memorial's statues are drawn), or not.
## A statue can't be hit (nobody knows he's there).
func set_statue(on: bool) -> void:
	statue = on
	if _sprite != null:
		_sprite.texture = load(_art.replace(".png", "_stone.png") if on else _art) as Texture2D
	if on:
		remove_from_group("damageable")
		z_index = 100 + int(global_position.y) + STATUE_RAISE
	elif health > 0 and not is_in_group("damageable"):
		add_to_group("damageable")
	_show()

## How much of him shows, and whether the party's fighters can pick him.
func _show() -> void:
	if _gone:
		return
	if statue:
		modulate.a = 1.0
		if _label != null:
			_label.visible = false
		remove_from_group("unseen")
		return
	modulate.a = 1.0 if seen() else HIDDEN_ALPHA
	if _label != null:
		_label.visible = seen()
	if seen() and is_in_group("unseen"):
		remove_from_group("unseen")
	elif not seen() and not is_in_group("unseen"):
		add_to_group("unseen")

func take_damage(amount: int, source_position: Vector2 = Vector2.ZERO) -> void:
	var was := health
	super.take_damage(amount, source_position)
	if health < was:
		_seen_left = SEEN_SECONDS
		_show()

## The potion again: a violet puff, and he fades.
func _drink() -> void:
	if get_parent() == null:
		return
	var puff := Puff.new(global_position + Vector2(0, -12))
	_fx(puff)

func _power_target() -> Node2D:
	match power:
		"crossbow":
			var hacker := _hacker_in(CROSSBOW_REACH)
			return hacker if hacker != null else _nearest_in(CROSSBOW_REACH)
		"lunge":
			return _nearest_in(LUNGE_REACH)
	return super._power_target()

func _nearest_in(reach: float) -> Node2D:
	var best: Node2D = null
	var best_distance := reach
	for node in _hostiles():
		var distance := global_position.distance_to(node.global_position)
		if distance < best_distance:
			best = node
			best_distance = distance
	return best

func _hacker_in(reach: float) -> Node2D:
	var best: Node2D = null
	var best_distance := reach
	for node in _hostiles():
		if node is RaidSoldier and not node.has_meta("elite_armor") and not OptoFighter.shielded(node):
			var distance := global_position.distance_to(node.global_position)
			if distance < best_distance:
				best = node
				best_distance = distance
	return best

func _begin_power(target: Node2D) -> void:
	if power != "crossbow" and power != "lunge":
		super._begin_power(target)
		return
	_aim = target.global_position
	velocity = Vector2.ZERO
	facing = (_aim - global_position).normalized()
	var from := global_position + Vector2(0, -12)
	var way := Line2D.new()
	way.default_color = Color(VIOLET, 0.5)
	way.z_index = 899
	if power == "crossbow":
		_warn_left = CROSSBOW_WARN
		_power_cooldown = CROSSBOW_EVERY
		way.width = 2.0
		way.points = PackedVector2Array([from, from + (_aim + Vector2(0, -10) - from).normalized() * BOLT_RANGE])
	else:
		_warn_left = LUNGE_WARN
		_power_cooldown = LUNGE_EVERY
		_lunge_dir = facing
		way.width = 6.0
		way.points = PackedVector2Array([global_position + Vector2(0, -3), global_position + Vector2(0, -3) + _lunge_dir * LUNGE_LENGTH])
		shout("For the Republic!")
	_warn_nodes.append(_fx(way))

func _release() -> void:
	if power != "crossbow" and power != "lunge":
		super._release()
		return
	_clear_warning()
	if power == "crossbow":
		var from := global_position + Vector2(0, -12)
		_fx(BanishingBolt.new(self, from, (_aim + Vector2(0, -10) - from).normalized()))
	else:
		_lunge_left = LUNGE_LENGTH
		_lunge_hit.clear()
		# He rushes through people, not round them: only walls stop him.
		for node in _hostiles():
			if node is PhysicsBody2D:
				add_collision_exception_with(node)
				_lunge_hit_bodies.append(node)

## Greblo's lunge: along the line, each of the other team he passes takes the blade.
func _step_lunge(delta: float) -> void:
	var step := minf(LUNGE_SPEED * delta, _lunge_left)
	_lunge_left -= step
	var collision := move_and_collide(_lunge_dir * step)
	for node in _hostiles():
		if not _lunge_hit.has(node) and node.global_position.distance_to(global_position) <= LUNGE_HIT:
			_lunge_hit.append(node)
			try_banish(node)
	if collision != null:
		_lunge_left = 0.0
	if _lunge_left <= 0.0:
		for body in _lunge_hit_bodies:
			if is_instance_valid(body):
				remove_collision_exception_with(body)
		_lunge_hit_bodies.clear()
		var arc := SlashArc.swing(get_parent(), global_position, _lunge_dir, SABRE_REACH, true)
		if arc != null:
			arc.modulate = VIOLET

## The crossbow's Banishing bolt: flies straight and lands on the first of the other team it meets.
class BanishingBolt extends Node2D:
	var krizman: Krizman
	var direction := Vector2.RIGHT
	var travelled := 0.0

	func _init(by: Krizman, start: Vector2, dir: Vector2) -> void:
		krizman = by
		position = start
		direction = dir
		rotation = dir.angle()
		z_index = 900

	func _physics_process(delta: float) -> void:
		if not is_instance_valid(krizman) or not krizman.is_physics_processing():
			if not is_instance_valid(krizman):
				queue_free()
			return
		var step := Krizman.BOLT_SPEED * delta
		position += direction * step
		travelled += step
		var shield := FlagshipAdmin.at_shield(get_tree(), position)
		if shield != null:
			krizman._words(shield, "The shield holds")
			queue_free()
			return
		for node in krizman._hostiles():
			if (node.global_position + Vector2(0, -10)).distance_to(position) <= FlagshipAdmin.STAR_HIT + 2.0:
				krizman.try_banish(node)
				queue_free()
				return
		if travelled >= Krizman.BOLT_RANGE:
			queue_free()

	func _draw() -> void:
		draw_line(Vector2(-7, 0), Vector2(3, 0), Color("4a3a30"), 1.5)
		draw_line(Vector2(3, 0), Vector2(6, 0), FlagshipAdmin.VIOLET, 2.0)
		draw_circle(Vector2(5, 0), 2.0, Color(FlagshipAdmin.VIOLET, 0.5))

## The potion taking hold: a violet puff that spreads and fades.
class Puff extends Node2D:
	var life := 0.5

	func _init(at: Vector2) -> void:
		position = at
		z_index = 901

	func _process(delta: float) -> void:
		life -= delta
		queue_redraw()
		if life <= 0.0:
			queue_free()

	func _draw() -> void:
		var k := 1.0 - life / 0.5
		draw_circle(Vector2.ZERO, 5.0 + 9.0 * k, Color(FlagshipAdmin.VIOLET, 0.45 * (1.0 - k)))
