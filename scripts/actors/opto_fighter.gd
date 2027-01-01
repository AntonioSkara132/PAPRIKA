class_name OptoFighter
extends RaidSoldier

## Opto as a party member, from the Kiwi raid on Skamp onwards (SkampWorld,
## and the travelling party on Smokva). He fights with a boat hook, weakly, and
## has powers of his own, each with a cooldown. The rings and the shield show
## a warning before they take effect.
##
## Before Davor trains him on the flight from Skamp (trained, set by
## SmokvaWorld when the last of the Skamp flight drills is done; during the
## drills he already has the trained powers, see practising):
## - Ring (ring_attack): a faint yellow ring shows at its full reach while a
##   bright one grows from his feet for RING_WARN_SECONDS; then the ring bursts
##   out, RING_DAMAGE to every enemy within RING_RADIUS, pushed RING_PUSH away
##   from him. Kiwis up in the air or under the ground are out of its reach
##   (SkampKiwi.out_of_reach). Cooldown RING_COOLDOWN.
## - Shield (raise_shield): sparks and a growing yellow bubble for
##   SHIELD_WARN_SECONDS, then the bubble (OptoShield) stands where he raised it
##   for SHIELD_SECONDS, SHIELD_RADIUS across: nobody of the party inside it,
##   Opto included, takes damage (OptoFighter.shielded, asked by
##   RaidSoldier.take_damage and Player.take_damage), and hostile arrows and
##   bolts that reach it stop there. Cooldown SHIELD_COOLDOWN.
## In his body Space is the ring, or a boat hook strike while the ring is
## cooling down, and Shift raises the shield.
##
## After the training:
## - Large Ring (X, glitch_combo): the ring above.
## - Small Ring (Space, small_ring_attack): SMALL_RING_DAMAGE within
##   SMALL_RING_RADIUS, a short push, a SMALL_RING_WARN_SECONDS warning and a
##   SMALL_RING_COOLDOWN cooldown. While it cools down Space is the boat hook.
## - Shield (Shift): the bubble moves with him for MOVING_SHIELD_SECONDS, and
##   he walks at SHIELD_SPEED_SHARE of his speed while it is up.
## - Golden Armor (C, glitch_evade, golden_armor): his armor is GOLDEN_ARMOR
##   for GOLDEN_ARMOR_SECONDS, and he shines gold. Cooldown GOLDEN_ARMOR_COOLDOWN.
## The shield and the Golden Armor are never up together: raising one ends
## the other.
##
## On his own he raises the shield whenever it is ready and somebody it would
## cover has an enemy within SHIELD_THREAT, is below SHIELD_HURT_SHARE of their
## health in a fight, or someone within SHIELD_HELP_DISTANCE is below
## SHIELD_HELP_SHARE (_wants_shield). Every fight starts with all his powers
## ready (revive). He uses the ring when at least two enemies it can reach are inside
## it. After the training he also uses the Small Ring when an enemy is inside
## its reach, and the Golden Armor when he is hurt while no shield is up.
## In a fight on his own on "follow" (Q) he stays back to support
## (_support_step): while an enemy is within SUPPORT_SIGHT of the body the
## player is in, he stands SUPPORT_DISTANCE behind that body, on the side away
## from the nearest enemy to it, close enough that the Large Ring reaches the
## enemies at that body. While supporting he uses the Large Ring on a single
## enemy too, and the boat hook only on an enemy that comes within
## SUPPORT_CLOSE of him; when it is gone he steps back out. On "attack" (T)
## he goes for the enemies himself, as RaidSoldier does. Like
## Donat and Davor he has half his health while the player is in his body
## (RaidSoldier.halve_when_controlled).
##
## After Dvornik is beaten on Smokva (DVORNIK_FLAG, see dvornik_bonus) he has
## DVORNIK_HEALTH_BONUS more autonomous health (+20 while controlled), both shields last DVORNIK_SHIELD_SHARE
## times as long, and his hits are DVORNIK_DAMAGE_SHARE as hard (trained_damage).
##
## The shield ball, two moves learned one at a time (GameState.learn_opto_move,
## the flags "opto_move_ball_run" and "opto_move_ball_roll"):
## - Ball Run (ball_run): the shield closes into a ball around him and he
##   rolls at BALL_RUN_SPEED for up to BALL_RUN_SECONDS, steered with the
##   movement keys; with no key held he keeps rolling the way he was going.
##   Nothing hurts him inside it, and every enemy the ball touches takes
##   BALL_RUN_DAMAGE once and is pushed BALL_RUN_PUSH aside. He cannot attack or
##   use another power while rolling. Cooldown BALL_RUN_COOLDOWN.
## - Ball Roll (ball_roll): an empty ball (ShieldBall) rolls away from him at
##   BALL_ROLL_SPEED. Every enemy it passes through takes BALL_ROLL_DAMAGE once
##   and is pushed BALL_ROLL_PUSH; it bounces off walls BALL_ROLL_BOUNCES times
##   and fades at the next wall or after BALL_ROLL_SECONDS. Cooldown
##   BALL_ROLL_COOLDOWN.
## Both are on G in his body (_input): holding G is Ball Run, and letting go,
## or the run's time running out with G still held, lets the ball roll on
## without him the way he was rolling (release_ball). A run held only briefly
## costs a share of BALL_RUN_COOLDOWN, at least BALL_RUN_MIN_COOLDOWN_SHARE of
## it, so a tap of G works as a throw. With Ball Run on cooldown or not
## learned, G is Ball Roll at once.
## The ball is his shield in another shape, so the rule for the shield holds
## for it: starting Ball Run ends the Golden Armor and closes a moving bubble
## into the ball. G is the MC's Phase Strike key; in Opto's body it did nothing
## before, so it is free for him. Player._glitch_key gives a companion's body
## nothing for it, so Opto reads it himself (_input) while the player is in his
## body.
## Shield Link (Z in his body, shield_link, learned as the opto move
## "shield_link"): a yellow line from him to one ally of the party (ShieldLink).
## The damage that ally takes goes into the line instead (link_absorbs, asked by
## Player.take_damage and RaidSoldier.take_damage), up to LINK_HP in all; a hit
## bigger than what is left passes the rest on. The line breaks when it has
## taken LINK_HP, after LINK_SECONDS, when the ally gets further than
## LINK_BREAK from him, when an enemy steps onto the line between them
## (LINK_CUT_WIDTH, not within LINK_CUT_END of either end), or when he goes down.
## In his body the player picks the ally: holding Z and pressing a body key
## (1 for the MC's body, 2 to 4 for the companions, the numbers that switch
## bodies) links that ally, within LINK_RANGE; while Z is held the number does
## not switch bodies. Z alone ends a link that is up. Cooldown LINK_COOLDOWN,
## from when he links. On his own he links an ally below
## LINK_HELP_SHARE of their health with an enemy within LINK_HELP_CLOSE of them.
## On his own he rolls the ball at an enemy when another enemy stands close to
## its line, and uses Ball Run to catch up when he is far behind the player's
## body with an enemy near it and an open straight line there, or to get away
## when an enemy is on him and he is badly hurt.

signal ring_burst(kind: String, targets: Array)

