class_name ArenaTurtleDirector
extends Node

## How one team's Snow Turtles fight together in the arena, copied from
## SmokvaWorld._direct_turtles so the Turtles fight as they do on the Lasta:
## TURTLE_ATTACKERS of them have the turn and go for the opponent with the
## smallest share of health left; the turn passes every TURTLE_TURN_SECONDS to
## those who waited longest, and at once when one of them is left open. Pumpoo
## calls each new turn, and every open Turtle gets one waiting Turtle to guard it.
## It runs at the start of its team's hacker slot (ArenaTeams), so a Turtle's
## view of "party_target" is the other team.
## The one change: an opponent's health share is read for any fighter, not only
## for the MC and the companions, since here the Turtles also fight hackers.

const TURTLE_ATTACKERS := 2
const TURTLE_TURN_SECONDS := 6.0

var teams: ArenaTeams
var team := 0
var turtles: Array[SnowTurtle] = []
var turtle_turn: Array[SnowTurtle] = []
var turtle_turn_time := 0.0

func _init(owner_teams: ArenaTeams, turtle_team: int) -> void:
	teams = owner_teams
	team = turtle_team
	name = "TurtleDirector%d" % team
	process_physics_priority = ArenaTeams.slot_base(team, ArenaTeams.HOSTILE) + 2

func _physics_process(delta: float) -> void:
	var standing: Array[SnowTurtle] = []
	for turtle in turtles:
		if is_instance_valid(turtle) and not turtle.sitting:
			standing.append(turtle)
	if standing.is_empty():
		return
	turtle_turn_time -= delta
	turtle_turn = turtle_turn.filter(func(turtle: SnowTurtle) -> bool: return turtle in standing and not turtle.is_open())
	var ready := standing.filter(func(turtle: SnowTurtle) -> bool: return not turtle.is_open())
	var wanted := mini(TURTLE_ATTACKERS, ready.size())
	var new_turn := turtle_turn_time <= 0.0
	if new_turn or turtle_turn.size() < wanted:
		if new_turn:
			turtle_turn.clear()
			turtle_turn_time = TURTLE_TURN_SECONDS
		var waiting := ready.filter(func(turtle: SnowTurtle) -> bool: return not (turtle in turtle_turn))
		waiting.sort_custom(func(a: SnowTurtle, b: SnowTurtle) -> bool: return _turn_claim(a) > _turn_claim(b))
		var called: Array[SnowTurtle] = []
		while turtle_turn.size() < wanted and not waiting.is_empty():
			var next: SnowTurtle = waiting.pop_front()
			turtle_turn.append(next)
			called.append(next)
		_call_turn(called, standing)
	var everyone := standing.size() <= TURTLE_ATTACKERS
	for turtle in standing:
		turtle.on_turn = everyone or turtle in turtle_turn
		turtle.waited = 0.0 if turtle.on_turn else turtle.waited + delta
		turtle.focus_target = _weakest_opponent(turtle) if turtle.on_turn else null
	_post_guards(standing)

func _turn_claim(turtle: SnowTurtle) -> float:
	var claim := turtle.waited
	if is_instance_valid(turtle.guarding):
		claim -= 100.0
	if turtle.low_health():
		claim -= 200.0
	return claim

func _call_turn(called: Array[SnowTurtle], standing: Array[SnowTurtle]) -> void:
	if called.is_empty() or standing.size() <= TURTLE_ATTACKERS:
		return
	var pumpoo: SnowTurtle
	for turtle in standing:
		if turtle.kind() == "pumpoo":
			pumpoo = turtle
	if pumpoo == null or pumpoo.is_open():
		return
	var names := []
	for turtle in called:
		if turtle != pumpoo:
			names.append(String(turtle.definition.get("name", turtle.kind())))
	if names.is_empty():
		return
	pumpoo.shout(("%s, with me!" if pumpoo in called else "%s, go!") % " and ".join(names))

## The opponent with the smallest share of health left that `turtle` can see;
## the MC is picked on a tie, as on the Lasta.
func _weakest_opponent(turtle: SnowTurtle) -> Node2D:
	var best: Node2D
	var best_share := INF
	for body in turtle._visible_party():
		var share := teams.health_share(body)
		if body is Player:
			share -= 0.01
		if share < best_share:
			best = body
			best_share = share
	return best

func _post_guards(standing: Array[SnowTurtle]) -> void:
	for turtle in standing:
		if is_instance_valid(turtle.guarding) and (turtle.guarding.sitting or not turtle.guarding.is_open() or turtle.on_turn or turtle.is_open()):
			turtle.guarding = null
	for open_turtle in standing:
		if not open_turtle.is_open():
			continue
		var guarded := standing.any(func(turtle: SnowTurtle) -> bool: return turtle.guarding == open_turtle)
		if guarded:
			continue
		var guard: SnowTurtle
		var best := INF
		for turtle in standing:
			if turtle == open_turtle or turtle.on_turn or turtle.is_open() or is_instance_valid(turtle.guarding):
				continue
			var distance := turtle.global_position.distance_to(open_turtle.global_position)
			if distance < best:
				guard = turtle
				best = distance
		if guard != null:
			guard.guarding = open_turtle
			guard.shout("I've got you, %s!" % String(open_turtle.definition.get("name", open_turtle.kind())))
