class_name KizaruSoldiers
extends Node

## Republic soldiers on Dvornik's Istrator ship (SmokvaWorld), in groups of one
## to three in rooms along the way to the bridge and in some rooms off it, on
## all three decks. None are on the bridge or in the coat room where the party
## climbs in.
##
## A soldier waits where he stands (Enemy, not moving, not a target for the
## companions) until whoever the player controls walks into one of the rooms
## his group watches; then the whole group rushes the party. Archers stay where
## they are and shoot. A beaten soldier is saved as the flight flag
## "kz_soldier_<id>" and does not come back after a load. A load puts the
## soldiers not yet beaten back in their places, waiting. A knockout aboard
## wakes the player in the coat room, and the soldiers not yet beaten go back
## to their places and wait again (_set_respawn also wakes a player knocked
## out on the Lasta in flight in her control room).
##
## Positions are plan pixels of tools/kizaru_interior_map.py (the decks are
## drawn at 2x); rooms are the concept's room numbers (KizaruFog's room id is
## the number + 9).

const ART := "res://assets/art/artichoke/objects/"
const TEXTURES := {
	"republic_archer": ART + "republic_soldier.png",
	"republic_spearman": ART + "republic_soldier_2.png",
	"republic_swordsman": ART + "republic_soldier_3.png",
	"republic_guardsman": ART + "republic_guardsman.png",
}
const SWORD := "republic_swordsman"
const SPEAR := "republic_spearman"
const BOW := "republic_archer"
const SERGEANT := "republic_guardsman"
## Dvornik's crew: the same Republic soldiers as elsewhere, with the same
## level, health and damage from GameData.ENEMIES (user, 2026-11-12). Only
## their armor is raised.
const HEALTH_SCALE := 1.0
const DAMAGE_SCALE := 1.0
const ARMOR_BONUS := 2

## Each group: id, the doorway the party comes in by (plan pixels), deck, rooms that wake it (the first is its own room), the line
## shown when it rushes, and its soldiers as [kind, plan x, plan y].
const GROUPS := [
	# main deck, on the way to the bridge
	{"id": "boot", "enter": [139, 77], "deck": "main", "rooms": [2], "line": "Two soldiers pulling on white slippers in the Boot Room jump up. The cupboard door bangs open behind you.",
		"soldiers": [[SWORD, 128, 96], [SPEAR, 150, 96]]},
	{"id": "cupboard", "enter": [160, 58], "deck": "main", "rooms": [3, 2], "line": "",
		"soldiers": [[SWORD, 169, 62]]},
	{"id": "gallery", "enter": [142, 114], "deck": "main", "rooms": [4], "line": "A soldier dusting Dvornik's portraits drops his duster; an archer behind the velvet rope nocks an arrow.",
		"soldiers": [[BOW, 164, 114], [SPEAR, 132, 122]]},
	{"id": "mirrors", "enter": [118, 113], "deck": "main", "rooms": [5], "line": "Two soldiers practising salutes in the mirrors turn round, swords out.",
		"soldiers": [[SWORD, 88, 98], [SWORD, 108, 120]]},
	{"id": "armoury", "enter": [188, 68], "deck": "main", "rooms": [9], "line": "Two soldiers cleaning the racks in the Armoury grab what they were cleaning.",
		"soldiers": [[SPEAR, 214, 58], [SWORD, 220, 68]]},
	{"id": "trophies", "enter": [196, 82], "deck": "main", "rooms": [10], "line": "A sergeant polishing Dvornik's cups shouts, and the soldier holding the polish tin runs at you.",
		"soldiers": [[SWORD, 184, 98], [SERGEANT, 212, 104]]},
	{"id": "records", "enter": [242, 92], "deck": "main", "rooms": [11], "line": "A clerk with a spear looks up from the files; an archer climbs onto a cabinet.",
		"soldiers": [[SPEAR, 300, 120], [BOW, 400, 132]]},
	# main deck, off the way
	{"id": "servants", "enter": [206, 126], "deck": "main", "rooms": [36], "line": "Two soldiers in aprons push back from the servants' table.",
		"soldiers": [[SWORD, 198, 144], [SPEAR, 220, 172]]},
	# upper deck, on the way
	{"id": "tea", "enter": [98, 108], "deck": "upper", "rooms": [6], "line": "The sergeant puts down his tea. The soldier at the piano stops playing.",
		"soldiers": [[SERGEANT, 132, 98], [SWORD, 104, 94]]},
	{"id": "promenade", "enter": [114, 70], "deck": "upper", "rooms": [7], "line": "Two archers on watch at the rail turn their bows on you.",
		"soldiers": [[BOW, 62, 66], [BOW, 84, 66]]},
	{"id": "radio", "enter": [170, 72], "deck": "upper", "rooms": [8], "line": "Zvonko's crew at the microphone desk: \"Boarders in the studio!\"",
		"soldiers": [[SPEAR, 270, 110], [SWORD, 330, 110], [BOW, 300, 164]]},
	# upper deck, off the way
	{"id": "cards", "enter": [124, 128], "deck": "upper", "rooms": [32], "line": "Three soldiers drop their cards. Five aces fall on the floor.",
		"soldiers": [[SWORD, 112, 156], [SPEAR, 142, 156], [SWORD, 127, 172]]},
	# lower deck, all off the way
	{"id": "galley", "enter": [70, 70], "deck": "lower", "rooms": [23], "line": "The cook comes at you with a sword in one hand and a ladle in the other.",
		"soldiers": [[SWORD, 38, 70]]},
	{"id": "bunks", "enter": [66, 112], "deck": "lower", "rooms": [24], "line": "Three soldiers roll out of their bunks, half asleep and angry.",
		"soldiers": [[SWORD, 38, 114], [SPEAR, 56, 114], [SWORD, 74, 114]]},
	{"id": "engine", "enter": [84, 92], "deck": "lower", "rooms": [20], "line": "Two stokers by the engine core come round it at you.",
		"soldiers": [[SPEAR, 94, 104], [SWORD, 124, 82]]},
	{"id": "vats", "enter": [390, 136], "deck": "lower", "rooms": [43], "line": "Two soldiers stirring the polish vats come at you, dripping gold.",
		"soldiers": [[SWORD, 360, 184], [SPEAR, 420, 160]]},
]

