class_name PhoenixFleetHome
extends Node

## Phoenix after Kalafat: the fleet comes home and meets Sevina's Second Fleet.
## It starts once Bojko has yielded on Kalafat (KalafatWorld's
## "fleet_launched") and the Lasta has flown back (LastaFlightWorld with
## `home` on). Each step is a flag with PhoenixWorld.FLAG_PREFIX:
##  - (none yet): the Lasta has landed. The scene at the spaceport plays at
##    once, with no walking (arrival_scene): the harbour full of ships,
##    Zuckrov's plan over the map, Bojko taking the flagship, Olgra going
##    with him, Malko with the boarders, Olgra's order to the MC and Donat.
##  - "fleet_home": set and saved when that scene ends. The fleet battle
##    (FleetBattle) opens straight away, with Sevina's and Olgra's words on
##    the radio as its first lines. A load with this flag and no win opens the
##    battle again, so a lost battle (which loads the last save, through
##    GameState.player_defeated and Main._on_player_defeated) starts again
##    from just before it.
##  - "fleet_battle_won": set and saved when the Republic flagship sinks.
##    What happens to Sevina is not written yet, and neither is the next part.
## With either flag the council's steps are over (PhoenixCouncil): the morning,
## the council and the war news never play again, and the Lasta's door no
## longer flies to Kalafat.

const HOME_FLAG := "fleet_home"
const WON_FLAG := "fleet_battle_won"
## The Kalafat flag that starts this part.
const KALAFAT_LAUNCHED := KalafatWorld.FLAG_PREFIX + KalafatWorld.FLEET_LAUNCHED
## Who stands at the spaceport for the scene: id -> [name, sprite, offset from
## the "party_pad" marker, where the MC stands].
const FIGURES := {
	"zuckrov": ["Zuckrov", "res://assets/art/phoenix/council_zuckrov.png", Vector2(46, -12)],
	"bojko": ["Bojko", "res://assets/art/kalafat/people/bojko_kizaru.png", Vector2(78, 2)],
	"olgra": ["Olgra", "res://assets/art/phoenix/olgra.png", Vector2(50, 20)],
	"malko": ["Malko", "res://assets/art/phoenix/malko.png", Vector2(84, 26)],
	"donat": ["Donat", "res://assets/art/smokva/donat.png", Vector2(-24, 12)],
}
## The scene at the spaceport, approved by the user.
const ARRIVAL_LINES := [
	["", "The harbour of Phoenix is full: ships from every yard and station, moored three deep, crews running between them."],
	["Zuckrov", "(Over the map.) Every yard answered. With Kalafat's ships, it's all the navy Breecia has. Sevina will come the old way, past the moons, straight at Phoenix. She doesn't think we'll fight."],
	["Zuckrov", "Flagship in the centre, cruisers on the wings, escorts in front. The Lasta takes a battleship's place on the left."],
	["Bojko", "The flagship is mine. My crew, my guns. I'll take her in."],
	["Olgra", "Then I'm on her with you."],
	["Bojko", "Suit yourself, Madam President."],
	["Malko", "(His arm bound.) I can't hold a lance today. I can hold a hook. Put me with the boarders."],
	["Olgra", "(To you.) Sink her flagship and the rest will turn back. The Republic's fleets don't fight on without their Istrator."],
	["Donat", "We sank Martin's. We can sink hers."],
]
## The radio as the battle opens (approved), then Veki's word on the order keys
## from the battle's own opening lines.
const RADIO_START := [
	["Sevina", "Breecia. I hear your Protector is dead. My condolences. Hand over your hackers and the children, and Phoenix keeps its roofs."],
	["Olgra", "This is Olgra, President of Breecia. Come and take them."],
	["Sevina", "A KinderYouth girl for President. Gregorio would laugh. Open fire."],
	["Veki", "That's a lot of ships. Keys 1, 2 and 3 tell our fleet what to do."],
]
## Radio lines during the battle, by FleetBattle event, in place of the
## battle's defaults for those events.
const RADIO_EVENTS := {
	"flagship_half_0": [["Admiral", "The flagship is hit hard. Cover us!"], ["Bojko", "She's holding. Gregorio built her to hold."],
		["Veki", "Press 3 and everyone pulls back round it."]],
	"flagship_half_1": [["Donat", "Their flagship is burning. Keep at it!"], ["Sevina", "Close up round the flagship! Every escort to me!"]],
	"big_down_0": [["Admiral", "We've lost a ship. Close the gap!"], ["Olgra", "Hold the line. Phoenix is right behind us."]],
	"big_down_1": [["Veki", "One of their big ones is going down!"], ["Bojko", "That's one. Who's next?"]],
}
## Who speaks for which fleet on the radio (FleetBattle.speaker_sides).
const SIDES := {"Admiral": FleetBattle.BREECIA, "Bojko": FleetBattle.BREECIA, "Olgra": FleetBattle.BREECIA,
	"Republic": FleetBattle.REPUBLIC, "Sevina": FleetBattle.REPUBLIC}
