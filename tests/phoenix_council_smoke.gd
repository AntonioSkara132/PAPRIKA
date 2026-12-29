extends Node

## A quick pass over the council after Gregorio's death (PhoenixCouncil): a
## save from after the summit loads into the morning in the great hall; the
## grand stairs lead to the council chamber, where the council sits at the
## table and the party takes its places; sitting at the MC's place plays the
## council (Zuckrov walks in to the map, everyone stands) and the city scene;
## "council_done" is saved, and a load after it keeps the chamber open and
## empty. Run headless with --fixed-fps 60 and XDG_DATA_HOME set to a test
## directory.

const Summit := preload("res://tests/ky_summit_smoke.gd")
const Confrontation := preload("res://tests/phoenix_confrontation_smoke.gd")

## The news scene's lines up to the messenger.
const NEWS_OPENING := [
	["", "The next morning the council meets again. Someone has lit the brazier at last."],
	["", "Bojko's chair is empty. So is the stand in the niche: the Istrator armour is gone, and its black sash lies on the floor."],
	["Head of the palace guard", "The night watch saw him go down to the harbour after midnight. Nobody stopped him. Nobody stops the KUD."],
	["Štipki", "(At the window, counting the ships coming down to the harbour.) Twenty-two, twenty-three... Zuckrov's call went out last night, and they're answering. Every yard, every station. Except one. Kalafat hasn't sent a single ship."],
	["Head of the palace guard", "And this was pinned to the empty stand. (He holds out a letter.)"],
	["Olgra", "(She reads it aloud.) \"Hello, traitors. If you want your fleet, come to Kalafat. Breecia is waiting for you.\""],
	["Malko", "He took Gregorio's armour. He means to fight in it."],
]

var game: Node
var world: PhoenixWorld
var ui: GameUI
var failures := 0
var checks := 0

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	var data_home := OS.get_environment("XDG_DATA_HOME")
	if data_home.is_empty() or not ProjectSettings.globalize_path(GameState.SAVE_PATH).begins_with(data_home + "/"):
		_check(false, "the test requires an isolated save directory")
		_finish()
		return
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(game)
	await get_tree().process_frame
	ui = game.game_ui
	Confrontation.set_story_flags()
	for flag: String in [OptoFighter.TRAINED_FLAG, GameState.PHOENIX_TRAINING_REWARD_FLAG, "skrapa_arrived", "skrapa_flown"]:
		if not GameState.defeated_persistent_enemies.has(flag):
			GameState.defeated_persistent_enemies.append(flag)
	for flag: String in ["jailed", "cell_open", "shack_inside", "donat_at_shack", "mc_out"] + Summit.STORM_FLAGS + ["summit_stair", "summit_kud", "summit_won", "summit_done"]:
		GameState.defeated_persistent_enemies.append("phoenix_" + flag)
	GameState.remember_player_position(Vector2.ZERO)
	game._on_story_travel_requested("phoenix")
	await _frames(6)
	world = game.world as PhoenixWorld
	await _end_scenes()
	await _frames(4)
	_map()
	await _morning()
	await _chamber()
	await _council()
	await _reload()
	_finish()

func _map() -> void:
	_check(world.area_rects.has("council_chamber") and PhoenixWorld.AREAS.has("council_chamber"), "the council chamber is on the map and named")
	for id: String in ["cn_stairs_at", "cn_seat_mc", "cn_zuckrov"] + PhoenixCouncil.PEOPLE.keys().map(func(k: String) -> String: return "cn_seat_" + k):
		_check(world.markers.has(id) and world.area(world.marker(id)) == "council_chamber", "%s is in the chamber" % id)
	_check(world.tiled_loader.is_walkable_position(world.marker("cn_stairs_at")) and world.tiled_loader.is_walkable_position(world.marker("cn_seat_mc")),
		"the top of the stairs and the MC's place are open floor")

func _morning() -> void:
	_check(world.has_flag("council_morning") and world.area(world.player.global_position) == "great_hall", "a load after the summit wakes the party in the great hall")
	_check(not world.gregorio.visible and not world.malko.visible, "Gregorio and the palace's Malko are gone")
	_check(world.story_status_text().contains("council chamber"), "the status sends the player to the council chamber")
	for body: RaidSoldier in [world.party_donat, world.party_opto, world.party_olgra]:
		_check(is_instance_valid(body), "%s is in the party" % (body.soldier_name if is_instance_valid(body) else "a companion"))

func _chamber() -> void:
	world._on_spot("hall_stairs")
	await _frames(4)
	_check(world.area(world.player.global_position) == "council_chamber", "the grand stairs lead up to the council chamber")
	var council := world.council
	for id: String in council.people:
		var person := council.people[id] as Node2D
		_check(person.visible and person.global_position.distance_to(world.marker("cn_seat_" + id)) < 2.0, "%s sits at the table" % id)
	_check(not council.zuckrov.visible, "Zuckrov is not there yet")
	for pair: Array in [[world.party_donat, "cn_seat_donat"], [world.party_opto, "cn_seat_opto"], [world.party_olgra, "cn_seat_olgra"]]:
		var body := pair[0] as RaidSoldier
		_check(body.order == "hold" and body.global_position.distance_to(world.marker(pair[1])) < 12.0, "%s takes their place" % body.soldier_name)
	council.talk("bojko")
	_check(ui.scene_playing(), "Bojko answers before the meeting")
	await _end_scenes()
	world._on_spot("cn_stairs")
	await _frames(4)
	_check(world.area(world.player.global_position) == "great_hall" and world.party_donat.order != "hold", "down the chamber's stairs, and the party follows again")
	world._on_spot("hall_stairs")
	await _frames(4)

