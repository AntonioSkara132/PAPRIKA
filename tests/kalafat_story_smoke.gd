extends Node

## The way to Kalafat and the meeting on the square (KalafatWorld's story):
## from Phoenix after the war news, boarding the Lasta flies to Kalafat; the
## landing plays once (Sergeant Dragan meets Olgra), Dragan takes Olgra and
## Malko to the square, and Pero the newspaper seller stops shouting while
## Olgra passes him; walking onto the square plays Bojko's meeting with the
## user's lines in order and Malko's duel with Bojko starts; a save from
## during the duel loads before the meeting, which plays again. The duel itself
## is tested in kalafat_duel_smoke. Run headless with --fixed-fps 60 and
## XDG_DATA_HOME set to a test directory.

const Summit := preload("res://tests/ky_summit_smoke.gd")
const Confrontation := preload("res://tests/phoenix_confrontation_smoke.gd")

## The arrival's spoken lines, after the two narration lines.
const ARRIVAL := [
	["Sergeant Dragan", "Madam President. Commander Bojko is waiting for you on the square. You and Malko, he said."],
	["Olgra", "They're coming with me."],
	["Sergeant Dragan", "...Then they walk behind."],
]
## The square scene's spoken lines, after its narration line.
const SQUARE := [
	["Bojko", "Here they are. The ones who took our Protector's life. No wonder you travel together now."],
	["Malko", "What are you doing, Bojko? The Republic fleet could be here any day."],
	["Bojko", "Quiet, traitor. You're the worst of them. I want to protect Breecia too, but I won't let the ones who ended Gregorio take it over."],
	["Donat", "(Quietly, to you.) Six behind him. And those are only the ones we can see."],
	["Opto", "(Quietly.) Half the people here believe the newspaper."],
	["Olgra", "We can hold elections after the war, Bojko. Not now."],
	["Bojko", "Then I'm offering you something simple: my fighter against yours. If I win, Breecia is under my command, and every one of you will be judged a criminal and imprisoned after the battle. If you win, the navy is yours."],
	["Malko", "I'll do it."],
	["Bojko", "Gladly. We'll hold your trial now."],
]

## Each of Bojko's hackers by picture: name and first line.
const HACKER_FIRST := {
	"hacker_valach": ["Valach", "You again. Last time you had the storm on your side."],
	"hacker_hutsul": ["Hutsul", "My axe still comes back to my hand. Remember that."],
	"hacker_kapa": ["Kapa", "Three knives. Your friend Donat only ever saw two of them coming."],
	"hacker_ie": ["Ie", "Tell Donat I still owe him for the teachers' floor."],
	"hacker_csikos": ["Csikós", "Don't laugh. I've practised with the whip since the storm."],
	"hacker_sukman": ["Sukman", "I sang the anthem while Donat fought us. He didn't like it."],
}

var game: Node
var world: KalafatWorld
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
	set_war_news_flags()
	# The IceVanillas' battle on the way is tested in icevanillas_smoke.
	GameState.defeated_persistent_enemies.append("phoenix_" + PhoenixCouncil.ICEVANILLAS_FLAG)
	GameState.remember_player_position(Vector2.ZERO)
	game._on_story_travel_requested("phoenix")
	await _frames(6)
	await _end_scenes()
	if not await _departure():
		_finish()
		return
	await _arrival()
	await _walk_to_square()
	await _reload_after_arrival()
	await _square()
	await _reload_during_duel()
	_finish()

## The story flags of a save from after Phoenix's war news (PhoenixCouncil.news_scene).
static func set_war_news_flags() -> void:
	Confrontation.set_story_flags()
	for flag: String in [OptoFighter.TRAINED_FLAG, GameState.PHOENIX_TRAINING_REWARD_FLAG, "skrapa_arrived", "skrapa_flown"]:
		if not GameState.defeated_persistent_enemies.has(flag):
			GameState.defeated_persistent_enemies.append(flag)
	for flag: String in ["jailed", "cell_open", "shack_inside", "donat_at_shack", "mc_out"] + Summit.STORM_FLAGS \
			+ [KyDormsNight.BOJKO_MET, KyDormsNight.BOJKO_FLED, KyDormsNight.OLGRA_DONE] \
			+ ["summit_stair", "summit_kud", "summit_won", "summit_done", "council_morning", "council_done", "war_news"]:
		if not GameState.defeated_persistent_enemies.has("phoenix_" + flag):
			GameState.defeated_persistent_enemies.append("phoenix_" + flag)
	# Olgra's floor in the storm: its guards are down, as in a save that played it.
	for i in KyDormsNight.GUARDS.size():
		if not GameState.defeated_persistent_enemies.has("phoenix_storm_dorms_guard_%d_down" % i):
			GameState.defeated_persistent_enemies.append("phoenix_storm_dorms_guard_%d_down" % i)