var world: SmokvaWorld
## Enemy per soldier id ("<group>_<n>"), only those not yet beaten.
var soldiers: Dictionary = {}
var _awake: Dictionary = {}
var _respawn_place := ""

func _init(smokva: SmokvaWorld) -> void:
	world = smokva
	name = "KizaruSoldiers"

func _ready() -> void:
	world.player.respawned.connect(_on_respawned)

static func flag(soldier_id: String) -> String:
	return "kz_soldier_" + soldier_id

## Soldiers are aboard from the boarding until the Admins are beaten.
func wanted() -> bool:
	return world.kizaru_admins_waiting()

## Every soldier not yet beaten back in his place, waiting.
func reset() -> void:
	for enemy in soldiers.values():
		if is_instance_valid(enemy):
			# Off the tree now, so the new soldiers get the same names.
			enemy.get_parent().remove_child(enemy)
			enemy.queue_free()
	soldiers.clear()
	_awake.clear()
	if not wanted():
		return
	for group: Dictionary in GROUPS:
		var soldier_list: Array = group["soldiers"]
		for i in soldier_list.size():
			var soldier_id := "%s_%d" % [group["id"], i + 1]
			if world.skamp_flight_flag(flag(soldier_id)):
				continue
			var entry: Array = soldier_list[i]
			var enemy := Enemy.new()
			enemy.configure(entry[0], TEXTURES[entry[0]], plan_point(group["deck"], Vector2(entry[1], entry[2])), "story_kz_" + soldier_id)
			_toughen(enemy)
			world.actors_root.add_child(enemy)
			enemy.name = "KizaruSoldier_" + soldier_id
			enemy.set_meta("kz_group", group["id"])
			enemy.set_meta("kz_id", soldier_id)
			enemy.defeated.connect(_on_defeated.bind(soldier_id))
			soldiers[soldier_id] = enemy
			_wait(enemy)