const MAX_HEALTH_OPTO := 120
const ARMOR_OPTO := 2
const SPEED_OPTO := 90.0
const RING_RADIUS := 56.0
const RING_DAMAGE := 34
const RING_PUSH := 40.0
const RING_WARN_SECONDS := 0.45
const RING_COOLDOWN := 5.0
const SMALL_RING_RADIUS := 30.0
const SMALL_RING_DAMAGE := 14
const SMALL_RING_PUSH := 14.0
const SMALL_RING_WARN_SECONDS := 0.15
const SMALL_RING_COOLDOWN := 1.2
const SHIELD_RADIUS := 40.0
const SHIELD_WARN_SECONDS := 0.4
const SHIELD_SECONDS := 4.0
const MOVING_SHIELD_SECONDS := 5.0
const SHIELD_SPEED_SHARE := 0.7
const SHIELD_COOLDOWN := 12.0
const SHIELD_HELP_DISTANCE := 70.0
const SHIELD_HELP_SHARE := 0.4
const SHIELD_THREAT := 60.0
const SHIELD_HURT_SHARE := 0.75
## Support: how far behind the player's body he stands, how close an enemy
## must come before he fights it with the boat hook, and how far from the
## player's body an enemy counts.
const SUPPORT_DISTANCE := 22.0
const SUPPORT_CLOSE := 30.0
const SUPPORT_SIGHT := 140.0
## The power-up after Dvornik.
const DVORNIK_FLAG := "smokva_dvornik_beaten"
const DVORNIK_HEALTH_BONUS := 40
const DVORNIK_SHIELD_SHARE := 1.25
const GOLDEN_ARMOR := 10
const GOLDEN_ARMOR_SECONDS := 6.0
const GOLDEN_ARMOR_COOLDOWN := 18.0
const YELLOW := Color(1.0, 0.86, 0.25)
const GOLD_TINT := Color(1.45, 1.2, 0.45)
## The story flag set when Davor's drills on the flight from Skamp are done.
const TRAINED_FLAG := "skamp_flight_trained"
## The shield ball.
const BALL_RUN_SPEED := 210.0
const BALL_RUN_SECONDS := 2.5
const BALL_RUN_COOLDOWN := 9.0
## The least share of BALL_RUN_COOLDOWN a run costs, however briefly G is held.
const BALL_RUN_MIN_COOLDOWN_SHARE := 0.15
const BALL_RUN_RADIUS := 13.0
const BALL_RUN_DAMAGE := 14
const BALL_RUN_PUSH := 28.0
const BALL_ROLL_SPEED := 190.0
const BALL_ROLL_RADIUS := 9.0
const BALL_ROLL_DAMAGE := 22
const BALL_ROLL_PUSH := 36.0
const BALL_ROLL_BOUNCES := 2
const BALL_ROLL_SECONDS := 2.2
const BALL_ROLL_COOLDOWN := 4.0
## Shield Link.
const LINK_HP := 60
const LINK_SECONDS := 8.0
const LINK_COOLDOWN := 14.0
const LINK_RANGE := 130.0
const LINK_BREAK := 170.0
const LINK_CUT_WIDTH := 5.0
const LINK_CUT_END := 14.0
const LINK_HELP_SHARE := 0.6
const LINK_HELP_CLOSE := 40.0
## On his own: Ball Run to catch up from further than this behind the player's
## body, or to get away below this share of his health with an enemy this close.
const BALL_RUN_CATCH_UP := 170.0
const BALL_RUN_ESCAPE_SHARE := 0.3
const BALL_RUN_ESCAPE_CLOSE := 26.0
## On his own: how far he rolls the ball, and how close to its line a second
## enemy must stand.
const BALL_ROLL_SIGHT := 150.0
const BALL_ROLL_LINE := 18.0

var ring_cooldown := 0.0
var small_ring_cooldown := 0.0
var shield_cooldown := 0.0
var armor_cooldown := 0.0
## Seconds of Golden Armor left; 0 when it is not on.
var golden_left := 0.0
## "ring", "small_ring" or "shield" while its warning shows, "" otherwise.
var casting := ""
## The bubble that moves with him, after the training.
var moving_shield: OptoShield
## True while Davor's drills on the flight from Skamp run (LastaTraining): he
## has the trained powers to practise with before the training is done.
var practising := false
## True while the moving bubble slows him down.
## Set where the shield is needed for something the world does itself (the tunnels under
## Touch and the last battle): on his own he then raises it only for someone badly hurt.
var saves_shield := false
var _slowed := false
var _glow: Node2D
var _cast_left := 0.0
var _cast_fx: Node2D
## True while _support_step has him standing behind the player's body.
var _supporting := false
var ball_run_cooldown := 0.0
var link_cooldown := 0.0
## The Shield Link he holds now, or null.
var link: ShieldLink
## True while the player holds Z in his body, so a body key links that ally.
var _link_key_held := false
## True once a body key was pressed during this hold of Z.
var _link_number_used := false
var ball_roll_cooldown := 0.0
## Seconds of Ball Run left; 0 when he is not rolling.
var rolling_left := 0.0
## The way the ball rolls.
var _roll_direction := Vector2.DOWN
## The enemies the ball has already hit in this run.
var _run_hit: Array[Node2D] = []
var _ball_fx: Node2D
## True while the player holds G in his body to keep a Ball Run going.
var _ball_key_held := false
const Shapes := preload("res://scripts/actors/opto_shapes.gd")
var shapes: Shapes
## Set by the hacker arena for the cruiser Opto: fights for him on his own, in
## place of the AI below.
var brain: ArenaOptoAi

func _ready() -> void:
	super._ready()
	halve_when_controlled = true
	add_to_group("opto")

## Opto set up as a party member in `world` at `at`.
static func create(world: GameWorld, at: Vector2, slot_index: int) -> OptoFighter:
	var opto := OptoFighter.new()
	opto.name = "PartyOpto"
	opto.configure("opto", "Opto", "res://assets/art/skamp/opto.png", at, "spear", slot_index, world)
	opto.max_health = full_health()
	opto.health = opto.max_health
	opto.armor = ARMOR_OPTO
	opto.speed = SPEED_OPTO
	opto.strike_damage = trained_damage(BOAT_HOOK_DAMAGE)
	opto.strike_cooldown = trained_cooldown(0.8)
	opto.follow_sight = 110.0
	return opto

## True once Dvornik is beaten: more health, longer shields and DVORNIK_DAMAGE_SHARE
## harder hits.
static func dvornik_bonus() -> bool:
	return GameState.defeated_persistent_enemies.has(DVORNIK_FLAG)

## His maximum health on his own.
static func full_health() -> int:
	return MAX_HEALTH_OPTO + (DVORNIK_HEALTH_BONUS if dvornik_bonus() else 0) + (GameState.PHOENIX_OPTO_HEALTH_BONUS if GameState.defeated_persistent_enemies.has(GameState.PHOENIX_TRAINING_REWARD_FLAG) else 0)

## How long the shield stands (`moving`: the bubble that moves with him).
static func shield_seconds(moving: bool) -> float:
	return (MOVING_SHIELD_SECONDS if moving else SHIELD_SECONDS) * (DVORNIK_SHIELD_SHARE if dvornik_bonus() else 1.0)

## Gives this Opto the health from the power-up after Dvornik, when the flag
## has just been set; while the player is in his body he gets half of it. His
## boat hook takes the harder hit at the same time.
func grow_to_full_health() -> void:
	strike_damage = trained_damage(BOAT_HOOK_DAMAGE)
	var full := full_health()
	if controlled and _full_max_health > 0:
		if _full_max_health < full:
			health += ceili((full - _full_max_health) / 2.0)
			_full_max_health = full
			max_health = ceili(full / 2.0)
	elif max_health < full:
		health += full - max_health
		max_health = full
	health = mini(health, max_health)
	if _health_bar != null:
		_refresh_health_bar()

## Fights and new tries revive everybody to full health; his powers are ready then too.
func revive(new_health: int) -> void:
	super.revive(new_health)
	if new_health >= max_health:
		ready_powers()