func _departure() -> bool:
	var phoenix := game.world as PhoenixWorld
	_check(phoenix != null and phoenix.has_flag("war_news"), "the game starts in Phoenix after the war news")
	if phoenix == null:
		return false
	_check(phoenix.story_status_text().contains("Board the Lasta"), "Phoenix's status says to board the Lasta: %s" % phoenix.story_status_text())
	phoenix.move_player(phoenix._walkable(phoenix.marker("lasta_door")))
	await _frames(2)
	phoenix._on_spot("lasta_door")
	await _frames(1)
	_check(ui.scene_playing() and String(ui._scene_lines[0]["text"]).contains("lifts off from Phoenix for Kalafat"), "boarding the Lasta plays the departure")
	ui._end_scene(Callable())
	await _frames(8)
	world = game.world as KalafatWorld
	_check(world != null and GameState.current_planet == "kalafat", "and the Lasta flies to Kalafat")
	return world != null

func _arrival() -> void:
	await _frames(2)
	_check(ui.scene_playing(), "the landing scene plays on the first visit")
	var spoken := ui._scene_lines.filter(func(line: Dictionary) -> bool: return line["speaker"] != "")
	var said := spoken.map(func(line: Dictionary) -> Array: return [line["speaker"], line["text"]])
	_check(said == ARRIVAL, "Dragan and Olgra say the arrival lines in order")
	_check(spoken.size() > 0 and spoken[0]["focus"] == world.people["sentry_adm_front_w"], "the focus is on Sergeant Dragan when he speaks")
	var dragan: Node2D = world.people["sentry_adm_front_w"]
	_check(dragan.global_position.distance_to(world.marker("kl_dragan")) < 1.0 and world.olgra.global_position.distance_to(world.marker("party_olgra")) < 1.0
		and world.malko.global_position.distance_to(world.marker("party_malko")) < 1.0, "Dragan waits at the landing with Olgra and Malko beside the party")
	_check(world.party.companions.size() == 2, "the party is the MC with Donat and Opto")
	_check(world.controlled_actor().global_position.distance_to(world.marker("party_landing")) < 12.0, "the MC stands at the landing")
	await _end_scenes()
	_check(world.has_flag("arrived") and _saved("kalafat_arrived"), "\"kalafat_arrived\" is set and saved")
	_check(world.walking(), "Dragan, Olgra and Malko walk off to the square")

func _walk_to_square() -> void:
	var near_seller := false
	var shouted_near := false
	var olgra_start := world.olgra.global_position
	for i in 3600:
		if world.seller_quiet:
			near_seller = true
			var labels := world.seller.get_children().filter(func(child: Node) -> bool: return child is Label and not child.is_queued_for_deletion())
			if not labels.is_empty():
				shouted_near = true
		if not world.walking():
			break
		await get_tree().process_frame
	_check(not world.walking(), "the walk to the square ends")
	_check(near_seller and not shouted_near, "Pero stays quiet while Olgra passes him")
	world._shout_left = 0.0
	await _frames(2)
	_check(not world.seller_quiet and world.last_shout == world.HEADLINE, "and shouts the headline again once she has gone by")
	_check(world.olgra.global_position.distance_to(world.marker("sq_olgra")) < 1.0 and world.malko.global_position.distance_to(world.marker("sq_malko")) < 1.0
		and olgra_start.distance_to(world.olgra.global_position) > 200.0, "Olgra and Malko end up on the square in front of Bojko")
	_check((world.people["sentry_adm_front_w"] as Node2D).global_position.distance_to(world.marker("sentry_adm_front_w")) < 1.0, "Dragan goes back to his post at the Admiralty")
	_check(world.bojko.global_position.distance_to(world.marker("sq_bojko")) < 1.0 and world.hackers.size() == 6, "Bojko stands at the statue with six hackers")
	for i in world.hackers.size():
		_check(world.hackers[i].global_position.distance_to(world.marker("sq_h%d" % (i + 1))) < 1.0, "hacker %d stands behind Bojko" % (i + 1))
	_check(not ui.scene_playing() and not world.has_flag("square_met"), "the square scene waits for the party")
	await _hacker_talks()
	_check(world.story_status_text().contains("Bojko is waiting for Olgra"), "the status says Bojko is waiting")

