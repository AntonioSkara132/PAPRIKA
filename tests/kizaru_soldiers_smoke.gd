extends Node

## The Republic soldiers on Dvornik's Istrator ship (KizaruSoldiers): every
## soldier stands in his group's room, none on the bridge or in the coat room;
## they wait until the party walks into their room and then rush it, archers
## standing where they are; a beaten soldier stays beaten after a load, and the
## others are back in their places; a knockout aboard wakes the player in the
## coat room. Run with an isolated XDG_DATA_HOME.

var game: Node
var smokva: SmokvaWorld
var ui: GameUI
var failures := 0
var checks := 0

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	var data_home := OS.get_environment("XDG_DATA_HOME")
	if data_home.is_empty() or not ProjectSettings.globalize_path(GameState.SAVE_PATH).begins_with(data_home + "/"):
		_check(false, "Istrator soldier tests require an isolated save directory")
		_finish()
		return
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(game)
	await get_tree().process_frame
	ui = game.game_ui
	KizaruSoldiersSetup.flags()
	game._on_story_travel_requested("smokva")
	await get_tree().process_frame
	smokva = game.world as SmokvaWorld
	if smokva == null:
		_check(false, "Smokva loads")
		_finish()
		return
	ui.cancel_scene()
	_check(smokva.kizaru_soldiers.soldiers.size() == _total(), "all %d soldiers are aboard before the party crosses" % _total())
	smokva.cross_to_kizaru()
	await _frames(2)
	ui.cancel_scene()
	_check_places()
	await _check_rush()
	await _check_load()
	await _check_knockout()
	_finish()

func _total() -> int:
	var n := 0
	for group: Dictionary in KizaruSoldiers.GROUPS:
		n += (group["soldiers"] as Array).size()
	return n

func _room(at: Vector2) -> int:
	var fog: SmokvaWorld.KizaruFog = smokva.kizaru_fog.get(smokva.area(at).trim_prefix("kz_"))
	return fog.room_at(at) - 9 if fog != null else -1

func _check_places() -> void:
	var per_deck := {}
	for group: Dictionary in KizaruSoldiers.GROUPS:
		for enemy: Enemy in _group(group["id"]):
			var room := _room(enemy.global_position)
			_check(smokva.area(enemy.global_position) == "kz_" + group["deck"] and room == group["rooms"][0], "%s stands in room %d on the %s deck (in %d)" % [enemy.name, group["rooms"][0], group["deck"], room])
			_check(not smokva.on_kizaru_bridge(enemy.global_position), "%s is not on the bridge" % enemy.name)
			_check(room != 1, "%s is not in the coat room" % enemy.name)
			_check(smokva.tiled_loader.is_walkable_position(enemy.global_position), "%s stands on open floor" % enemy.name)
			_check(enemy.process_mode == Node.PROCESS_MODE_DISABLED and not enemy.is_in_group("damageable"), "%s waits" % enemy.name)
			per_deck[group["deck"]] = int(per_deck.get(group["deck"], 0)) + 1
		_check((group["soldiers"] as Array).size() <= 3, "group %s has 1 to 3 soldiers" % group["id"])
	print("Soldiers per deck: ", per_deck)
	_check(not smokva.kizaru_soldiers.group_awake("boot") and not smokva.kizaru_soldiers.group_awake("cupboard"), "the coat room is quiet: nobody rushes the party where it climbs in")

