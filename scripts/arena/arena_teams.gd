class_name ArenaTeams
extends Node

## Puts the hacker arena's fighters on two teams without changing any actor class.
##
## Every actor in the game knows only two sides: the hackers (Enemy and its
## subclasses) look for victims in the "party_target" group, and the party
## (Player, RaidSoldier, DonatFighter, OptoFighter) looks for victims in
## "damageable" through GameWorld.nearest_hostile. Collision layers split the
## same way: hackers are on layer 8, the party on 2, 4 and 64, and a hacker's
## shot hits layers 2, 4 and 64.
##
## To let any fighter face any other, the physics frame is cut into four slots,
## one for each (team, native side) pair, run in this order by
## process_physics_priority:
##   team 0 hackers, team 0 party, team 1 hackers, team 1 party.
## A small node runs at the start of each slot and rewrites the groups for the
## fighters about to move:
##   - a hacker slot puts the other team's fighters in "party_target" and the
##     slot's own hackers in "damageable", "snow_turtle" and "kiwi_hype";
##   - a party slot puts its own team in "party_target" (companions read it to
##     find each other, Sandro's charm turns a companion on it) and the other
##     team's hackers in "damageable".
## So an Enemy on team 0 sees only team 1 as "the party", and a RaidSoldier on
## team 1 sees only team 0's Enemies as targets.
## After the last slot the groups are set to everyone standing, on both teams,
## for code that runs between physics frames: projectile hits arrive as
## body_entered signals then, and the projectile's mask already limits them to
## the other team.
##
## Layers: team 0 bodies are on layer 8 and team 1 on layer 64. A hacker's mask
## keeps the walls (1 and 16) and adds the other team's layer, so it bumps into
## its opponents only; a party body keeps only the walls, as in the game. Every
## projectile is given the team that was moving when it was made and a mask of
## walls plus the other team's layer, so shots never hit teammates.
##
## Helpers made during a fight are put on their maker's team as they enter the
## tree (SceneTree.node_added): Ruff's decoy through `original`, Flaps' eggs,
## the Turtles' snowballs and Zvonko's clubs through `thrower`, and everything else (snowmen, yolk,
## projectiles, Opto's shields) through the slot that was running when it was added.
##
## Party against party: the companions only ever pick an Enemy as a target, so
## every party fighter gets an ArenaProxy, an invisible Enemy standing on it that
## passes its hits on. A proxy is in "damageable" only while the other team's
## party fighters move.
##
## Opto's shield: in the story it protects whoever of the party stands in it
## (OptoFighter.shielded, asked by Player and RaidSoldier.take_damage) and stops
## the hackers' shots (Projectile.from_player false). Here it must protect his
## own team, whichever kind of fighter that is, so the arena runs the bubbles
## itself (step_shields) and Opto's own bubble code is switched off:
##   - shots of the other team that reach a bubble stop there;
##   - a squad fighter (RaidSoldier) in its own team's bubble is still a target,
##     and the bubble stops the blows (OptoFighter.shielded); any other fighter
##     in it is nobody's target (is_targetable), so no attack, ring or jet picks it;
##   - "opto_shield" holds only the bubbles of the team being attacked in the
##     current slot, so OptoFighter.shielded still protects a party fighter
##     from a blow already under way, and never protects an opponent who walks
##     into the bubble.

const WALLS := 1 | 16
const TEAM_LAYERS := [8, 64]
const HOSTILE := "hostile"
const PARTY := "party"
## Priorities: each slot starts at slot_base(); its directors run at +2,
## helpers at +5 and fighters at +10.
const SLOT_START := 100
const SLOT_STEP := 100
const AFTER_SLOTS := 1000
const VIEW_GROUPS := ["party_target", "damageable", "snow_turtle", "kiwi_hype"]

## One entry per fighter or helper body: {node, team, side, counts, name, id}.
## `counts` is false for decoys and snowmen, which can be hit but do not decide the fight.
var fighters: Array[Dictionary] = []
## Team of every projectile, yolk and other helper node, by instance id.
var helper_team: Dictionary = {}
var active_team := -1
var active_side := ""
var world: GameWorld
var mc: Player
var mc_beaten := false
var proxies: Array[ArenaProxy] = []
## Opto's bubbles (OptoFighter.OptoShield) in the fight, run by step_shields.
var shields: Array[Node2D] = []
var _slots: Array[Node] = []