func ready_powers() -> void:
	ring_cooldown = 0.0
	small_ring_cooldown = 0.0
	shield_cooldown = 0.0
	armor_cooldown = 0.0
	ball_run_cooldown = 0.0
	ball_roll_cooldown = 0.0
	link_cooldown = 0.0

## True once Davor has trained him on the flight from Skamp.
static func trained() -> bool:
	return GameState.defeated_persistent_enemies.has(TRAINED_FLAG)

## True when he has the trained powers: after the training, or in a drill.
func new_powers() -> bool:
	return practising or trained()

func ring_ready() -> bool:
	return ring_cooldown <= 0.0 and casting == "" and not down and not rolling() and not KizaruSeal.stops(self)

func small_ring_ready() -> bool:
	return new_powers() and small_ring_cooldown <= 0.0 and casting == "" and not down and not rolling() and not KizaruSeal.stops(self)

func armor_ready() -> bool:
	return new_powers() and armor_cooldown <= 0.0 and casting == "" and not down and not rolling() and not KizaruSeal.stops(self)

func shield_up() -> bool:
	return is_instance_valid(moving_shield) and not moving_shield.is_queued_for_deletion()

func golden() -> bool:
	return golden_left > 0.0

func shield_ready() -> bool:
	return shield_cooldown <= 0.0 and casting == "" and not down and not rolling() and not KizaruSeal.stops(self)

## His rings, the shield ball and the boat hook hit DVORNIK_DAMAGE_SHARE as hard
## after Dvornik is beaten, and TRAINED_DAMAGE_SHARE as hard again after
## Gregorio's training in Phoenix (GameState.PHOENIX_TRAINING_REWARD_FLAG), 1.44
## times in all with both. After the training his basic attacks (the Small Ring and the boat hook) come
## TRAINED_SPEED_SHARE as often.
const TRAINED_DAMAGE_SHARE := 1.2
const DVORNIK_DAMAGE_SHARE := 1.2
const BOAT_HOOK_DAMAGE := 12
const TRAINED_SPEED_SHARE := 1.2

static func trained_cooldown(base: float) -> float:
	if GameState.defeated_persistent_enemies.has(GameState.PHOENIX_TRAINING_REWARD_FLAG):
		return base / TRAINED_SPEED_SHARE
	return base

static func trained_damage(base: int) -> int:
	var share := 1.0
	if dvornik_bonus():
		share *= DVORNIK_DAMAGE_SHARE
	if GameState.defeated_persistent_enemies.has(GameState.PHOENIX_TRAINING_REWARD_FLAG):
		share *= TRAINED_DAMAGE_SHARE
	return int(round(base * share))

## True once he has learned the shield-ball move `move` ("ball_run", "ball_roll").
static func knows_ball(move: String) -> bool:
	return GameState.knows_opto_move(move)

## The shield-ball moves he knows with their key, for the inventory, such as
## "Opto: hold G Ball Run, let go Ball Roll"; "" if none.
static func ball_moves_text() -> String:
	var run := knows_ball("ball_run")
	var roll := knows_ball("ball_roll")
	if run and roll:
		return "Opto: hold G Ball Run, let go Ball Roll"
	if run:
		return "Opto: hold G Ball Run"
	if roll:
		return "Opto: G Ball Roll"
	return ""

## Opto's moves learned through the story with their keys, for the inventory:
## the shield ball, Shield Link and the shapes he can make; "" if none.
static func moves_text() -> String:
	var parts := []
	var ball := ball_moves_text()
	if ball != "":
		parts.append(ball.trim_prefix("Opto: "))
	if GameState.knows_opto_move("shield_link"):
		parts.append("Z Shield Link")
	for shape: String in Shapes.KEYS:
		if Shapes.knows(shape):
			parts.append(Shapes.KEYS[shape])
	return "" if parts.is_empty() else "Opto: " + "  ".join(parts)

func rolling() -> bool:
	return rolling_left > 0.0

func linked() -> bool:
	return is_instance_valid(link) and not link.ending()

func link_ready() -> bool:
	return GameState.knows_opto_move("shield_link") and link_cooldown <= 0.0 and not linked() and casting == "" and not down and not rolling() and not KizaruSeal.stops(self)

## The allies of the party he can link now, within LINK_RANGE.
func link_allies() -> Array[Node2D]:
	var found: Array[Node2D] = []
	for body in get_tree().get_nodes_in_group("party_target"):
		if body == self or not body is Node2D or not (body as Node2D).visible:
			continue
		if global_position.distance_to((body as Node2D).global_position) <= LINK_RANGE:
			found.append(body as Node2D)
	return found

## Shield Link to `ally`, an ally of the party within LINK_RANGE. False when it
## is not ready or `ally` is not one he can link.
func shield_link(ally: Node2D) -> bool:
	if not link_ready() or ally == null or not link_allies().has(ally):
		return false
	link_cooldown = LINK_COOLDOWN
	link = ShieldLink.new()
	link.setup(self, ally)
	get_parent().add_child(link)
	KizaruSeal.power_used(self, "shield_link")
	return true

func end_link() -> void:
	if linked():
		link.end()

## The body body key `index` takes the player to (0 the MC's, 1 and up the
## companions), or null when the world has no such body.
func _body_for_key(index: int) -> Node2D:
	if index == 0:
		return _world.player
	var party: TravelParty = _world.get("party") as TravelParty
	if party == null or index > party.companions.size():
		return null
	return party.companions[index - 1]

## A body key `index` pressed while Z is held: links that ally, or says why not.
func _link_by_key(index: int) -> void:
	var ally := _body_for_key(index)
	if ally == null:
		return
	if ally == self:
		GameState.notify("Opto cannot link himself.")
	elif linked():
		if link.ally == ally:
			end_link()
		else:
			GameState.notify("The Shield Link is already up. Z alone ends it.")
	elif not GameState.knows_opto_move("shield_link"):
		return
	elif link_cooldown > 0.0:
		GameState.notify("Shield Link is not ready (%.1f s)." % link_cooldown)
	elif not link_allies().has(ally):
		GameState.notify("Too far away for the Shield Link.")
	else:
		shield_link(ally)

## The damage of `amount` that gets past the Shield Link on `body`: all of it
## when no link holds `body`, otherwise what is left over once the link has
## taken what it still can.
static func link_absorbs(body: Node2D, amount: int) -> int:
	if body == null or not body.is_inside_tree() or amount <= 0:
		return amount
	for node in body.get_tree().get_nodes_in_group("opto_link"):
		if node is ShieldLink and (node as ShieldLink).ally == body and not node.is_queued_for_deletion():
			return (node as ShieldLink).absorb(amount)
	return amount

func ball_run_ready() -> bool:
	return knows_ball("ball_run") and ball_run_cooldown <= 0.0 and casting == "" and not down and not rolling() and not KizaruSeal.stops(self)

func ball_roll_ready() -> bool:
	return knows_ball("ball_roll") and ball_roll_cooldown <= 0.0 and casting == "" and not down and not rolling() and not KizaruSeal.stops(self)