func _council() -> void:
	var council := world.council
	world._on_spot("cn_seat_mc")
	await _frames(2)
	_check(ui.scene_playing() and council._scene_on, "sitting down starts the council")
	var zuckrov_at_map := false
	var bojko_stood := false
	for i in 400:
		if world.has_flag("council_done"):
			break
		if council.zuckrov.visible and council.zuckrov.global_position.distance_to(world.marker("cn_zuckrov")) < 2.0:
			zuckrov_at_map = true
		if ui.scene_playing():
			if String(ui._scene_lines[maxi(0, ui._scene_index)].get("text", "")).contains("last of all"):
				bojko_stood = true
			ui._end_scene(Callable())
		await _frames(4)
	_check(zuckrov_at_map, "Zuckrov walks in to the map")
	_check(bojko_stood, "Bojko stands last")
	_check(world.has_flag("council_done") and _saved("phoenix_council_done"), "the council and the city are over and saved")
	_check(world.area(world.player.global_position) == "city", "the city scene leaves the party in the city")
	_check(not council._scene_on and not council.zuckrov.visible, "the scene's people are gone afterwards")

func _reload() -> void:
	_check(game._load_saved_game(), "a load after the council")
	await _frames(8)
	world = game.world as PhoenixWorld
	await _end_scenes()
	for id: String in world.council.people:
		_check(not (world.council.people[id] as Node2D).visible, "after the council %s has left the chamber" % id)
	world._on_spot("hall_stairs")
	await _frames(4)
	_check(world.area(world.player.global_position) == "council_chamber", "the grand stairs still lead to the chamber")
	await _news()
	await _finish_news_reload()

## The morning after: going up plays the news, Bojko's chair and the armour
## stand are empty, the messenger names Papus, and "war_news" is saved.
func _news() -> void:
	var council := world.council
	_check(council.empty_stand.visible, "the armour stand is empty after the council")
	_check(ui.scene_playing() and council._news_on, "going up the morning after plays the news")
	_check(not (council.people["bojko"] as Node2D).visible and (council.people["malko"] as Node2D).visible, "Malko is at the table, Bojko is not")
	var papus := false
	var messenger_seen := false
	var said: Array = []
	for i in 200:
		if world.has_flag("war_news"):
			break
		if ui.scene_playing():
			for line: Dictionary in ui._scene_lines:
				said.append([String(line.get("speaker", "")), String(line.get("text", ""))])
				if String(line.get("text", "")).contains("Papus"):
					papus = true
			ui._end_scene(Callable())
		if council.messenger.visible:
			messenger_seen = true
		await _frames(4)
	_check(messenger_seen and papus, "the messenger comes in with the news from Papus")
	var first := said.slice(0, NEWS_OPENING.size())
	_check(first == NEWS_OPENING, "the news opens with Bojko gone, the ships coming in, and his letter")
	_check(said.size() > NEWS_OPENING.size() and said[NEWS_OPENING.size()][0] == "Messenger", "the messenger speaks right after the letter")
	_check(not said.any(func(pair: Array) -> bool: return pair[0] == "Head of the harbour" or String(pair[1]).contains("courier")), "nobody says where Bojko went before the letter")
	_check(said.back() == ["Zuckrov", "Go. The ships are still coming in. When you come back, the harbour will be full."], "Zuckrov's last line says the ships are still coming in")
	_check(world.has_flag("war_news") and _saved("phoenix_war_news"), "the news is over and saved")
	_check(not council.messenger.visible and not council.zuckrov.visible and not (council.people["malko"] as Node2D).visible, "the chamber empties after the news")
	_check(world.story_status_text().contains("Kalafat"), "the status points at Kalafat")

func _finish_news_reload() -> void:
	_check(game._load_saved_game(), "a load after the news")
	await _frames(8)
	world = game.world as PhoenixWorld
	await _end_scenes()
	_check(world.council.empty_stand.visible and world.story_status_text().contains("Kalafat"), "after a load the stand is still empty and the status still says Kalafat")

func _saved(key: String) -> bool:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(GameState.SAVE_PATH))
	return parsed is Dictionary and str(parsed).contains(key)

func _end_scenes() -> void:
	for i in 12:
		if not ui.scene_playing():
			return
		ui._end_scene(Callable())
		await _frames(2)

func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame

func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
	print(("PASS " if ok else "FAIL ") + label)

func _finish() -> void:
	print("phoenix_council_smoke: %d checks, %d failures" % [checks, failures])
	get_tree().quit(1 if failures > 0 else 0)