static func slot_base(team: int, side: String) -> int:
	return SLOT_START + SLOT_STEP * (team * 2 + (0 if side == HOSTILE else 1))

static func side_of(node: Node) -> String:
	return HOSTILE if node is Enemy else PARTY

func _init(game_world: GameWorld) -> void:
	world = game_world
	name = "ArenaTeams"

func _ready() -> void:
	for team in 2:
		for side in [HOSTILE, PARTY]:
			var slot := Slot.new(self, team, side)
			slot.process_physics_priority = slot_base(team, side)
			add_child(slot)
			_slots.append(slot)
	var after := Slot.new(self, -1, "")
	after.process_physics_priority = AFTER_SLOTS
	add_child(after)
	_slots.append(after)
	get_tree().node_added.connect(_on_node_added)

## Adds a fighter before it enters the tree, so node_added finds it registered.
func register(node: Node2D, team: int, counts: bool, display_name: String, id: String) -> Dictionary:
	var entry := {"node": node, "team": team, "side": side_of(node), "counts": counts, "name": display_name, "id": id}
	fighters.append(entry)
	node.process_physics_priority = slot_base(team, entry["side"]) + 10
	if entry["side"] == PARTY and counts:
		var proxy := ArenaProxy.new(node, team)
		add_child(proxy)
		proxies.append(proxy)
	return entry

func clear() -> void:
	fighters.clear()
	helper_team.clear()
	for proxy in proxies:
		if is_instance_valid(proxy):
			proxy.queue_free()
	proxies.clear()
	shields.clear()
	mc = null
	mc_beaten = false

func entry_of(node: Node) -> Dictionary:
	for entry in fighters:
		if entry["node"] == node:
			return entry
	return {}

## The team of a fighter or helper, or -1 when it has none.
func team_of(node: Node) -> int:
	if node == null:
		return -1
	var entry := entry_of(node)
	if not entry.is_empty():
		return int(entry["team"])
	return int(helper_team.get(node.get_instance_id(), -1))

## True when `node` fights on the team whose turn it is. Blows that search "unseen"
## ask this, as an unseen fighter is in neither target group. Always false outside the arena.
static func is_own(tree: SceneTree, node: Node) -> bool:
	var world := tree.get_first_node_in_group("game_world")
	var teams = world.get("teams") if world != null else null
	return teams is ArenaTeams and teams.active_team >= 0 and teams.team_of(node) == teams.active_team

# ---------- who is standing ----------

## True once the fighter is out of the fight for good.
func is_beaten(node: Node) -> bool:
	if not is_instance_valid(node) or node.is_queued_for_deletion() or not node.is_inside_tree():
		return true
	if node is Player:
		return mc_beaten or GameState.health <= 0
	if node is RaidSoldier:
		return (node as RaidSoldier).down or (node as RaidSoldier).returning
	if node is SkampKiwi:
		var kiwi := node as SkampKiwi
		return kiwi.health <= 0 or kiwi.fleeing or kiwi.gone
	if node is SnowTurtle:
		return (node as SnowTurtle).sitting or (node as SnowTurtle).health <= 0
	if node is KudFighter:
		# A KUD fighter stops at his floor health and gives up (KudFighter.take_damage).
		return (node as KudFighter).health <= (node as KudFighter).floor_health()
	if node is DustCoyote and (node as DustCoyote).has_yielded:
		# Sundown yields at a fifth of his health and stands out of the fight.
		return true
	if node is KizaruAdmin:
		# An Admin at 0 health sits down instead of dying.
		return (node as KizaruAdmin).sitting or (node as KizaruAdmin).health <= 0
	if node is Enemy:
		var enemy := node as Enemy
		# Donat in the duel never drops below 1 health (SmokvaBrawler._die).
		if enemy.enemy_id == "donat_duel":
			return enemy.health <= 1
		if "mode" in enemy and String(enemy.get("mode")) == "dead":
			return true
		return enemy.health <= 0
	return false