## True when `body` stands inside one of Opto's shields and is on his side.
## Every take_damage of the party asks this (Player, RaidSoldier, Enemy for the
## Turtles and other allied Enemies, KudFighter, squad Villagers), so a blow,
## a blast, a thrown building or a wall slam all stop at the bubble.
## In a fight run by ArenaTeams (the arena, Ambar and the other team fights)
## the bubbles are in ArenaTeams.shields with a team, and they protect
## everyone of that team at any moment, inside the slots or not. The group
## "opto_shield" is switched per slot there for the shot checks of other
## scripts, so it is not asked for those bubbles. Any other bubble protects
## everyone in it but the hostile Enemies.
static func shielded(body: Node2D) -> bool:
	if body == null or not body.is_inside_tree():
		return false
	var tree := body.get_tree()
	var world := tree.get_first_node_in_group("game_world")
	var teams = world.get("teams") if world != null else null
	var arena: ArenaTeams = teams if teams is ArenaTeams else null
	if arena != null and not arena.shields.is_empty():
		var team := arena.team_of(body)
		if team < 0 and body is Player:
			team = 0
		if team >= 0:
			for shield in arena.shields:
				if is_instance_valid(shield) and shield is OptoShield and not shield.is_queued_for_deletion() \
						and int(arena.helper_team.get(shield.get_instance_id(), -1)) == team and (shield as OptoShield).covers(body.global_position):
					return true
	for shield in tree.get_nodes_in_group("opto_shield"):
		if not shield is OptoShield or arena != null and arena.shields.has(shield):
			continue
		if body is Enemy and arena == null:
			continue
		if arena != null and body is Enemy and arena.team_of(body) != 0:
			continue
		if (shield as OptoShield).covers(body.global_position):
			return true
	return false

## The Large Ring.
func ring_attack() -> bool:
	if not ring_ready():
		return false
	ring_cooldown = RING_COOLDOWN
	_cast_ring("ring", RING_RADIUS, RING_WARN_SECONDS)
	KizaruSeal.power_used(self, "ring")
	return true

## The Small Ring, after the training.
func small_ring_attack() -> bool:
	if not small_ring_ready():
		return false
	small_ring_cooldown = trained_cooldown(SMALL_RING_COOLDOWN)
	_cast_ring("small_ring", SMALL_RING_RADIUS, SMALL_RING_WARN_SECONDS)
	KizaruSeal.power_used(self, "small_ring")
	return true

## X in his body after the training: the Large Ring.
func glitch_combo() -> bool:
	return new_powers() and ring_attack()

## C in his body after the training: the Golden Armor.
func glitch_evade() -> bool:
	if shapes != null and Shapes.armour_known():
		return shapes.toggle_armour()
	return golden_armor()

func _cast_ring(kind: String, radius: float, seconds: float) -> void:
	_start_cast(kind, seconds)
	# The faint ring at full reach, and the bright one that grows to it.
	_cast_fx = Node2D.new()
	_cast_fx.z_index = 899
	_cast_fx.add_child(_ring_line(radius, Color(YELLOW, 0.35), 1.0))
	var bright := _ring_line(radius, Color(1.0, 0.95, 0.6, 0.95), 2.0)
	bright.scale = Vector2(0.15, 0.15)
	_cast_fx.add_child(bright)
	_cast_fx.position = global_position
	get_parent().add_child(_cast_fx)
	bright.create_tween().tween_property(bright, "scale", Vector2(0.6, 0.6), seconds)

func raise_shield() -> bool:
	if not shield_ready():
		return false
	if shapes != null and Shapes.armour_known():
		var armour_back := Shapes.ARMOUR_RESERVE if shapes.armour_on else 0
		if shapes.available + armour_back < Shapes.SHIELD_COST:
			shapes.short_of(Shapes.SHIELD_COST, "The big shield")
			return false
	shield_cooldown = SHIELD_COOLDOWN
	end_golden_armor()
	if shapes != null:
		shapes.armour_on = false
	_start_cast("shield", SHIELD_WARN_SECONDS)
	_cast_fx = Node2D.new()
	_cast_fx.z_index = 899
	var bubble := OptoShield.bubble_shape(SHIELD_RADIUS)
	bubble.scale = Vector2(0.1, 0.1)
	_cast_fx.add_child(bubble)
	for i in 6:
		var spark := Polygon2D.new()
		spark.polygon = PackedVector2Array([Vector2(0, -2), Vector2(1, 0), Vector2(0, 2), Vector2(-1, 0)])
		spark.color = YELLOW
		spark.position = Vector2.from_angle(TAU * i / 6.0) * 10.0 + Vector2(0, -10)
		_cast_fx.add_child(spark)
		spark.create_tween().tween_property(spark, "position", Vector2.from_angle(TAU * i / 6.0) * 3.0 + Vector2(0, -14), SHIELD_WARN_SECONDS)
	_cast_fx.position = global_position
	get_parent().add_child(_cast_fx)
	bubble.create_tween().tween_property(bubble, "scale", Vector2.ONE, SHIELD_WARN_SECONDS)
	KizaruSeal.power_used(self, "shield")
	return true

## His armor turns gold for GOLDEN_ARMOR_SECONDS. Ends a shield that is up.
func golden_armor() -> bool:
	if not armor_ready():
		return false
	armor_cooldown = GOLDEN_ARMOR_COOLDOWN
	end_shield()
	golden_left = GOLDEN_ARMOR_SECONDS
	refresh_armor()
	_sprite.self_modulate = GOLD_TINT
	_glow = Node2D.new()
	_glow.name = "GoldenGlow"
	_glow.z_index = -1
	_glow.z_as_relative = true
	var halo := Polygon2D.new()
	var points := PackedVector2Array()
	for i in 20:
		points.append(Vector2(cos(TAU * i / 20.0) * 11.0, sin(TAU * i / 20.0) * 15.0 - 11.0))
	halo.polygon = points
	halo.color = Color(1.0, 0.82, 0.2, 0.35)
	_glow.add_child(halo)
	add_child(_glow)
	halo.create_tween().set_loops().tween_property(halo, "modulate:a", 0.45, 0.35).from(1.0)
	KizaruSeal.power_used(self, "golden_armor")
	return true

func refresh_armor() -> void:
	if shapes != null and shapes.armour_on:
		armor = Shapes.ARMOUR_STAT
	else:
		armor = GOLDEN_ARMOR if golden() else ARMOR_OPTO

func end_golden_armor() -> void:
	golden_left = 0.0
	refresh_armor()
	if _sprite != null:
		_sprite.self_modulate = Color.WHITE
	if is_instance_valid(_glow):
		_glow.queue_free()
	_glow = null

## Takes down a bubble that moves with him.
func end_shield() -> void:
	if shield_up():
		moving_shield.queue_free()
	moving_shield = null
	_slowed = false
	speed = SPEED_OPTO

## Ball Run: the ball closes round him and he rolls `direction` (the way he
## faces when zero). G while rolling ends it.
func ball_run(direction: Vector2 = Vector2.ZERO) -> bool:
	if rolling():
		end_ball_run()
		return true
	if not ball_run_ready():
		return false
	ball_run_cooldown = BALL_RUN_COOLDOWN
	end_golden_armor()
	end_shield()
	if direction.length_squared() < 0.01:
		direction = Input.get_vector("move_left", "move_right", "move_up", "move_down") if controlled else Vector2.ZERO
	if direction.length_squared() < 0.01:
		direction = facing if facing.length_squared() > 0.01 else Vector2.DOWN
	_roll_direction = direction.normalized()
	facing = _roll_direction
	rolling_left = BALL_RUN_SECONDS
	_run_hit.clear()
	_ball_fx = OptoShield.ball_shape(BALL_RUN_RADIUS)
	_ball_fx.name = "BallRun"
	_ball_fx.position = Vector2(0, -BALL_RUN_RADIUS + 2)
	_ball_fx.z_index = 1
	_ball_fx.z_as_relative = true
	add_child(_ball_fx)
	KizaruSeal.power_used(self, "ball_run")
	return true

func end_ball_run() -> void:
	_ball_key_held = false
	rolling_left = 0.0
	velocity = Vector2.ZERO
	if is_instance_valid(_ball_fx):
		_ball_fx.queue_free()
	_ball_fx = null
	if _sprite != null:
		_sprite.rotation = 0.0 if not down else _sprite.rotation

