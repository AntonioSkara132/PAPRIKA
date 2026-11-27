class_name OlgraFighter
extends RaidSoldier

## A level-15 KUD fighter. Listening reveals spoken clues, not thoughts or targets.
## In a fight she also hears blows being readied (OlgraHearing): an enemy's red
## warning (arc, ring or line) that covers her makes her hop out of it, and one
## that covers the MC, or a vanilla enemy winding up a strike at them, makes her
## call out to warn them. She does it at most once every WARN_EVERY seconds, so
## it is a help and not a shield: the hop is the Raid soldier's own (invulnerable
## in the air), and the MC still has to move.
const LEVEL := 15
const FULL_HEALTH := 720
const ARMOR := 6
const DAMAGE := 48
const ART := "res://assets/art/rock77/olgra.png"
## Seconds between her warnings, and between her listening checks.
const WARN_EVERY := 6.0
const HEAR_EVERY := 0.1
## The shortest hop worth taking out of a warned blow.
const HOP_OUT := 16.0

## What she heard, for tests.
var hopped_out := 0
var warnings_made := 0
var _warn_wait := 0.0
var _hear_wait := 0.0

static func create(world: GameWorld, at: Vector2) -> OlgraFighter:
	var body := OlgraFighter.new()
	body.name = "PartyOlgra"
	body.configure("olgra", "Olgra", ART, at, "sword", 0, world)
	body.max_health = FULL_HEALTH
	body.health = FULL_HEALTH
	body.armor = ARMOR
	body.strike_damage = DAMAGE
	body.strike_cooldown = 0.7
	body.speed = 90.0
	body.follow_sight = 160.0
	return body

func _physics_process(delta: float) -> void:
	if not controlled and not down and not returning and not leaping() and _world != null and _world.player != null:
		_hear(delta)
	super._physics_process(delta)

## Listens for blows being readied. A warned blow that covers her: hop out.
## One that covers the MC: call out.
func _hear(delta: float) -> void:
	_warn_wait = maxf(0.0, _warn_wait - delta)
	_hear_wait -= delta
	if _hear_wait > 0.0:
		return
	_hear_wait = HEAR_EVERY
	var tree := get_tree()
	var mine := OlgraHearing.areas_hitting(tree, global_position)
	if not mine.is_empty() and _world.get("tiled_loader") != null:
		var away := (global_position - (mine[0] as Node2D).global_position).normalized()
		if away == Vector2.ZERO:
			away = Vector2.DOWN
		for direction: Vector2 in [away, away.orthogonal(), -away.orthogonal()]:
			if _hop(direction, HOP_OUT):
				hopped_out += 1
				_warn("Move!")
				return
	var leader := _world.party_leader()
	if leader == null or leader == self or _warn_wait > 0.0:
		return
	if not OlgraHearing.areas_hitting(tree, leader.global_position).is_empty() or _winding_up_at(leader):
		_warn("Look out!")

func _winding_up_at(target: Node2D) -> bool:
	for node in get_tree().get_nodes_in_group("damageable"):
		if node is Enemy and (node as Enemy).state == Enemy.State.TELEGRAPH and (node as Enemy)._attack_target == target:
			return true
	return false

func _warn(text: String) -> void:
	if _warn_wait > 0.0:
		return
	_warn_wait = WARN_EVERY
	warnings_made += 1
	OlgraHearing.callout(self, text)
	GameState.notify("Olgra: \"%s\"" % text)