## True when the other team may pick this fighter as a target right now:
## standing, visible, not under the ground and not in Sandro's disguise.
func is_targetable(node: Node) -> bool:
	if is_beaten(node) or node.is_in_group("trapped") or node.is_in_group("shifted_hitbox_owner"):
		return false
	if node is Player:
		return true
	if not (node as CanvasItem).visible:
		return false
	if node is SkampKiwi and (node as SkampKiwi)._dig_stage == "under":
		return false
	if node.is_in_group("turtle_disguised"):
		return false
	# Unseen (Cena) unless fresh wet prints give him away (CenaBoss.tracked).
	if node.is_in_group("unseen") and not (node.has_method("tracked") and bool(node.call("tracked"))):
		return false
	# A squad fighter in their own team's bubble stays a target, as in the story: the
	# other team keeps coming, and OptoFighter.shielded stops the blows in take_damage.
	# Otherwise Opto could swing the Hammer from inside his bubble at foes who stand
	# still because they have nobody to go for. Other fighters' take_damage doesn't
	# ask about the bubble, so for them the bubble works by making them no target.
	if sheltered(node) and not node is RaidSoldier:
		return false
	return true

## True when the fighter stands in one of its own team's shield bubbles.
func sheltered(node: Node) -> bool:
	if shields.is_empty() or not node is Node2D:
		return false
	var team := team_of(node)
	for shield in shields:
		if is_instance_valid(shield) and int(helper_team.get(shield.get_instance_id(), -1)) == team and shield.call("covers", (node as Node2D).global_position):
			return true
	return false

## Health left as a share of full health, 0 when beaten.
func health_share(node: Node) -> float:
	if is_beaten(node):
		return 0.0
	if node is Player:
		return float(GameState.health) / maxf(1.0, float(GameState.max_health))
	if node is RaidSoldier:
		return float((node as RaidSoldier).health) / maxf(1.0, float((node as RaidSoldier).max_health))
	if node is Enemy:
		var enemy := node as Enemy
		if enemy.enemy_id == "donat_duel":
			return float(enemy.health - 1) / maxf(1.0, float(enemy.max_health - 1))
		return float(enemy.health) / maxf(1.0, float(enemy.max_health))
	return 0.0

func standing_count(team: int) -> int:
	var count := 0
	for entry in fighters:
		if bool(entry["counts"]) and int(entry["team"]) == team and not is_beaten(entry["node"]):
			count += 1
	return count

# ---------- the slots ----------

func enter_slot(team: int, side: String) -> void:
	_drop_freed()
	active_team = team
	active_side = side
	_fix_layers()
	for entry in fighters:
		var node: Node = entry["node"]
		var mine := int(entry["team"]) == team
		var targetable := is_targetable(node)
		var hostile_slot := side == HOSTILE
		var want := {
			"party_target": targetable and (not mine if hostile_slot else mine),
			"damageable": targetable and node is Enemy and (mine if hostile_slot else not mine),
			"snow_turtle": hostile_slot and mine and node is SnowTurtle,
			"kiwi_hype": hostile_slot and mine and targetable and node is SkampKiwi and (node as SkampKiwi).hype_left > 0.0,
		}
		_set_groups(node, want)
	_stand_in_out()
	for proxy in proxies:
		if not is_instance_valid(proxy):
			continue
		proxy.place()
		var fighter := proxy.fighter
		_set_group(proxy, "damageable", side == PARTY and proxy.team != team and is_instance_valid(fighter) and is_targetable(fighter))
	for shield in shields:
		if is_instance_valid(shield):
			_set_group(shield, "opto_shield", int(helper_team.get(shield.get_instance_id(), -1)) != team)

