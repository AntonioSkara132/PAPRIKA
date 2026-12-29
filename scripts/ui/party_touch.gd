extends RefCounted
## What the touch screen shows about the party: whose body the player can be in,
## and the order the others are on. TouchControls draws the faces and the orders
## button from this. It sends the number keys and Q, R, T, so each world's own
## rules about switching and orders still apply.

const ORDERS := ["follow", "hold", "attack"]
const SELECT_ACTIONS := ["party_player", "party_first", "party_second", "party_third"]

## Everyone the player can take over now, their own body included:
## {action, body, health, max_health, down, active}. Empty with fewer than two.
static func members(world: Node) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	if world == null or not world.has_method("controlled_actor") or _keys_off(world):
		return found
	var player: Variant = world.get("player")
	if not is_instance_valid(player):
		return found
	var active: Variant = world.controlled_actor()
	var party := _party(world)
	if party != null:
		if party.player_playable:
			found.append(_member(0, player, GameState.health, GameState.max_health, false, active))
		for i in party.companions.size():
			var companion: RaidSoldier = party.companions[i]
			if i + 1 < SELECT_ACTIONS.size() and is_instance_valid(companion) and party.playable(companion):
				found.append(_member(i + 1, companion, companion.health, companion.max_health, companion.down, active))
	elif world is BavarinWorld:
		if _bavarin_switch(world):
			var donat: DonatFighter = world.donat_fighter
			found.append(_member(0, player, GameState.health, GameState.max_health, false, active))
			found.append(_member(1, donat, donat.health, donat.max_health, donat.down, active))
	elif GameState.squad_deployed:
		found.append(_member(0, player, GameState.health, GameState.max_health, false, active))
		for i in GameState.squad_recruits.size():
			var id: String = GameState.squad_recruits[i]
			var villager: Variant = world.find_villager(id)
			if is_instance_valid(villager):
				var member: Dictionary = GameState.squad_members.get(id, {})
				found.append(_member(i + 1, villager, int(member.get("health", 0)), int(member.get("max_health", 24)), GameState.recruit_recovering(id), active))
	if found.size() < 2:
		found.clear()
	return found

## The order the others are on: "follow", "hold" or "attack", "mixed" when they
## differ, or "" when nobody takes orders here.
static func order(world: Node) -> String:
	var orders: Array[String] = []
	if world == null or _keys_off(world):
		return ""
	var party := _party(world)
	if party != null:
		for i in party.companions.size():
			var companion: RaidSoldier = party.companions[i]
			if i + 1 != party.controlled and is_instance_valid(companion) and (party.playable(companion) or party._takes_orders.has(companion)):
				orders.append(companion.order)
		if party.controlled != 0 and party.player_playable:
			orders.append(party.player_order)
	elif world is BavarinWorld:
		if _bavarin_switch(world) and not world.bodies_switched:
			orders.append(world.donat_fighter.order)
	elif world is IskraWorld or world is OtpornikWorld:
		for companion: Variant in [world.get("davor"), world.get("veki")]:
			if world is IskraWorld and companion != world.davor:
				continue
			if is_instance_valid(companion) and not companion.down:
				orders.append(companion.order)
	elif world is StationWorld:
		if world._round == "squad":
			for ally: Variant in world._allies:
				if is_instance_valid(ally):
					orders.append(String(ally.training_order))
	elif world is ArtichokeWorld and world.squad_deployed():
		orders.append(world._raid_order)
	elif GameState.squad_deployed:
		if GameState.controlled_member_id != "player":
			orders.append(GameState.player_order)
		for id: String in GameState.squad_recruits:
			if id != GameState.controlled_member_id:
				orders.append(String((GameState.squad_members.get(id, {}) as Dictionary).get("order", "follow")))
	if orders.is_empty():
		return ""
	for other in orders:
		if other != orders[0]:
			return "mixed"
	return orders[0] if ORDERS.has(orders[0]) else "mixed"

## The part of a character's picture with the head: a square at the top of the
## drawn pixels, as wide as they are.
static func head_region(texture: Texture2D) -> Rect2:
	var key := texture.get_rid()
	if not _heads.has(key):
		var image := texture.get_image()
		var used := Rect2i(Vector2i.ZERO, Vector2i(texture.get_size()))
		if image != null:
			if image.is_compressed():
				image.decompress()
			used = image.get_used_rect()
		var side := minf(maxf(used.size.x, 8.0), used.size.y * 0.62)
		_heads[key] = Rect2(used.position.x + (used.size.x - side) * 0.5, used.position.y - 1.0, side, side)
	return _heads[key]

static var _heads := {}

static func _member(slot: int, body: Node2D, health: int, max_health: int, down: bool, active: Variant) -> Dictionary:
	return {"action": SELECT_ACTIONS[slot], "body": body, "health": health, "max_health": max_health, "down": down, "active": body == active}

static func _party(world: Node) -> TravelParty:
	var party: Variant = world.get("party")
	return party as TravelParty if party is TravelParty and is_instance_valid(party) else null

static func _bavarin_switch(world: BavarinWorld) -> bool:
	return is_instance_valid(world.donat_fighter) and ((world.fight_active and not world._fight_ending and world.fight_stage != "duel") or world.splitting())

## The parts of the story where the number keys and Q, R, T do nothing: duels,
## standoffs, and places where everyone else is somewhere else.
static func _keys_off(world: Node) -> bool:
	if world is Rock77World:
		return world._standoff_on
	if world is KalafatWorld:
		return world.duel_running() or world.second_running()
	if world is SkampWorld:
		return world.raid_part != "" and is_instance_valid(world.duellist)
	if world is AmbarWorld:
		return world.fight != "" and bool(world.FIGHTS[world.fight].get("alone", false))
	if world is DijkhavenWorld:
		return world.area in ["brig", "escort"] or (world.jobs != null and world.jobs.riding)
	if world is TransferStationWorld:
		return world._busy
	return false