## Letting go of G: the run ends, costing the share of BALL_RUN_COOLDOWN it
## lasted, and with Ball Roll learned and ready the ball rolls on without him
## the way he was rolling. True when the ball rolls.
func release_ball() -> bool:
	if not rolling():
		_ball_key_held = false
		return false
	return _let_ball_go()

## The end of a held run, by letting go of G or by its time running out.
func _let_ball_go() -> bool:
	var used := (BALL_RUN_SECONDS - maxf(0.0, rolling_left)) / BALL_RUN_SECONDS
	ball_run_cooldown = BALL_RUN_COOLDOWN * clampf(used, BALL_RUN_MIN_COOLDOWN_SHARE, 1.0)
	var direction := _roll_direction
	end_ball_run()
	return ball_roll(direction)

## Ball Roll: an empty ball rolls away from him `direction` (the way he faces
## when zero).
func ball_roll(direction: Vector2 = Vector2.ZERO) -> bool:
	if not ball_roll_ready():
		return false
	ball_roll_cooldown = BALL_ROLL_COOLDOWN
	if direction.length_squared() < 0.01:
		direction = facing if facing.length_squared() > 0.01 else Vector2.DOWN
	facing = direction.normalized()
	var ball := ShieldBall.new()
	ball.setup(self, global_position + facing * (BALL_ROLL_RADIUS + 4.0), facing)
	get_parent().add_child(ball)
	KizaruSeal.power_used(self, "ball_roll")
	return true

## One step of Ball Run.
func _step_ball_run(delta: float) -> void:
	rolling_left -= delta
	if controlled:
		var steer := Input.get_vector("move_left", "move_right", "move_up", "move_down")
		if steer.length_squared() > 0.01:
			_roll_direction = steer.normalized()
	facing = _roll_direction
	var factor := _world.movement_factor(global_position, self) if _world != null else 1.0
	velocity = _roll_direction * BALL_RUN_SPEED * factor
	move_and_slide()
	z_index = 100 + int(global_position.y)
	if is_instance_valid(_ball_fx):
		_ball_fx.rotation += delta * 14.0 * (1.0 if _roll_direction.x >= 0.0 else -1.0)
	for enemy in ring_targets(BALL_RUN_RADIUS + 6.0):
		if _run_hit.has(enemy):
			continue
		_run_hit.append(enemy)
		enemy.take_damage(trained_damage(BALL_RUN_DAMAGE), global_position)
		if is_instance_valid(enemy) and enemy.is_inside_tree():
			_push_aside(enemy, BALL_RUN_PUSH)
	if rolling_left <= 0.0:
		if _ball_key_held:
			_let_ball_go()
		else:
			end_ball_run()

## Pushes `enemy` `distance` off the ball's line, to the side it stands on.
func _push_aside(enemy: Node2D, distance: float) -> void:
	var side := Vector2(-_roll_direction.y, _roll_direction.x)
	if side.dot(enemy.global_position - global_position) < 0.0:
		side = -side
	shove(enemy, side, distance)

## Pushes `enemy` `distance` along `away`: with its own knock_back when it has
## one (which may also break off what it was doing), otherwise by moving it,
## and only when it lands on open ground.
func shove(enemy: Node2D, away: Vector2, distance: float) -> void:
	away = away.normalized() if away.length_squared() > 0.01 else Vector2.RIGHT
	if enemy.has_method("knock_back"):
		enemy.call("knock_back", enemy.global_position - away * 4.0, distance)
		return
	var goal := enemy.global_position + away * distance
	if _world != null and _world.tiled_loader != null and not _world.tiled_loader.is_walkable_position(goal):
		return
	if enemy is CharacterBody2D:
		(enemy as CharacterBody2D).move_and_collide(away * distance)
	else:
		enemy.global_position = goal

func _start_cast(power: String, seconds: float) -> void:
	casting = power
	_cast_left = seconds
	velocity = Vector2.ZERO
	_sprite.modulate = Color(1.3, 1.2, 0.7)

func _ring_line(radius: float, color: Color, width: float) -> Line2D:
	var line := Line2D.new()
	var points := PackedVector2Array()
	for i in 33:
		points.append(Vector2(cos(TAU * i / 32.0) * radius, sin(TAU * i / 32.0) * radius * 0.6))
	line.points = points
	line.width = width
	line.default_color = color
	return line

func _clear_cast_fx() -> void:
	if is_instance_valid(_cast_fx):
		_cast_fx.queue_free()
	_cast_fx = null

func _finish_cast() -> void:
	var power := casting
	casting = ""
	_clear_cast_fx()
	_sprite.modulate = Color.WHITE
	if down:
		return
	if power == "ring":
		_burst_ring("ring", RING_RADIUS, trained_damage(RING_DAMAGE), RING_PUSH)
	elif power == "small_ring":
		_burst_ring("small_ring", SMALL_RING_RADIUS, trained_damage(SMALL_RING_DAMAGE), SMALL_RING_PUSH)
	elif power == "shield":
		var shield := OptoShield.new()
		if new_powers():
			shield.setup(global_position, SHIELD_RADIUS, shield_seconds(true))
			shield.follow = self
			moving_shield = shield
			_slowed = true
			speed = SPEED_OPTO * SHIELD_SPEED_SHARE
		else:
			shield.setup(global_position, SHIELD_RADIUS, shield_seconds(false))
		get_parent().add_child(shield)

func _burst_ring(kind: String, radius: float, damage: int, push: float) -> void:
	var wave := _ring_line(radius, Color(1.0, 0.95, 0.6, 1.0), 3.0 if kind == "ring" else 2.0)
	wave.position = global_position
	wave.z_index = 899
	wave.scale = Vector2(0.3, 0.3)
	get_parent().add_child(wave)
	var tween := wave.create_tween()
	tween.tween_property(wave, "scale", Vector2(1.1, 1.1), 0.2)
	tween.parallel().tween_property(wave, "modulate:a", 0.0, 0.3)
	tween.tween_callback(wave.queue_free)
	var targets := ring_targets(radius)
	for enemy in targets:
		enemy.take_damage(damage, global_position)
		if is_instance_valid(enemy) and enemy.has_method("knock_back"):
			enemy.knock_back(global_position, push)
	if _world != null:
		_world.shake_camera(0.2 if kind == "ring" else 0.08, 2.5 if kind == "ring" else 1.0)
	ring_burst.emit(kind, targets)

## The enemies a ring of `radius` (the Large Ring by default) would hit now.
func ring_targets(radius: float = RING_RADIUS) -> Array[Node2D]:
	var found: Array[Node2D] = []
	for node in get_tree().get_nodes_in_group("damageable"):
		if not node is Node2D or not (node as Node2D).visible or not node.has_method("take_damage") or node.is_in_group("party_target"):
			continue
		if node.has_method("out_of_reach") and bool(node.call("out_of_reach")):
			continue
		var offset := (node as Node2D).global_position - global_position
		if Vector2(offset.x, offset.y / 0.6).length() <= radius + 4.0:
			found.append(node as Node2D)
	return found

func take_damage(amount: int, source_position: Vector2 = Vector2.ZERO) -> void:
	# Nothing gets through the ball, nor into his bubble (asked before the
	# Shapes armour so a blow inside it costs the armour nothing).
	if rolling() or OptoFighter.shielded(self):
		return
	var before := health
	if shapes != null:
		amount = shapes.absorb(amount)
	if amount > 0:
		super.take_damage(amount, source_position)
	if shapes != null:
		shapes.break_spent_plates()
	if down:
		return
	# On his own, a blow that gets through with no shield up brings his armour.
	if health < before and not controlled and brain == null and not shield_up():
		if shapes != null and Shapes.armour_known():
			if not shapes.armour_on and shapes.locked.is_empty():
				shapes.toggle_armour()
		elif armor_ready():
			golden_armor()

