class_name ArenaProxy
extends Enemy

## An invisible stand-in that lets the party's fighters (the MC, Donat, Davor,
## Opto, Olgra) be attacked by other party fighters in the arena.
##
## The companions find whom to hit through GameWorld.nearest_hostile, which
## returns only an Enemy, and Donat's slash looks only at Enemy nodes. So a
## companion on the other team can never pick the MC or Davor as a target. Each
## party fighter therefore gets one of these: it stands on the fighter, is put
## in "damageable" while the other team's party fighters move (ArenaTeams), and
## hands every hit it takes to the fighter it stands for. A push it gets (Opto's
## ring) moves that fighter by the same amount.
## It has no body, no sprite and no AI of its own; the hackers never see it,
## because they look for victims in "party_target", where the real fighter is.

var fighter: Node2D
var team := -1
## Every hit handed on, for the smoke test: {amount, lost, by_team}. `lost` is
## the health the fighter lost to it (0 when armor, a shield or the short
## invulnerability after a hit stopped it), `by_team` the team whose slot was
## running when the hit came.
var hits: Array[Dictionary] = []
var _placed := Vector2.INF

func _init(for_fighter: Node2D, fighter_team: int) -> void:
	fighter = for_fighter
	team = fighter_team
	name = "Proxy_%s" % for_fighter.name
	enemy_id = "arena_proxy"
	definition = {"name": "proxy", "armor": 0}
	max_health = 1
	health = 1
	collision_layer = 0
	collision_mask = 0

## Enemy._ready builds the sprite, label and collision shape; a proxy needs none.
func _ready() -> void:
	pass

func _physics_process(_delta: float) -> void:
	pass

## Moves onto the fighter. If something pushed the proxy since it was last
## placed, the fighter is moved by the same amount first.
func place() -> void:
	if not is_instance_valid(fighter):
		return
	if _placed.is_finite():
		var shift := global_position - _placed
		if shift.length_squared() > 0.01 and fighter is CharacterBody2D:
			(fighter as CharacterBody2D).move_and_collide(shift)
	global_position = fighter.global_position
	_placed = global_position

func take_damage(amount: int, source_position: Vector2 = Vector2.ZERO) -> void:
	if is_instance_valid(fighter) and fighter.has_method("take_damage"):
		var before := fighter_health()
		fighter.take_damage(amount, source_position)
		var teams := get_parent() as ArenaTeams
		hits.append({"amount": amount, "lost": before - fighter_health(), "by_team": teams.active_team if teams != null else -1})

## The fighter's health: GameState.health for the MC, 0 once he is knocked out
## (a knock-out restores his health as he respawns).
func fighter_health() -> int:
	if fighter is Player:
		var teams := get_parent() as ArenaTeams
		return 0 if teams != null and teams.mc_beaten else GameState.health
	if fighter is RaidSoldier:
		return (fighter as RaidSoldier).health
	return 0

## A squad fighter's blow on `target`, so Donat's evade can read it
## (RaidSoldier.seconds_until_hit). The MC's blows are not read.
func seconds_until_hit(target: Node2D) -> float:
	if is_instance_valid(fighter) and fighter is RaidSoldier:
		return (fighter as RaidSoldier).seconds_until_hit(target)
	return INF
