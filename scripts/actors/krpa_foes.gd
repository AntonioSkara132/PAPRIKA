class_name KrpaFoes
extends RefCounted

## The Krpa versions of the Sokoli and Dvornik (TransferStationWorld).
##
## The Sokoli fight in the scrapyard to take the children back. Each runs off
## at a third of his or her health (SokolEnemy.escaped); the world fades them
## out and, when all three are gone, flies their ship off. Pjeskers cooks for
## the other two where he stands, since Krpa has no kitchen.
##
## Dvornik fights in his plain coat: the MC took his gold armour on Smokva, so
## nothing turns a blow and nothing cracks off. He has more health instead,
## to make up for the plate, and he does not stop to wipe off dirt; he has
## stopped caring. He still throws barrels and tables, and at 0 health he goes
## down on his knees and `defeated` is emitted; the world ends him in a scene.

const SOKOLI_GROUP := "krpa_sokoli"
const DVORNIK_HEALTH := 1400

static func sokol(id: String, world: GameWorld, at: Vector2, stable_id: String) -> SokolEnemy:
	var foe: SokolEnemy
	match id:
		"flasta":
			foe = KrpaFlasta.new()
			foe.configure("flasta", FlastaBoss.ART, at, stable_id)
			foe.escape_share = SokolEnemy.ESCAPE_SHARE
		"pjeskers":
			var cook := KrpaPjeskers.new()
			cook.configure("pjeskers", PjeskersBoss.ART, at, stable_id)
			foe = cook
		"cena":
			foe = CenaBoss.new()
			foe.configure("cena", CenaBoss.ART, at, stable_id)
		_:
			push_error("No Sokol called %s." % id)
			return null
	foe.name = "Krpa_" + id
	foe.relentless = true
	foe.add_to_group(SOKOLI_GROUP)
	return foe

static func dvornik(world: GameWorld, at: Vector2, stable_id: String) -> KrpaDvornik:
	var foe := KrpaDvornik.new()
	foe.name = "Dvornik"
	foe.configure(Dvornik.KIND, Dvornik.ART + "dvornik_plain.png", at, stable_id)
	foe.definition = foe.definition.duplicate()
	foe.definition["max_health"] = DVORNIK_HEALTH
	foe.max_health = DVORNIK_HEALTH
	foe.health = DVORNIK_HEALTH
	return foe

## Flasta runs off at a third of her health, so she never tears her bandages.
class KrpaFlasta extends FlastaBoss:
	func configure(kind: String, texture_path: String, position_in_world: Vector2, stable_id: String) -> void:
		super.configure(kind, texture_path, position_in_world, stable_id)
		escape_share = SokolEnemy.ESCAPE_SHARE

## Pjeskers cooks where he stands for the Sokoli still fighting.
class KrpaPjeskers extends PjeskersBoss:
	func _ready() -> void:
		super._ready()
		stove = global_position
	func _physics_process(delta: float) -> void:
		if not _going_to_stove and not cooking():
			stove = global_position
		super._physics_process(delta)
	func _allies() -> Array[Enemy]:
		var out: Array[Enemy] = []
		if not is_inside_tree():
			return out
		for node in get_tree().get_nodes_in_group(KrpaFoes.SOKOLI_GROUP):
			if node == self or not node is SokolEnemy or not is_instance_valid(node) or node.is_queued_for_deletion():
				continue
			var ally := node as SokolEnemy
			if ally.health > 0 and not ally.has_escaped:
				out.append(ally)
		return out

class KrpaDvornik extends Dvornik:
	const PLAIN := Dvornik.ART + "dvornik_plain.png"
	const KRPA_BANTER := [
		"She left me here. Fine. I'll make it count.",
		"For the Republic. Hear that, Istrator? For the Republic.",
		"Look at this coat. Grey. Like a clerk's.",
		"You took my gold. You won't take this.",
		"Ivo will hear I stood. That's enough.",
		"Rented rooms, rented berths, rented children. What a place to die.",
	]
	const KRPA_CRACKS := ["Is that all?", "I've had worse from Krešo's beer.", "Still standing. Still standing."]
	const KRPA_BEATEN := "...I stood. Tell her I stood."

	## Without his armor he has his plain pace and none of the duel's tricks.
	func _init() -> void:
		pace = 1.0
		tricks = false
		aimed_throws = false

	func _ready() -> void:
		super._ready()
		_sprite.texture = load(PLAIN) as Texture2D

	## No plate: every blow lands in full.
	func is_open() -> bool:
		return not sitting

	func take_damage(amount: int, source_position: Vector2 = Vector2.ZERO) -> void:
		super.take_damage(amount, source_position)
		if _sprite != null and not sitting:
			_sprite.texture = load(PLAIN) as Texture2D

	func _shards() -> void:
		pass

	## No plates to look at: one line and he keeps fighting.
	func _start_crack() -> void:
		shout(String(KRPA_CRACKS[clampi(stage - 1, 0, KRPA_CRACKS.size() - 1)]))

	func _puddle_under() -> Puddle:
		return null

	func _banter(delta: float) -> void:
		_banter_wait -= delta
		if _banter_wait <= 0.0:
			_banter_wait = _rng.randf_range(7.0, 11.0)
			shout(String(KRPA_BANTER[_rng.randi() % KRPA_BANTER.size()]))

	## His Smokva lines about Krešo's tables do not fit the dock.
	func shout(text: String) -> void:
		if text == "Krešo won't miss one table.":
			text = "Nobody will miss one crate."
		elif text == Dvornik.BEATEN_LINE:
			text = KRPA_BEATEN
		super.shout(text)

	func _die() -> void:
		super._die()
		remove_from_group("damageable")
		defeated.emit(persistent_id)