## Down, his shield, his Golden Armor and any power he was starting all end.
func _fall() -> void:
	if shapes != null:
		shapes.reset()
	end_ball_run()
	if linked():
		link.end()
	super._fall()
	end_shield()
	end_golden_armor()
	if casting != "":
		casting = ""
		_clear_cast_fx()

func _physics_process(delta: float) -> void:
	if shapes == null and (Shapes.armour_known() or (controlled and Shapes.knows("hammer"))):
		shapes = Shapes.new()
		add_child(shapes)
	if shapes != null:
		shapes.step(delta)
	ring_cooldown = maxf(0.0, ring_cooldown - delta)
	small_ring_cooldown = maxf(0.0, small_ring_cooldown - delta)
	shield_cooldown = maxf(0.0, shield_cooldown - delta)
	armor_cooldown = maxf(0.0, armor_cooldown - delta)
	ball_run_cooldown = maxf(0.0, ball_run_cooldown - delta)
	ball_roll_cooldown = maxf(0.0, ball_roll_cooldown - delta)
	link_cooldown = maxf(0.0, link_cooldown - delta)
	if rolling():
		if down or charmed_left > 0.0:
			end_ball_run()
		else:
			_step_ball_run(delta)
			if brain != null and not controlled and rolling():
				brain.while_rolling(self, _world)
			return
	if golden_left > 0.0:
		golden_left -= delta
		if golden_left <= 0.0:
			end_golden_armor()
	# The moving bubble has run out: he walks at his own speed again.
	if _slowed and not shield_up():
		end_shield()
	if casting != "":
		z_index = 100 + int(global_position.y)
		velocity = Vector2.ZERO
		if is_instance_valid(_cast_fx):
			_cast_fx.position = global_position
		_cast_left -= delta
		if _cast_left <= 0.0:
			_finish_cast()
		return
	if not controlled and not down and charmed_left <= 0.0 and _world != null and _world.player != null:
		if brain != null:
			if not brain.step(self, _world, delta):
				super._physics_process(delta)
			return
		_ai_powers()
		if casting != "":
			return
		if _support_step(delta):
			return
	super._physics_process(delta)

## On his own in a fight: keeps SUPPORT_DISTANCE behind the body the player is
## in, away from the enemy nearest to it. Returns false when RaidSoldier's own
## steps apply: no fight near the player's body, an enemy close to Opto (the
## boat hook), an order other than follow, or when he is leaping,
## rejoining or going back.
func _support_step(delta: float) -> bool:
	_supporting = _wants_support()
	if not _supporting or _world.nearest_foe(global_position, SUPPORT_CLOSE) != null:
		return false
	var anchor := _world.party_leader()
	var enemy: Node2D = _world.nearest_foe(anchor.global_position, SUPPORT_SIGHT)
	z_index = 100 + int(global_position.y)
	_cooldown = maxf(0.0, _cooldown - delta)
	_repath -= delta
	var away := anchor.global_position - enemy.global_position
	if away.length() < 1.0:
		away = global_position - anchor.global_position
	var goal: Vector2 = anchor.global_position + away.normalized() * SUPPORT_DISTANCE
	if _world.tiled_loader != null and not _world.tiled_loader.is_walkable_position(goal):
		goal = _world.tiled_loader.nearest_walkable_position(goal)
		if not goal.is_finite():
			goal = anchor.global_position
	if global_position.distance_to(goal) > 6.0:
		_walk_to(goal, speed)
	else:
		velocity = Vector2.ZERO
		facing = (enemy.global_position - global_position).normalized()
	return true

## True in a fight near the player's body, when he supports (see _support_step).
func _wants_support() -> bool:
	if not fights or order != "follow" or leaping() or returning or rejoining:
		return false
	var anchor := _world.party_leader()
	if anchor == null or anchor == self:
		return false
	return _world.nearest_foe(anchor.global_position, SUPPORT_SIGHT) != null

## On his own: the shield (_wants_shield), the Large Ring for two or
## more enemies (one while supporting), and after the training the Small Ring
## for one close enemy.
func _ai_powers() -> void:
	if not fights:
		return
	if shield_ready() and _wants_shield():
		_free_for_shield()
		if raise_shield():
			return
	if ring_ready() and ring_targets().size() >= (1 if _supporting else 2):
		ring_attack()
		return
	if small_ring_ready() and not ring_targets(SMALL_RING_RADIUS).is_empty():
		small_ring_attack()
		return
	if _ai_link():
		return
	_ai_ball()

## On his own: Shield Link to the most hurt ally below LINK_HELP_SHARE of their
## health with an enemy within LINK_HELP_CLOSE of them. True when he links.
func _ai_link() -> bool:
	if not link_ready() or _world == null:
		return false
	var worst: Node2D = null
	var worst_share := LINK_HELP_SHARE
	for body in link_allies():
		var share := _health_share(body)
		if share < worst_share and _world.nearest_foe(body.global_position, LINK_HELP_CLOSE) != null:
			worst_share = share
			worst = body
	return worst != null and shield_link(worst)

## The share of its health `body` of the party has left.
static func _health_share(body: Node) -> float:
	if body is Player:
		return float(GameState.health) / maxf(1.0, float(GameState.max_health))
	if body is RaidSoldier:
		return float((body as RaidSoldier).health) / maxf(1.0, float((body as RaidSoldier).max_health))
	return 1.0

## True when the ground is walkable all the way from him to `to`, every 6 px,
## so a straight Ball Run gets there without a wall in the way.
func _clear_line(to: Vector2) -> bool:
	if _world == null or _world.tiled_loader == null:
		return false
	var length := global_position.distance_to(to)
	var d := 6.0
	while d < length:
		if not _world.tiled_loader.is_walkable_position(global_position.move_toward(to, d)):
			return false
		d += 6.0
	return true

## On his own with the shield ball: Ball Run to catch up with the player's body
## in a fight, or to get away, and Ball Roll at an enemy with a second enemy
## close to the ball's line. He has no Ball Run without pathfinding, so he only
## rolls to the player's body when the straight line there is open.
func _ai_ball() -> void:
	if ball_run_ready():
		var anchor := _world.party_leader()
		if anchor != null and anchor != self and order == "follow" and global_position.distance_to(anchor.global_position) > BALL_RUN_CATCH_UP \
				and _world.nearest_foe(anchor.global_position, BALL_RUN_CATCH_UP) != null and _clear_line(anchor.global_position):
			ball_run(anchor.global_position - global_position)
			return
		var close: Node2D = _world.nearest_foe(global_position, BALL_RUN_ESCAPE_CLOSE)
		if close != null and float(health) / maxf(1.0, float(max_health)) < BALL_RUN_ESCAPE_SHARE:
			ball_run(global_position - close.global_position)
			return
	if not ball_roll_ready():
		return
	var targets := ring_targets(BALL_ROLL_SIGHT)
	if targets.size() < 2:
		return
	for first in targets:
		var line := first.global_position - global_position
		if line.length() < 1.0:
			continue
		var direction := line.normalized()
		for second in targets:
			if second == first:
				continue
			var offset := second.global_position - global_position
			var along := offset.dot(direction)
			if along > 0.0 and along <= BALL_ROLL_SIGHT and absf(offset.cross(direction)) <= BALL_ROLL_LINE:
				ball_roll(direction)
				return