func _toughen(enemy: Enemy) -> void:
	var stats := enemy.definition
	stats["max_health"] = roundi(float(stats["max_health"]) * HEALTH_SCALE)
	stats["damage"] = roundi(float(stats["damage"]) * DAMAGE_SCALE)
	stats["armor"] = int(stats.get("armor", 0)) + ARMOR_BONUS
	enemy.max_health = int(stats["max_health"])
	enemy.health = enemy.max_health
	enemy._label.text = "%s  Lv.%d" % [stats["name"], stats["level"]]

## A plan pixel of `deck` as a world position on open floor.
func plan_point(deck: String, at: Vector2) -> Vector2:
	var rect: Rect2 = world.kz_rects["kz_" + deck]
	return world._walkable(rect.position + at * 2.0)

func _wait(enemy: Enemy) -> void:
	enemy.process_mode = Node.PROCESS_MODE_DISABLED
	enemy.remove_from_group("damageable")
	enemy.velocity = Vector2.ZERO

func _wake(enemy: Enemy) -> void:
	if enemy.process_mode != Node.PROCESS_MODE_DISABLED:
		return
	enemy.process_mode = Node.PROCESS_MODE_INHERIT
	enemy.add_to_group("damageable")
	enemy.hold_ground = enemy.enemy_id == BOW
	enemy.state = Enemy.State.CHASE

## True once the group has rushed (since the last load or knockout).
func group_awake(group_id: String) -> bool:
	return _awake.has(group_id)

## Wakes a group: its soldiers rush the party.
func wake_group(group_id: String) -> void:
	if _awake.has(group_id):
		return
	_awake[group_id] = true
	var line := ""
	for group: Dictionary in GROUPS:
		if group["id"] == group_id:
			line = group["line"]
	var any := false
	for enemy in soldiers.values():
		if is_instance_valid(enemy) and enemy.get_meta("kz_group") == group_id:
			_wake(enemy)
			any = true
	if any and not line.is_empty():
		GameState.notify(line)

func _physics_process(_delta: float) -> void:
	if world.player == null:
		return
	if wanted() != (not soldiers.is_empty() or _all_beaten()):
		reset()
	_set_respawn()
	if soldiers.is_empty() or not world.in_kizaru() or get_tree().paused:
		return
	var deck := world.area().trim_prefix("kz_")
	var fog = world.kizaru_fog.get(deck)
	if fog == null:
		return
	var room: int = fog.room_at(world.controlled_actor().global_position) - 9
	for group: Dictionary in GROUPS:
		if group["deck"] == deck and room in group["rooms"]:
			wake_group(group["id"])
	# A soldier hit while he waits (by a companion's ring, say) wakes his group.
	for enemy in soldiers.values():
		if is_instance_valid(enemy) and enemy.health < enemy.max_health:
			wake_group(enemy.get_meta("kz_group"))

func _all_beaten() -> bool:
	if not wanted():
		return false
	for group: Dictionary in GROUPS:
		for i in (group["soldiers"] as Array).size():
			if not world.skamp_flight_flag(flag("%s_%d" % [group["id"], i + 1])):
				return false
	return true

## Where a knockout wakes the player: in the Istrator ship's coat room when he is
## aboard it, in the Lasta's control room when he is on the Lasta in flight,
## and in Smokva otherwise.
func _set_respawn() -> void:
	var place := "smokva"
	if world.in_kizaru(world.player.global_position):
		place = "kizaru"
	elif world.in_flight() and world.in_ship(world.player.global_position):
		place = "lasta"
	if place == _respawn_place:
		return
	_respawn_place = place
	match place:
		"kizaru":
			world.player.respawn_position = world.marker("kz_main_entry")
			world.player.respawn_location_name = "the Istrator ship's coat room"
		"lasta":
			world.player.respawn_position = world.marker("flight_entry")
			world.player.respawn_location_name = "the Lasta's control room"
		_:
			world.player.respawn_position = world.marker("respawn")
			world.player.respawn_location_name = "Smokva"

func _on_defeated(_persistent_id: String, soldier_id: String) -> void:
	world.set_skamp_flight_flag(flag(soldier_id))
	soldiers.erase(soldier_id)

func _on_respawned() -> void:
	if _respawn_place != "kizaru":
		return
	reset()