## Each hacker says their first line under their own name with the focus on
## them, and the second talk gives the other line.
func _hacker_talks() -> void:
	for i in world.hackers.size():
		var hacker := world.hackers[i]
		var art: String = world.HACKERS[i]
		var expected: Array = HACKER_FIRST[art]
		hacker.interact(world.player)
		await _frames(2)
		var line: Dictionary = ui._scene_lines[0] if ui.scene_playing() and ui._scene_lines.size() == 1 else {}
		_check(not line.is_empty() and line["speaker"] == expected[0] and line["text"] == expected[1] and line["focus"] == hacker,
			"%s says their first line with the focus on them" % expected[0])
		await _end_scenes()
	world.hackers[0].interact(world.player)
	await _frames(2)
	_check(ui.scene_playing() and ui._scene_lines[0]["text"] == String(world.HACKER_TALK[world.HACKERS[0]]["lines"][1]), "talking to a hacker again gives the next line")
	await _end_scenes()

func _reload_after_arrival() -> void:
	world.capture_player_position()
	_check(GameState.save_game(false) and game._load_saved_game(), "save and load after the landing")
	await _frames(8)
	world = game.world as KalafatWorld
	_check(world != null and not ui.scene_playing() and not world.walking(), "the load does not play the landing again")
	_check(world.olgra.global_position.distance_to(world.marker("sq_olgra")) < 1.0 and world.malko.global_position.distance_to(world.marker("sq_malko")) < 1.0,
		"and Olgra and Malko are on the square")

func _square() -> void:
	var centre := world.marker("sq_olgra").lerp(world.marker("sq_malko"), 0.5)
	world.move_player(world._walkable(centre + Vector2(-220, 40)))
	await _frames(4)
	_check(not ui.scene_playing(), "nothing starts at the square's west edge")
	world.move_player(world._walkable(centre + Vector2(0, 90)))
	await _frames(3)
	_check(ui.scene_playing(), "walking up to Olgra and Malko starts the meeting")
	var spoken := ui._scene_lines.filter(func(line: Dictionary) -> bool: return line["speaker"] != "")
	var said := spoken.map(func(line: Dictionary) -> Array: return [line["speaker"], line["text"]])
	_check(said == SQUARE, "the meeting plays the user's lines in order")
	var focus_ok := true
	for line: Dictionary in spoken:
		var who := {"Bojko": world.bojko, "Malko": world.malko, "Olgra": world.olgra, "Donat": world.party_donat, "Opto": world.party_opto}
		focus_ok = focus_ok and line["focus"] == who[line["speaker"]]
	_check(focus_ok, "each line has the focus on its speaker")
	_check(world.player.global_position.distance_to(world.marker("sq_mc")) < 1.0 and world.party_donat.global_position.distance_to(world.marker("sq_donat")) < 1.0
		and world.party_opto.global_position.distance_to(world.marker("sq_opto")) < 1.0, "the MC, Donat and Opto stand behind Olgra and Malko")
	await _end_scenes()
	await _frames(2)
	_check(world.duel_running() and is_instance_valid(world.duel.malko) and is_instance_valid(world.duel.bojko), "Malko's duel with Bojko starts after Bojko's last line")
	_check(not world.has_flag("square_met") and not _saved("kalafat_square_met"), "nothing of the meeting is saved before the duel ends")
	world.hackers[0].interact(world.player)
	await _frames(2)
	_check(not ui.scene_playing(), "the hackers say nothing during the duel")

func _reload_during_duel() -> void:
	await _frames(120)
	world.capture_player_position()
	_check(GameState.save_game(false) and game._load_saved_game(), "save and load during the duel")
	await _frames(8)
	world = game.world as KalafatWorld
	_check(world != null and not world.has_flag("square_met") and world.duel == null, "the load is from before the meeting, with no duel")
	_check(world.malko.visible and world.malko.global_position.distance_to(world.marker("sq_malko")) < 1.0 and world.bojko.global_position.distance_to(world.marker("sq_bojko")) < 1.0,
		"Malko and Bojko stand in their places for the meeting")
	await _frames(4)
	var said := ui._scene_lines.filter(func(line: Dictionary) -> bool: return line["speaker"] != "").map(func(line: Dictionary) -> Array: return [line["speaker"], line["text"]])
	_check(ui.scene_playing() and said == SQUARE, "standing by Olgra and Malko plays the meeting again")
	await _end_scenes()

# ---------- helpers ----------

func _saved(key: String) -> bool:
	return FileAccess.get_file_as_string(GameState.SAVE_PATH).contains(key)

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
	print("kalafat story: %d checks, %d failures" % [checks, failures])
	get_tree().quit(1 if failures > 0 else 0)