## On his own: whether the shield would help now. The Golden Armor is left to run out
## first unless somebody is badly hurt, since the shield ends it.
func _wants_shield() -> bool:
	if shield_up():
		return false
	if _someone_hurt_nearby():
		return true
	if saves_shield or practising or golden() or _world == null:
		return false
	for body in get_tree().get_nodes_in_group("party_target"):
		if not body is Node2D or global_position.distance_to((body as Node2D).global_position) > SHIELD_RADIUS:
			continue
		var at := (body as Node2D).global_position
		if _world.nearest_foe(at, SHIELD_THREAT) != null:
			return true
		if _health_share(body) < SHIELD_HURT_SHARE and _world.nearest_foe(at, SUPPORT_SIGHT) != null:
			return true
	return false

## The Hammer or the Hand left in his hands by the player goes away if the shield needs its material.
func _free_for_shield() -> void:
	if shapes == null or not Shapes.armour_known():
		return
	while not shapes.held.is_empty() and shapes.available + (Shapes.ARMOUR_RESERVE if shapes.armour_on else 0) < Shapes.SHIELD_COST:
		shapes.toggle_held(String(shapes.held[-1]))

func _someone_hurt_nearby() -> bool:
	for body in get_tree().get_nodes_in_group("party_target"):
		if not body is Node2D or global_position.distance_to((body as Node2D).global_position) > SHIELD_HELP_DISTANCE:
			continue
		if _health_share(body) < SHIELD_HELP_SHARE:
			return true
	return false

## With the Hammer or the Hand out he strikes with that and not with the boat hook,
## so the arena's Evades have to read its reach and its swings.
func seconds_until_hit(target: Node2D) -> float:
	if brain != null and not controlled and shapes != null and not shapes.held.is_empty():
		if down or returning or not fights or charmed_left > 0.0 or target == null:
			return INF
		return brain.seconds_until_blow(self, target)
	return super.seconds_until_hit(target)

## The attack key in his body: the ring (the Small Ring after the training)
## when it is ready, otherwise the boat hook.
func _strike(target: Node2D) -> void:
	if rolling():
		return
	if controlled and shapes != null and shapes.swing():
		return
	if controlled and shapes != null and not shapes.held.is_empty():
		return
	if controlled and (small_ring_attack() if new_powers() else ring_attack()):
		return
	if casting != "":
		return
	super._strike(target)

## G in his body: pressed, Ball Run while it is held (Ball Roll at once when
## Ball Run is on cooldown or not learned); released, release_ball. Z: Shield
## Link: held, a body key links that ally instead of switching bodies (see
## _link_by_key); released with no number pressed, it ends a link that is up.
## Player._glitch_key gives a companion's body nothing for G or Z, so he
## reads them here, with the same checks as Player._unhandled_input (a panel open, the
## game paused, the dream).
func _input(event: InputEvent) -> void:
	if not event is InputEventKey or event.is_echo():
		return
	if shapes != null and shapes.handle(event):
		get_viewport().set_input_as_handled()
		return
	if event.is_action_released("glitch_phase"):
		if _ball_key_held:
			release_ball()
			get_viewport().set_input_as_handled()
		return
	if event.is_action_released("glitch_repeat"):
		if _link_key_held:
			_link_key_held = false
			if not _link_number_used:
				if linked():
					end_link()
				elif GameState.knows_opto_move("shield_link"):
					GameState.notify("Hold Z and press an ally's number to link them.")
			get_viewport().set_input_as_handled()
		return
	if _link_key_held and controlled and event.is_pressed():
		var index := TravelParty.body_key(event)
		if index >= 0:
			_link_number_used = true
			_link_by_key(index)
			get_viewport().set_input_as_handled()
			return
	var link_key := event.is_action_pressed("glitch_repeat")
	if not controlled or not (event.is_action_pressed("glitch_phase") or link_key):
		return
	if _world == null or _world.player == null or _world.player.ui_is_open() or get_tree().paused:
		return
	if _world.has_method("only_walk_and_talk") and _world.call("only_walk_and_talk"):
		return
	if link_key:
		_link_key_held = true
		_link_number_used = false
	elif not rolling():
		if ball_run():
			_ball_key_held = true
		else:
			ball_roll()
	get_viewport().set_input_as_handled()

## Ends a warning under way, as when the world holds the fight for a scene.
func cancel_cast() -> void:
	if shapes != null:
		shapes.reset()
	end_ball_run()
	casting = ""
	_cast_left = 0.0
	_clear_cast_fx()
	if _sprite != null:
		_sprite.modulate = Color.WHITE

func _exit_tree() -> void:
	_clear_cast_fx()
	end_ball_run()
	if linked():
		link.end()
	if shield_up():
		moving_shield.queue_free()
	super._exit_tree()

## Opto's yellow shield bubble: it stands where he raised it for `seconds`,
## or moves with `follow` when that is set. The shield's shapes are the static
## *_shape functions here (the bubble, the ball); a new shape is one more.
class OptoShield extends Node2D:
	var radius := 40.0
	var left := 4.0
	var follow: Node2D

	static func bubble_shape(r: float) -> Node2D:
		var holder := Node2D.new()
		var fill := Polygon2D.new()
		var points := PackedVector2Array()
		for i in 28:
			points.append(Vector2(cos(TAU * i / 28.0) * r, sin(TAU * i / 28.0) * r * 0.75 - r * 0.25))
		fill.polygon = points
		fill.color = Color(1.0, 0.86, 0.25, 0.18)
		holder.add_child(fill)
		var line := Line2D.new()
		points.append(points[0])
		line.points = points
		line.width = 1.5
		line.default_color = Color(1.0, 0.9, 0.35, 0.85)
		holder.add_child(line)
		return holder

	## The ball: a yellow circle with a bright stripe across it, so a turn of
	## the holder shows it rolling.
	static func ball_shape(r: float) -> Node2D:
		var holder := Node2D.new()
		var fill := Polygon2D.new()
		var points := PackedVector2Array()
		for i in 24:
			points.append(Vector2.from_angle(TAU * i / 24.0) * r)
		fill.polygon = points
		fill.color = Color(1.0, 0.86, 0.25, 0.3)
		holder.add_child(fill)
		var line := Line2D.new()
		points.append(points[0])
		line.points = points
		line.width = 1.5
		line.default_color = Color(1.0, 0.92, 0.4, 0.95)
		holder.add_child(line)
		var stripe := Line2D.new()
		stripe.points = PackedVector2Array([Vector2(-r * 0.7, -r * 0.35), Vector2(r * 0.7, r * 0.35)])
		stripe.width = 2.0
		stripe.default_color = Color(1.0, 0.97, 0.75, 0.9)
		holder.add_child(stripe)
		return holder

	func setup(at: Vector2, r: float, seconds: float) -> void:
		position = at
		radius = r
		left = seconds
		name = "OptoShield"

	func _ready() -> void:
		add_to_group("opto_shield")
		z_index = 898
		add_child(OptoShield.bubble_shape(radius))

	## True when `at` (someone's feet) is inside the bubble as drawn
	## (bubble_shape: an ellipse `radius` wide and 0.75 of it high, its middle
	## a quarter of the radius above the bubble's position). A bubble that
	## follows Opto is measured from where he stands now, not from where the
	## last physics step put it, so a blow in the same frame after he moved
	## still meets it.
	func covers(at: Vector2) -> bool:
		var center := follow.global_position if is_instance_valid(follow) and follow.is_inside_tree() else global_position
		var offset := at - (center + Vector2(0, -radius * 0.25))
		return Vector2(offset.x, offset.y / 0.75).length() <= radius

	func _physics_process(delta: float) -> void:
		left -= delta
		if is_instance_valid(follow):
			global_position = follow.global_position
		# Hostile arrows and bolts stop at the bubble.
		for node in get_parent().get_children():
			if node is Projectile and not (node as Projectile).from_player and covers((node as Node2D).global_position + Vector2(0, 8)):
				node.queue_free()
		if left < 0.6:
			modulate.a = maxf(0.0, left / 0.6)
		if left <= 0.0:
			queue_free()

