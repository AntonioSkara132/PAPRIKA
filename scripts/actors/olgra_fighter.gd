class_name OlgraFighter
extends RaidSoldier

## A level-15 KUD fighter. Listening reveals spoken clues, not thoughts or targets.
const LEVEL := 15
const FULL_HEALTH := 720
const ARMOR := 6
const DAMAGE := 48
const ART := "res://assets/art/rock77/olgra.png"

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