## After the last slot: everyone standing is in both target groups.
func leave_slots() -> void:
	_drop_freed()
	active_team = -1
	active_side = ""
	_fix_layers()
	for entry in fighters:
		var node: Node = entry["node"]
		var targetable := is_targetable(node)
		var want := {
			"party_target": targetable,
			"damageable": targetable and node is Enemy,
			"snow_turtle": node is SnowTurtle,
			"kiwi_hype": targetable and node is SkampKiwi and (node as SkampKiwi).hype_left > 0.0,
		}
		_set_groups(node, want)
		# A KUD fighter's health stops at his floor instead of reaching 0; once
		# he is there he is out and stops fighting.
		if node is KudFighter and is_beaten(node) and not (node as KudFighter).frozen:
			(node as KudFighter).freeze()
			(node as CanvasItem).modulate = Color(0.55, 0.55, 0.62)
			(node as CollisionObject2D).collision_layer = 0
		# Donat in the duel cannot fall on his own; once he is at 1 health he stops.
		if node is Enemy and (node as Enemy).enemy_id == "donat_duel" and is_beaten(node) and node.process_mode != Node.PROCESS_MODE_DISABLED:
			node.process_mode = Node.PROCESS_MODE_DISABLED
			(node as CanvasItem).modulate = Color(0.55, 0.55, 0.62)
			(node as CollisionObject2D).collision_layer = 0
	_stand_in_out()
	for proxy in proxies:
		if is_instance_valid(proxy):
			proxy.place()
			_set_group(proxy, "damageable", false)
	for shield in shields:
		if is_instance_valid(shield):
			_set_group(shield, "opto_shield", false)

func _set_group(node: Node, group: String, want: bool) -> void:
	if want and not node.is_in_group(group):
		node.add_to_group(group)
	elif not want and node.is_in_group(group):
		node.remove_from_group(group)

func _set_groups(node: Node, want: Dictionary) -> void:
	for group: String in VIEW_GROUPS:
		var inside := node.is_in_group(group)
		if bool(want[group]) and not inside:
			node.add_to_group(group)
		elif not bool(want[group]) and inside:
			node.remove_from_group(group)

## The hidden stand-in player is never anyone's target.
func _stand_in_out() -> void:
	if world.player != null and world.player != mc and world.player.is_in_group("party_target"):
		world.player.remove_from_group("party_target")

func _drop_freed() -> void:
	for i in range(fighters.size() - 1, -1, -1):
		if not is_instance_valid(fighters[i]["node"]):
			fighters.remove_at(i)
	for i in range(shields.size() - 1, -1, -1):
		if not is_instance_valid(shields[i]):
			shields.remove_at(i)

func _fix_layers() -> void:
	for entry in fighters:
		var body := entry["node"] as CollisionObject2D
		if body == null:
			continue
		var team := int(entry["team"])
		if body.collision_layer != 0:
			body.collision_layer = TEAM_LAYERS[team]
		if body.collision_mask != 0:
			body.collision_mask = (body.collision_mask & WALLS) | (TEAM_LAYERS[1 - team] if entry["side"] == HOSTILE else 0)
	for node in world.actors_root.get_children():
		if node is Projectile:
			var team := int(helper_team.get(node.get_instance_id(), -1))
			if team >= 0:
				(node as Projectile).collision_mask = ((node as Projectile).collision_mask & WALLS) | TEAM_LAYERS[1 - team]

# ---------- helpers made during the fight ----------