func _check_rush() -> void:
	var trophies := _group("trophies")
	var start := trophies[0].global_position
	smokva.move_player(smokva.marker("kz_main_trophies") + Vector2(0, 30))
	# Few frames: the soldiers have ordinary health, and the party beats them quickly.
	await _frames(6)
	_check(smokva.kizaru_soldiers.group_awake("trophies"), "walking into the Trophy Room wakes its soldiers")
	var first := trophies[0]
	_check(not is_instance_valid(first) or (first.process_mode != Node.PROCESS_MODE_DISABLED and first.is_in_group("damageable")), "they fight")
	_check(not is_instance_valid(first) or first.global_position.distance_to(start) > 4.0 or first.state != Enemy.State.IDLE, "and rush the party")
	_check(not smokva.kizaru_soldiers.group_awake("armoury") and not smokva.kizaru_soldiers.group_awake("records"), "the rooms next door still wait")
	smokva.move_player(smokva.marker("kz_upper_microphone") + Vector2(0, 40))
	await _frames(2)
	var archer: Enemy
	for enemy in _group("radio"):
		if enemy.enemy_id == KizaruSoldiers.BOW:
			archer = enemy
	var archer_at := archer.global_position
	await _frames(60)
	_check(smokva.kizaru_soldiers.group_awake("radio") and archer.hold_ground and archer.global_position.distance_to(archer_at) < 1.0, "the Radio Room's archer stays back and shoots")
	_check(_group("radio").size() == 3, "the Radio Room has three")
	smokva.move_player(smokva.marker("kz_main_entry"))
	await _frames(2)
	_check(not smokva.kizaru_soldiers.group_awake("boot"), "back in the coat room, the Boot Room still waits")
	smokva.move_player(smokva.marker("kz_main_boot_sign"))
	await _frames(4)
	_check(smokva.kizaru_soldiers.group_awake("boot") and smokva.kizaru_soldiers.group_awake("cupboard"), "the Boot Room wakes the soldier in the cupboard too")

func _check_load() -> void:
	var beaten: Enemy = _group("gallery")[0]
	var beaten_id := String(beaten.get_meta("kz_id"))
	beaten.take_damage(999, beaten.global_position)
	await _frames(2)
	_check(smokva.skamp_flight_flag(KizaruSoldiers.flag(beaten_id)), "a beaten soldier is saved as beaten")
	var left := smokva.kizaru_soldiers.soldiers.size()
	smokva.move_player(smokva.marker("kz_main_entry"))
	smokva.capture_player_position()
	_check(GameState.save_game() and game._load_saved_game(), "saving and loading aboard")
	await get_tree().process_frame
	smokva = game.world as SmokvaWorld
	ui.cancel_scene()
	await _frames(2)
	_check(not smokva.kizaru_soldiers.soldiers.has(beaten_id) and smokva.actors_root.get_children().all(func(n) -> bool: return not n.has_meta("kz_id") or n.get_meta("kz_id") != beaten_id), "the beaten soldier stays beaten after a load")
	_check(smokva.kizaru_soldiers.soldiers.size() == left, "the others are all back (%d)" % left)
	_check(not smokva.kizaru_soldiers.group_awake("gallery") and _group("gallery")[0].process_mode == Node.PROCESS_MODE_DISABLED, "after a load the soldiers wait in their rooms again")

func _check_knockout() -> void:
	smokva.move_player(smokva.marker("kz_lower_engine"))
	await _frames(20)
	_check(smokva.kizaru_soldiers.group_awake("engine"), "the engine room wakes")
	smokva.player.take_damage(99999, smokva.player.global_position, true)
	await _frames(3)
	_check(smokva.area() == "kz_main" and smokva.player.global_position.distance_to(smokva.marker("kz_main_entry")) < 24.0, "a knockout aboard wakes the player in the coat room (%s)" % smokva.area())
	_check(not smokva.kizaru_soldiers.group_awake("engine") and _group("engine")[0].process_mode == Node.PROCESS_MODE_DISABLED, "the soldiers go back to their places and wait")

func _group(id: String) -> Array[Enemy]:
	var out: Array[Enemy] = []
	for enemy in smokva.kizaru_soldiers.soldiers.values():
		if is_instance_valid(enemy) and enemy.get_meta("kz_group") == id:
			out.append(enemy)
	return out

func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame

func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL " + message)

func _finish() -> void:
	print("Istrator soldiers smoke: %d checks, %d failures" % [checks, failures])
	get_tree().quit(0 if failures == 0 else 1)