## The names over the two flagships in the battle.
const FLAGSHIP_NAMES := ["BOJKO AND OLGRA", "SEVINA'S FLAG"]

var world: PhoenixWorld
var figures: Dictionary = {}
var _scene_on := false

func _init(owner_world: PhoenixWorld = null) -> void:
	world = owner_world

func _ready() -> void:
	for id: String in FIGURES:
		var row: Array = FIGURES[id]
		var person := Node2D.new()
		person.name = "FleetHome_" + id
		var sprite := Sprite2D.new()
		sprite.texture = load(String(row[1])) as Texture2D
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sprite.centered = false
		sprite.position = Vector2(-sprite.texture.get_width() * 0.5, -sprite.texture.get_height() + 2)
		person.add_child(sprite)
		person.visible = false
		world.actors_root.add_child(person)
		figures[id] = person

# ---------- the state ----------

## True once Bojko has sent the fleet to Phoenix from Kalafat.
func started() -> bool:
	return GameState.defeated_persistent_enemies.has(KALAFAT_LAUNCHED)

## From the fleet's return until the battle is won.
func active() -> bool:
	return started() and not world.has_flag(WON_FLAG)

func scene_on() -> bool:
	return _scene_on

func status() -> String:
	if world.has_flag(WON_FLAG):
		return "Sevina's flagship is crippled. The Lasta and Bojko's warship are hooking her: board her and take Sevina."
	if world.has_flag(HOME_FLAG):
		return "Sevina's fleet has come to Phoenix. Sink her flagship; the Lasta sails on the left of Breecia's line."
	return "The fleet is back in Phoenix's harbour, and Sevina's fleet is coming."

## Who a speaker's line points the camera at while the scene plays, or null.
func focus(speaker: String) -> Node2D:
	if not _scene_on:
		return null
	if speaker == "Donat" and is_instance_valid(world.party_donat):
		return world.party_donat
	for id: String in FIGURES:
		if String(FIGURES[id][0]) == speaker and (figures[id] as Node2D).visible:
			return figures[id]
	return null

## The figures stand at the spaceport only while the scene plays (PhoenixWorld._sync_story).
func sync() -> void:
	for id: String in figures:
		(figures[id] as Node2D).visible = _scene_on and (id != "donat" or not is_instance_valid(world.party_donat))

## A load: no scene is left half played and no battle left open.
func stop() -> void:
	_scene_on = false
	if world.fleet_battle != null and is_instance_valid(world.fleet_battle):
		world.close_ship_battle()

## After a load or the landing: the scene if the fleet has only just come home,
## otherwise the battle again.
func resume() -> void:
	if not active() or _scene_on or world.ship_battle_open():
		return
	if world.has_flag(HOME_FLAG):
		open_battle()
	else:
		arrival_scene()

