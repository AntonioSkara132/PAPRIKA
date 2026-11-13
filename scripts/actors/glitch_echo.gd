class_name GlitchEcho
extends Node2D

## The copy of the MC that Repeat (Glitching II, Player.glitch_repeat) leaves
## where an attack was made: a see-through cyan figure that jitters a pixel or
## two, makes the same attack again GLITCH.repeat_delay seconds later, and
## then flickers out. It does not move and cannot be hit.
##
## `blow` is what Player._remember_blow kept: "at" and "facing", "ranged",
## "damage", "reach", "phased", and for an arrow "blast_damage" and
## "blast_radius". A sword copy hits the nearest body in front of it within
## reach, from where it stands; a bow copy fires the same arrow (same damage,
## same Fire Bolt burst) from the same spot and takes nothing from the pack.
## A phased blow stays phased. The MC's repeat_struck signal reports what the
## copy hit.

const JITTER_SECONDS := 0.05
const FADE_SECONDS := 0.25

var player: Player
var blow := {}
var _sprite: Sprite2D
var _ghost: Sprite2D
var _wait := 0.0
var _jitter := 0.0
var _struck := false
var _rng := RandomNumberGenerator.new()

## Leaves a copy of `body` (drawn from its `sprite`) to repeat `blow`.
static func leave(body: Player, sprite: Sprite2D, what: Dictionary) -> GlitchEcho:
	var echo := GlitchEcho.new()
	echo.name = "GlitchEcho"
	echo.player = body
	echo.blow = what
	echo._wait = float(GameData.GLITCH.repeat_delay)
	echo.global_position = what["at"]
	echo.z_index = 100 + int((what["at"] as Vector2).y)
	body.get_parent().add_child(echo)
	echo._build(sprite)
	return echo

func _build(source: Sprite2D) -> void:
	for color: Color in [Color(1.0, 0.3, 0.9, 0.3), Color(0.35, 1.0, 1.0, 0.6)]:
		var copy := Sprite2D.new()
		if source != null:
			copy.texture = source.texture
			copy.position = source.position
			copy.flip_h = source.flip_h
		copy.centered = false
		copy.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		copy.modulate = color
		add_child(copy)
		if color.r > 0.5:
			_ghost = copy
		else:
			_sprite = copy

func _physics_process(delta: float) -> void:
	_jitter -= delta
	if _jitter <= 0.0 and _sprite != null:
		_jitter = JITTER_SECONDS
		var rest := _ghost.position if _ghost != null else _sprite.position
		_sprite.position = rest + Vector2(_rng.randi_range(-1, 1), 0)
		_sprite.visible = _rng.randf() > 0.08
	if _struck:
		return
	_wait -= delta
	if _wait <= 0.0:
		strike()

## Makes the attack again, then fades out.
func strike() -> void:
	if _struck:
		return
	_struck = true
	var toward: Vector2 = blow["facing"]
	var reach := float(blow["reach"])
	var phased := bool(blow.get("phased", false))
	if bool(blow["ranged"]):
		var projectile := Projectile.new()
		get_parent().add_child(projectile)
		projectile.configure(global_position + toward * 10.0 + Vector2(0, -7), toward, int(blow["damage"]), 190.0, reach, true)
		if int(blow.get("blast_damage", 0)) > 0:
			projectile.set_blast(int(blow["blast_damage"]), float(blow["blast_radius"]))
		projectile.phased = phased
		projectile.on_hit = _report
	else:
		var target := Player.nearest_damageable(get_tree(), global_position, toward, reach)
		if target != null:
			Player.land_blow(target, int(blow["damage"]), global_position, phased)
		_report(target)
		var line := Line2D.new()
		line.width = 3.0
		line.default_color = GlitchFx.CYAN
		line.points = PackedVector2Array([toward * 7.0 + Vector2(0, -7), toward * reach + Vector2(0, -7)])
		line.z_index = 950
		add_child(line)
	var fade := create_tween()
	fade.tween_property(self, "modulate:a", 0.0, FADE_SECONDS)
	fade.tween_callback(queue_free)

func _report(target: Node2D) -> void:
	if is_instance_valid(player):
		player.repeat_struck.emit(target, global_position)