## The empty ball of Ball Roll: it rolls from Opto, hits every enemy it passes
## through once, and bounces off walls OptoFighter.BALL_ROLL_BOUNCES times.
class ShieldBall extends Node2D:
	var owner_opto: OptoFighter
	var direction := Vector2.DOWN
	var bounces := 0
	var left := 2.2
	var hit: Array[Node2D] = []
	var _shape: Node2D

	func setup(from: OptoFighter, at: Vector2, way: Vector2) -> void:
		owner_opto = from
		position = at
		direction = way.normalized()
		left = OptoFighter.BALL_ROLL_SECONDS
		name = "ShieldBall"

	func _ready() -> void:
		add_to_group("opto_ball")
		z_index = 100 + int(global_position.y)
		_shape = OptoShield.ball_shape(OptoFighter.BALL_ROLL_RADIUS)
		_shape.position = Vector2(0, -OptoFighter.BALL_ROLL_RADIUS + 2)
		add_child(_shape)

	## True when the ball can roll onto `at`: walkable ground with no wall
	## (the world's collision, layer 1) or water (layer 16) under it.
	func _open(at: Vector2) -> bool:
		var world := owner_opto._world if is_instance_valid(owner_opto) else null
		if world != null and world.tiled_loader != null and not world.tiled_loader.is_walkable_position(at):
			return false
		var query := PhysicsPointQueryParameters2D.new()
		query.position = at
		query.collision_mask = 1 | 16
		return get_world_2d().direct_space_state.intersect_point(query, 1).is_empty()

	func _physics_process(delta: float) -> void:
		left -= delta
		var step := direction * OptoFighter.BALL_ROLL_SPEED * delta
		var next := global_position + step
		if not _open(next):
			# Off the wall: turn the side that is blocked, both when it is a corner.
			var flipped := direction
			if not _open(global_position + Vector2(step.x, 0.0)):
				flipped.x = -flipped.x
			if not _open(global_position + Vector2(0.0, step.y)):
				flipped.y = -flipped.y
			if flipped == direction:
				flipped = -direction
			if bounces >= OptoFighter.BALL_ROLL_BOUNCES:
				queue_free()
				return
			bounces += 1
			direction = flipped
			next = global_position + direction * OptoFighter.BALL_ROLL_SPEED * delta
			if not _open(next):
				next = global_position
		global_position = next
		z_index = 100 + int(global_position.y)
		_shape.rotation += delta * 12.0 * (1.0 if direction.x >= 0.0 else -1.0)
		if is_instance_valid(owner_opto):
			for enemy in _targets():
				if hit.has(enemy):
					continue
				hit.append(enemy)
				enemy.take_damage(OptoFighter.trained_damage(OptoFighter.BALL_ROLL_DAMAGE), global_position)
				if is_instance_valid(enemy) and enemy.is_inside_tree():
					owner_opto.shove(enemy, enemy.global_position - global_position + direction * 4.0, OptoFighter.BALL_ROLL_PUSH)
		if left < 0.4:
			modulate.a = maxf(0.0, left / 0.4)
		if left <= 0.0:
			queue_free()

	## The enemies the ball touches now (the same ones Opto's rings may hit).
	func _targets() -> Array[Node2D]:
		var found: Array[Node2D] = []
		for node in get_tree().get_nodes_in_group("damageable"):
			if not node is Node2D or not (node as Node2D).visible or not node.has_method("take_damage") or node.is_in_group("party_target"):
				continue
			if node.has_method("out_of_reach") and bool(node.call("out_of_reach")):
				continue
			var offset := (node as Node2D).global_position - global_position
			if Vector2(offset.x, offset.y / 0.6).length() <= OptoFighter.BALL_ROLL_RADIUS + 6.0:
				found.append(node as Node2D)
		return found

## The Shield Link: a yellow line from Opto to one ally, drawn in world
## coordinates, that takes the damage meant for the ally (absorb) until it has
## taken OptoFighter.LINK_HP, and breaks as OptoFighter's notes say.
class ShieldLink extends Node2D:
	var opto: OptoFighter
	var ally: Node2D
	var hp_left := OptoFighter.LINK_HP
	var time_left := OptoFighter.LINK_SECONDS
	var _flash := 0.0
	var _ending := false

	func setup(owner_opto: OptoFighter, target: Node2D) -> void:
		opto = owner_opto
		ally = target
		name = "ShieldLink"
		top_level = true
		z_index = 900
		add_to_group("opto_link")

	## Takes what it can of `amount`; returns the damage left for the ally.
	func absorb(amount: int) -> int:
		if _ending:
			return amount
		var taken := mini(amount, hp_left)
		hp_left -= taken
		_flash = 0.25
		if hp_left <= 0:
			end()
		return amount - taken

	## True once the link has broken and is fading out.
	func ending() -> bool:
		return _ending or is_queued_for_deletion()

	func end() -> void:
		if _ending:
			return
		_ending = true
		remove_from_group("opto_link")
		var tween := create_tween()
		tween.tween_property(self, "modulate:a", 0.0, 0.2)
		tween.tween_callback(queue_free)

	func _process(delta: float) -> void:
		if _ending:
			queue_redraw()
			return
		if not is_instance_valid(opto) or not is_instance_valid(ally) or not opto.is_inside_tree() or not ally.is_inside_tree() \
				or opto.down or (ally is RaidSoldier and (ally as RaidSoldier).down) or not ally.is_in_group("party_target"):
			end()
			return
		time_left -= delta
		_flash = maxf(0.0, _flash - delta)
		if time_left <= 0.0 or opto.global_position.distance_to(ally.global_position) > OptoFighter.LINK_BREAK or _cut():
			end()
			return
		queue_redraw()

	## True when an enemy stands on the line, away from both ends.
	func _cut() -> bool:
		var a := opto.global_position
		var b := ally.global_position
		var length := a.distance_to(b)
		if length <= OptoFighter.LINK_CUT_END * 2.0:
			return false
		for node in get_tree().get_nodes_in_group("damageable"):
			if not node is Node2D or not (node as Node2D).visible or node.is_in_group("party_target"):
				continue
			if node.has_method("out_of_reach") and bool(node.call("out_of_reach")):
				continue
			var at := (node as Node2D).global_position
			var along := (at - a).dot((b - a) / length)
			if along < OptoFighter.LINK_CUT_END or along > length - OptoFighter.LINK_CUT_END:
				continue
			if Geometry2D.get_closest_point_to_segment(at, a, b).distance_to(at) <= OptoFighter.LINK_CUT_WIDTH:
				return true
		return false

	func _draw() -> void:
		if not is_instance_valid(opto) or not is_instance_valid(ally):
			return
		var a := opto.global_position + Vector2(0, -8)
		var b := ally.global_position + Vector2(0, -8)
		var strength := float(hp_left) / float(OptoFighter.LINK_HP)
		var pulse := 0.75 + 0.25 * sin(Time.get_ticks_msec() * 0.012)
		var colour := OptoFighter.YELLOW.lerp(Color.WHITE, _flash * 3.0)
		colour.a = (0.45 + 0.5 * strength) * pulse
		draw_line(a, b, colour, 1.0 + 2.0 * strength, true)
		var glow := colour
		glow.a *= 0.35
		draw_line(a, b, glow, 3.0 + 3.0 * strength, true)
		var ring := colour
		draw_arc(ally.global_position + Vector2(0, -6), 9.0, 0.0, TAU, 20, ring, 1.0 + strength, true)