## The Lasta's door no longer flies anywhere: the fleet is home. True when used here.
func use_spot(id: String) -> bool:
	if id != "lasta_door" or not started():
		return false
	GameState.notify(status())
	return true

# ---------- the scene and the battle ----------

## Plays `pairs` ([speaker, text]) in the scene box and returns when it closes.
func _say(pairs: Array) -> void:
	var ui := world._ui()
	if ui == null:
		for pair: Array in pairs:
			GameState.notify(String(pair[1]))
		return
	# Each scene has its own end, so a scene cancelled by a load never resumes.
	var done := KalafatWorld.SceneDone.new()
	ui.play_scene(world._lines(pairs), done.fire)
	await done.fired

## The fleet's return: the scene at the spaceport, then the save, then the battle.
func arrival_scene() -> void:
	var ui := world._ui()
	if _scene_on or (ui != null and ui.scene_playing()):
		return
	_scene_on = true
	var pad := world.marker("party_pad")
	world.move_player(world._walkable(pad))
	for id: String in figures:
		var person := figures[id] as Node2D
		person.global_position = world._walkable(pad + (FIGURES[id][2] as Vector2))
		person.z_index = 100 + int(person.global_position.y)
	sync()
	world.screen_flash(Color.BLACK, 1.2, 0.4)
	await _say(ARRIVAL_LINES)
	_scene_on = false
	sync()
	world.set_flag(HOME_FLAG)
	world.capture_player_position()
	GameState.save_game(false)
	open_battle()

## The lines the battle plays: its defaults, with the opening radio and the
## story's own lines for some events.
## The battle's last radio lines: the flagship is crippled, not sunk.
const WON_RADIO := [
	["Republic", "Engines gone! Guns gone! All ships, close round the flagship!"],
	["Admiral", "She's dead in the water. Lasta, Bojko: hook her and take her!"],
]
## After the battle, before the boarding (PhoenixWorld's scene).
const HOOK_LINES := [
	["", "Sevina's flagship drifts out of the line with her engines dark and her guns silent. Her escorts scatter round her."],
	["Veki", "(On the radio.) She's dead in the water. Bojko's coming in on her other side. Hooks out!"],
	["Donat", "Swords, everyone. We're going aboard."],
]

func battle_lines() -> Dictionary:
	var lines: Dictionary = FleetBattle.DEFAULT_LINES.duplicate()
	lines["start"] = RADIO_START
	for event: String in RADIO_EVENTS:
		lines[event] = RADIO_EVENTS[event]
	lines["won"] = WON_RADIO
	return lines

func open_battle() -> FleetBattle:
	var battle := world.open_fleet_battle(battle_lines(), ["You", "Veki", "Donat"], _battle_finished)
	battle.speaker_sides = SIDES.duplicate()
	battle.flagship_names = FLAGSHIP_NAMES.duplicate()
	battle.won_banner = "THEIR FLAGSHIP IS CRIPPLED · HOOKS OUT"
	var ui := world._ui()
	if ui != null:
		ui.refresh_location()
	return battle

## Lost: the last save loads, the one made just before the battle, and the
## battle opens again. Won: the flag and a save.
func _battle_finished(result: String) -> void:
	if result != "won":
		if FileAccess.file_exists(GameState.SAVE_PATH):
			GameState.player_defeated.emit.call_deferred()
		else:
			open_battle.call_deferred()
		return
	world.set_flag(WON_FLAG)
	world._sync_story()
	world.capture_player_position()
	GameState.save_game(false)
	var ui := world._ui()
	if ui != null:
		ui.refresh_location()
	world._scene(world._lines(HOOK_LINES), board_flagship)

## The flagship is hooked: the flag, a save, and Main opens FlagshipWorld,
## which plays the breach and the hangar fight.
func board_flagship() -> void:
	world.set_flag(FlagshipWorld.HOOKED_FLAG)
	world.capture_player_position()
	GameState.save_game(false)
	world.flagship_requested.emit()
