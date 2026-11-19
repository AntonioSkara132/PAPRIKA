class_name AmbarTeams
extends ArenaTeams

## ArenaTeams for the fights in Pajser (AmbarWorld), where team 0 is the
## player's side: the Lastans and the Snow Turtles.
##
## Two things differ from the arena:
##   - The player is moved by the keyboard, and a key press is handled between
##     physics frames, when ArenaTeams has put everyone standing in
##     "damageable". The Turtles are Enemies, so after the last slot they are
##     taken out of "damageable" again (leave_slots); otherwise the player's
##     sword would pick them.
##   - The player's own shots are made between physics frames too, when no
##     slot is running, so ArenaTeams cannot give them a team. A shot fired by
##     the party (Projectile.from_player) is put on team 0 once it is set up
##     (_claim_shot), so it never hits a Turtle on team 0's layer.
## The player is always `mc`, so _stand_in_out never takes the player out of
## "party_target", and clear() keeps them.

func clear() -> void:
	var keep := mc
	super.clear()
	mc = keep

func leave_slots() -> void:
	super.leave_slots()
	for entry in fighters:
		var node: Node = entry["node"]
		if int(entry["team"]) == 0 and node is Enemy and node.is_in_group("damageable"):
			node.remove_from_group("damageable")

func _on_node_added(node: Node) -> void:
	super._on_node_added(node)
	if node is Projectile and world != null and node.get_parent() == world.actors_root and not helper_team.has(node.get_instance_id()):
		_claim_shot.call_deferred(node)

## Called after the shot's configure(): a party shot made outside the slots
## goes on team 0.
func _claim_shot(node: Node) -> void:
	if fighters.is_empty() or not is_instance_valid(node) or helper_team.has(node.get_instance_id()):
		return
	var shot := node as Projectile
	if not shot.from_player:
		return
	helper_team[shot.get_instance_id()] = 0
	shot.collision_mask = (shot.collision_mask & WALLS) | TEAM_LAYERS[1]