func _on_node_added(node: Node) -> void:
	if world == null or node.get_parent() != world.actors_root:
		return
	if not entry_of(node).is_empty():
		return
	var team := active_team
	var maker: Node = null
	if node is SmokvaBrawler and is_instance_valid((node as SmokvaBrawler).original):
		maker = (node as SmokvaBrawler).original
	elif node is SkampKiwi.EggDrop:
		maker = (node as SkampKiwi.EggDrop).thrower
	elif node is SnowTurtle.Snowball:
		maker = (node as SnowTurtle.Snowball).thrower
	elif node is KizaruAdmin.Club:
		maker = (node as KizaruAdmin.Club).thrower
	elif node is LedomatHackers.TwoToneCopy and is_instance_valid((node as LedomatHackers.TwoToneCopy).real):
		maker = (node as LedomatHackers.TwoToneCopy).real
	elif node is LedomatHackers.Cuffs and is_instance_valid((node as LedomatHackers.Cuffs).owner_body):
		maker = (node as LedomatHackers.Cuffs).owner_body
	elif node is OptoFighter.OptoShield and is_instance_valid((node as OptoFighter.OptoShield).follow):
		maker = (node as OptoFighter.OptoShield).follow
	if maker != null:
		team = team_of(maker)
	if team < 0:
		return
	if node is Enemy:
		# Ruff's decoy and Mr. CarrotNose's snowmen: they can be hit and they
		# fight, but the fight is decided by the fighters who started it.
		var label := "Ruff" if (node as Enemy).enemy_id == "parrot_ruff_decoy" else String((node as Enemy).definition.get("name", "Helper"))
		register(node as Node2D, team, false, label, (node as Enemy).enemy_id)
		return
	helper_team[node.get_instance_id()] = team
	if node is OptoFighter.OptoShield:
		# step_shields runs the bubble from now on.
		node.process_mode = Node.PROCESS_MODE_DISABLED
		shields.append(node as Node2D)
	# Eggs, snowballs, Zvonko's clubs, the Bailiff's cuffs and Dvornik's
	# barrels, tables and bolts read "party_target" in their own physics step,
	# so they move in their team's hacker slot.
	# Olgra's Repeat copies strike through nearest_hostile, so they move in
	# her team's party slot, where the other team is in "damageable".
	if node is OlgraPowers.StrikeEcho:
		node.process_physics_priority = slot_base(team, PARTY) + 5
	# The MC's Ground Trap and Wave look for victims in "damageable" too.
	if node is GroundGlitch and (node as GroundGlitch).kind != GroundGlitch.Kind.WALL:
		node.process_physics_priority = slot_base(team, PARTY) + 15
	if node is SkampKiwi.EggDrop or node is SnowTurtle.Snowball or node is KizaruAdmin.Club or node is LedomatHackers.Cuffs \
			or node is SevinaBoss.DeckEffect or node is FlagshipWorld.CameraSpear or node is Dvornik.Thrown or node is Dvornik.ExplodingBolt or node is Dvornik.TurningBolt:
		node.process_physics_priority = slot_base(team, HOSTILE) + 5

# ---------- Opto's shields ----------

## Does what OptoShield._physics_process does, with teams: counts down, follows
## Opto, stops the other team's shots at the bubble, fades and ends.
func step_shields(delta: float) -> void:
	# A freed shield can't be passed to erase() on a typed array, so the gone
	# ones are filtered out first.
	var kept: Array = []
	for i in shields.size():
		var s = shields[i]
		if is_instance_valid(s) and not (s as Node2D).is_queued_for_deletion():
			kept.append(s)
	shields.assign(kept)
	for shield in shields.duplicate():
		var bubble := shield as OptoFighter.OptoShield
		var team := int(helper_team.get(bubble.get_instance_id(), -1))
		bubble.left -= delta
		if is_instance_valid(bubble.follow):
			bubble.global_position = bubble.follow.global_position
		for node in world.actors_root.get_children():
			if node is Projectile and not node.is_queued_for_deletion() and int(helper_team.get(node.get_instance_id(), team)) != team \
					and bubble.covers((node as Node2D).global_position + Vector2(0, 8)):
				node.queue_free()
		if bubble.left < 0.6:
			bubble.modulate.a = maxf(0.0, bubble.left / 0.6)
		if bubble.left <= 0.0:
			shields.erase(shield)
			bubble.queue_free()

## Runs at the start of one slot, or after all of them when team is -1.
class Slot extends Node:
	var teams: ArenaTeams
	var team := -1
	var side := ""

	func _init(owner_teams: ArenaTeams, slot_team: int, slot_side: String) -> void:
		teams = owner_teams
		team = slot_team
		side = slot_side
		name = "Slot%d%s" % [team, side.capitalize()] if team >= 0 else "AfterSlots"

	func _physics_process(_delta: float) -> void:
		if team >= 0:
			teams.enter_slot(team, side)
		else:
			teams.leave_slots()
