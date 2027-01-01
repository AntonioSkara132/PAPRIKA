extends Node

## Play both routes from the brig to the escort.
## Run with --fixed-fps 60 and XDG_DATA_HOME set to a test directory (rendered: screenshots).

const BRIG_FLAGS := [CruiserBrig.SURRENDER_FLAG, CruiserBrig.MC_TALK_FLAG, CruiserBrig.CELL_FLAG, CruiserBrig.OPTO_DONE_FLAG,
	CruiserBrig.DONAT_FLAG, CruiserBrig.DONE_FLAG]

var game: Node
var ui: GameUI
var world: DijkhavenWorld
var escape: CruiserEscape
var failures := 0
var checks := 0

func _ready() -> void:
	get_tree().create_timer(420.0).timeout.connect(func() -> void:
		print("FAIL: the test did not finish")
		_finish())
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
	load("res://tests/masnica_smoke.gd").set_flags()
	for id in [MasnicaGame.NIGHT_FLAG, MasnicaGame.DONE_FLAG, DijkhavenJobs.COIL_TAKEN_FLAG, DijkhavenJobs.COIL_INSTALLED_FLAG, DijkhavenJobs.BLOCKADE_FLAG]:
		_flag(id)
	for id in BRIG_FLAGS + [CruiserBrig.TOGETHER_FLAG]:
		_flag(id)
	GameState.max_health = 150
	GameState.restore_health()
	GameState.current_planet = "phoenix"
	GameState.current_area = "exterior"
	GameState.dijkhaven_position = [148, 1950]
	GameState.inventory["iron_armor"] = 1
	GameState.inventory["wood_armor"] = 1
	GameState.equipment["armor"] = "iron_armor"
	game._switch_world("phoenix", false, Vector2.ZERO, "dijkhaven")
	await _frames(8)
	_take_world()
	await _break_out()
	await _brig()
	await _deck()
	await _hall()
	await _sick_bay()
	await _raja()
	await _greblo()
	await _board()
	await _opto_joined()
	_banned_words()
	_finish()

func _flag(id: String) -> void:
	if not GameState.defeated_persistent_enemies.has(PhoenixWorld.FLAG_PREFIX + id):
		GameState.defeated_persistent_enemies.append(PhoenixWorld.FLAG_PREFIX + id)

func _take_world() -> void:
	world = game.world as DijkhavenWorld
	escape = world.escape

func _press_key() -> void:
	var event := InputEventKey.new()
	event.keycode = KEY_F
	event.physical_keycode = KEY_F
	event.pressed = true
	get_viewport().push_input(event)
	event.pressed = false
	get_viewport().push_input(event)

func _break_out() -> void:
	_check(world.area == "brig" and _said().has(CruiserEscape.KEY_IDEA[0]), "Donat gives Opto the idea")
	await _advance_all()
	_check(escape.key.visible, "Opto can shape a key")
	_check(world.only_walk_and_talk() and ui.equipment_label.text.contains("Anti-Hacker Handcuffs"), "cuffed: walking and talking only")
	_check(escape._cuffs[world.player].visible and escape._cuffs[world.party_donat].visible and escape._cuffs[world.party_opto].visible, "the cuffs show on all three")
	_check(world.player.glitch_meter_max() == 100.0, "the meter holds 100 before")
	_check(String(GameState.equipment["armor"]) == "" and not GameState.inventory.has("iron_armor") and not GameState.inventory.has("wood_armor"),
		"in the brig his armor is in the locker, the spare too")
	_check(GameState.cruiser_locker == {"worn": "iron_armor", "items": {"iron_armor": 1, "wood_armor": 1}}, "the locker keeps it %s" % [GameState.cruiser_locker])
	_check(not GameState.equip_item("wood_armor"), "it can't be put on from the pack")
	_press_key()
	_press_key()
	await _frames(3)
	_check(escape.key.teeth == 2 and not world.has_flag(CruiserEscape.CELL_FLAG), "key takes shape")
	await _shot("key")
	_press_key()
	await _wait_scene()
	_check(_said().has(CruiserEscape.BREAK_DONE[0]), "Opto opens his cuffs first")
	await _advance_all()
	await _wait_quiet()
	_check(world.has_flag(CruiserEscape.CELL_FLAG) and world.player.glitch_meter_max() == 100.0, "cell open without changing MC's glitch meter")
	_check(escape._cuffs[world.player].visible and escape._cuffs[world.party_donat].visible and not escape._cuffs[world.party_opto].visible, "only Opto is free")
	_check(world.controlled_actor() == world.party_opto and world._camera.get_parent() == world.party_opto, "Opto leads")
	var opto := world.party_opto
	await _frames(2)
	_check(opto.shapes != null and opto.shapes.armour_known(), "Opto knows Shield Armour from the cruiser on")
	_check(opto.glitch_evade() and opto.shapes.armour_on and opto.shapes.available == 60.0, "C puts the plates on; they take up 40 material")
	_check(opto.armor == 10, "the plates raise Opto's armor stat to 10")
	await _shot("armour")
	var before_phase := opto.health
	var plates_before := opto.shapes.plates
	Player.land_blow(opto, 25, world.player.global_position, true)
	_check(before_phase - opto.health == 25, "Phase Strike bypasses the plates and armor 10")
	_check(opto.shapes.armour_on and opto.shapes.plates == plates_before and opto.armor == 10,
		"Phase Strike passes through rather than damaging or removing the plates")
	opto.revive(opto.max_health)
	var hp := opto.health
	opto.take_damage(25)
	_check(opto.health == hp and opto.shapes.plates == 15.0, "the plates take the hit first")
	await _frames(60 * 5)
	_check(opto.shapes.plates > 15.0, "damaged plates grow back after a pause")
	var overflow := 60 - ceili(opto.shapes.plates)
	opto.take_damage(60)
	_check(hp - opto.health == GameData.armored_damage(overflow, 10), "armor 10 reduces the damage left over from the hit that breaks the plates")
	_check(opto.armor == OptoFighter.ARMOR_OPTO, "Opto returns to base armor after the plates break")
	_check(opto.health < hp and not opto.shapes.armour_on and opto.shapes.available == 60.0, "broken armour falls off; its 40 stays locked (%s, %s, %s)" % [opto.health, opto.shapes.armour_on, opto.shapes.available])
	await _frames(60 * 5)
	_check(opto.shapes.available == 100.0, "after a few seconds the material is free again (%s)" % opto.shapes.available)
	_check(opto.raise_shield() or opto.casting == "shield", "the big shield goes up")
	await _frames(40)
	_check(opto.shapes.available == 40.0, "the big shield takes up 60")
	opto.end_shield()
	opto.revive(opto.max_health)
	_check(world.only_walk_and_talk() and ui.equipment_label.text.contains("locker"), "his weapons are still in the locker")

func _brig() -> void:
	world.use_spot("cruiser_out")
	await _frames(2)
	_check(_said() == CruiserEscape.DOOR_GEAR, "collect gear before leaving")
	await _advance_all()
	await _wait_quiet()
	world.use_spot("cruiser_locker")
	await _frames(2)
	await _advance_all()
	await _wait_quiet()
	_check(world.has_flag(CruiserEscape.GEAR_FLAG) and not world.only_walk_and_talk() and ui.equipment_label.text.find("locker") < 0, "the weapons are back")
	_check(String(GameState.equipment["armor"]) == "iron_armor" and int(GameState.inventory.get("wood_armor", 0)) == 1 and GameState.cruiser_locker.is_empty(),
		"the armor is back on, the spare in the pack")
	_check(ui.equipment_label.text.contains("Iron Armor"), "the HUD shows the armor")
	var out := world.party_opto.global_position
	await _reload()
	_check(world.area == "brig" and world.party_opto.global_position.distance_to(out) < 10.0 and world.controlled_actor() == world.party_opto, "a reload keeps Opto in control")
	_check(world.brig._door.process_mode == Node.PROCESS_MODE_DISABLED, "cell door stays open")
	_check(world.party_donat.order == "follow" and world.party.player_order == "follow", "Donat and MC follow Opto")
	await _shot("brig_out")

func _deck() -> void:
	world.use_spot("cruiser_out")
	await _wait_scene()
	_check(world.area == "deck" and world.location_title() == "GREBLO'S CRUISER", "out on the deck")
	_check(_said().has(CruiserEscape.DECK_LINES[0]) and not _said().has(CruiserEscape.OPTO_MEETS[1]), "the deck's lines; Opto is already with them")
	await _advance_all()
	await _wait_quiet()
	_check(world.has_flag(CruiserEscape.DECK_FLAG) and escape.swarm.visible and escape.brawl.visible, "the locusts crawl about; the hall's fight goes on")
	_check(not world.party_donat._gear.visible and world.party_opto._gear.visible, "the cuffed have no weapons")
	_check(not world.party_donat.fights and world.party_opto.fights, "the cuffed don't fight")
	await _frames(4)
	_check(escape.shade.visible and escape.shade._shown == ["passage"], "only the crew passage can be seen %s" % [escape.shade._shown])
	_check(CruiserEscape.RoomShade.rooms_at(Vector2(690, 248)) == ["bunks", "passage"], "in a doorway, the rooms on both sides")
	_check(CruiserEscape.RoomShade.rooms_at(Vector2(1000, 180)) == ["hall"], "the catwalk sees the hall")
	_check(world.party.handle_input(_select_action(1)) and world.party.controlled_actor() == world.party_opto and not world.party.select(0), "nobody to hand over to while they are cuffed")
	world.party.select(0)
	var hold := InputEventAction.new()
	hold.action = "order_hold"
	hold.pressed = true
	world._unhandled_input(hold)
	_check(world.party_donat.order == "hold" and world.party.player_order == "hold", "Q/R/T orders still reach the cuffed")
	world.party.give_order("follow")
	await _shot("deck")
	# The bunks.
	world.move_player(world._walkable(escape.at("bunks")))
	await _wait_scene()
	_check(world.jobs.fight == "cruiser_bunks" and world.jobs.foes.size() == 5, "the bunks: five locusts")
	_check(world.teams.entry_of(world.party_donat).is_empty() and not world.party_donat.is_in_group("party_target"), "the cuffed stay out of the fight")
	await _advance_all()
	_check(escape.shade._shown == ["bunks"], "in the bunks, only the bunks")
	var foe: Node2D = world.jobs.foes[0]
	world.party_donat.global_position = world._walkable(foe.global_position + Vector2(-14, 0))
	world.party.give_order("attack")
	world.player.global_position = world._walkable(foe.global_position + Vector2(14, 0))
	var before := 0
	for node in world.jobs.foes:
		before += (node as Enemy).health
	await _frames(90)
	var after := 0
	for node in world.jobs.foes:
		after += (node as Enemy).health if is_instance_valid(node) else 0
	_check(after == before, "the cuffed don't hit the locusts beside them (%d -> %d)" % [before, after])
	world.party.give_order("follow")
	_check(world.teams.entry_of(world.player).is_empty() and not world.player.is_in_group("party_target"), "MC cannot be targeted")
	var opto := world.party_opto
	opto.global_position = escape.deck(Vector2(678,188))
	opto.facing = Vector2.RIGHT
	foe.global_position = opto.global_position + Vector2(38,0)
	var hp: int = foe.health
	_press_key()
	await _frames(2)
	_check(opto.shapes.held == ["hammer"] and opto.shapes.available == 50.0, "F takes the Hammer out; it takes up 50")
	opto._cooldown = 0.0
	opto._strike(null)
	_check(foe.health < hp, "his attack swings the Hammer the way he faces")
	_press_key()
	await _frames(2)
	_check(opto.shapes.held.is_empty() and opto.shapes.available == 100.0, "F again puts it away")
	_check(not opto.shapes.cast("hand", Vector2.RIGHT), "Hand is not learned yet")
	await _shot("bunks_fight")
	_check_bubble_material(opto)
	await _kill_foes()
	await _wait_scene()
	await _advance_all()
	await _wait_quiet()
	_check(world.has_flag(CruiserEscape.BUNKS_FLAG) and world.jobs.fight == "", "the bunks are clear")

func _check_bubble_material(opto: OptoFighter) -> void:
	var shapes := opto.shapes
	opto.end_shield()
	opto.cancel_cast()
	opto.shield_cooldown = 0.0
	_check(opto.glitch_evade() and shapes.toggle_held("hammer") and shapes.available == 10.0,
		"Opto can still wear the plates and hold the Hammer")
	_check(not opto.raise_shield() and opto.shield_cooldown == 0.0 and shapes.held.has("hammer"),
		"the bubble needs the Hammer put away; a failed cast costs no cooldown")
	var health := opto.health
	opto.health = 1
	# The story AI uses this step when the player is in another body.
	opto._ai_powers()
	opto.health = health
	_check(opto.casting == "shield" and shapes.held.is_empty() and not shapes.armour_on and opto.armor == OptoFighter.ARMOR_OPTO,
		"Opto on his own trades the Hammer and plates for the bubble")
	_check(shapes.available == 40.0 and not shapes.toggle_held("hammer") and not shapes.toggle_held("hand"),
		"the bubble reserves material even during its warning")
	opto._finish_cast()
	_check(opto.shield_up() and shapes.available == 40.0 and not shapes.toggle_held("hammer") and not shapes.toggle_held("hand"),
		"neither weapon fits while the bubble is up")
	opto.end_shield()
	_check(shapes.available == 100.0 and shapes.toggle_held("hammer"), "the weapon fits again once the bubble is gone")
	shapes.toggle_held("hammer")

func _hall() -> void:
	world.move_player(world._walkable(escape.at("catwalk")))
	await _frames(10)
	_check(not ui.scene_playing(), "the catwalk's near end is quiet")
	world.move_player(world._walkable(escape.at("catwalk") + Vector2(200, 0)))
	await _wait_scene()
	_check(_said() == CruiserEscape.HALL_LINES, "the hall from the catwalk")
	_check(_said().has(["Hank", "Lady, you said the Lastans were in your brig. You didn't say the brig came with a navy!"]), "Hank lets slip that Sevina told them")
	for who in ["BugBeard", "Hank", "Žeravica", "Raja", "Sevina", "Miško", "Samurai", "Shieldmaiden", "Warden"]:
		_check(escape.brawl.figure(who) != null, "%s fights in the hall" % who)
	for i in 4:
		ui.advance_scene()
		await _frames(20)
	await _shot("hall")
	await _advance_all()
	await _wait_quiet()
	await _frames(150)
	_check(world.has_flag(CruiserEscape.HALL_FLAG) and escape.brawl.figure("Raja") == null and escape.brawl.figure("Sevina") != null, "Raja has gone after them; the others fight on")

	var edge := escape.deck(Vector2(1130,188))
	world.move_player(edge)
	await _frames(3)
	_check(world.party_opto.test_move(Transform2D(0.0,edge),Vector2(50,0)), "missing grating stops Opto")
	await _shot("gap")
	var use := InputEventAction.new()
	use.action = "interact"
	use.pressed = true
	world.player._unhandled_input(use)
	await _frames(5)
	_check(escape.bridge.built and not world.party_opto.test_move(Transform2D(0.0,edge),Vector2(50,0)), "E builds a walkable platform")
	await _shot("platform")
	await _reload()
	_check(escape.bridge.built and world.party_opto.controlled, "platform and Opto persist")

func _sick_bay() -> void:
	world.move_player(world._walkable(escape.at("sick")))
	await _wait_scene()
	_check(_said() == CruiserEscape.SICK_LINES and escape._veki_bed.visible, "Veki in the sick bay")
	await _advance_all()
	await _wait_quiet()
	var back := escape.deck(CruiserEscape.SICK_BACK_DOOR.get_center()) + Vector2(0, -22)
	_check(world.party_opto.test_move(Transform2D(0.0, back), Vector2(0, 40)), "the back door is shut without her")
	await _shot("sick_bay")
	world.use_spot("cruiser_veki")
	await _frames(2)
	await _advance_all()
	await _wait_quiet()
	_check(world.has_flag(CruiserEscape.VEKI_FLAG) and escape._veki_carried.visible and not escape._veki_bed.visible, "Donat carries Veki")
	_check(not world.party_opto.test_move(Transform2D(0.0, back), Vector2(0, 40)), "the back door opens")
	world.move_player(world._walkable(escape.at("forward")))
	await _wait_scene()
	_check(world.jobs.fight == "cruiser_forward" and world.jobs.foes.size() == 7, "the forward passage: seven locusts")
	await _advance_all()
	await _kill_foes()
	await _wait_scene()
	await _advance_all()
	await _wait_quiet()
	_check(world.has_flag(CruiserEscape.FORWARD_FLAG), "the forward passage is clear")

func _raja() -> void:
	world.move_player(world._walkable(escape.at("galley")))
	await _wait_scene()
	_check(_said() == CruiserEscape.RAJA_LINES and escape._human_raja.visible, "Raja in the galley, eating ducks")
	await _to_line(6)
	await _frames(40)
	await _shot("raja_tiger_change")
	await _advance_all()
	await _frames(4)
	var raja := escape.raja
	_check(world.jobs.fight == "cruiser_raja" and is_instance_valid(raja) and raja.max_health == 1000, "the tiger man: a fight")
	var hangar := escape.deck(CruiserEscape.HANGAR_DOOR.get_center()) + Vector2(-26, 0)
	_check(world.party_opto.test_move(Transform2D(0.0, hangar), Vector2(40, 0)), "the hangar door is shut while he fights")
	var seen := {}
	var opto := world.party_opto
	_check(world.has_flag(CruiserEscape.CAGE_FLAG) and not opto.shapes.knows("cage") and not opto.shapes.cast("cage", Vector2.RIGHT), "no Shield Cage, even with its flag")
	opto.global_position = escape.deck(Vector2(1470, 504))
	raja.global_position = opto.global_position + Vector2(56,0)
	var health := opto.health
	for i in 600:
		await _frames(1)
		if raja.attack != "":
			seen[raja.attack] = true
		if opto.health < health and not seen.is_empty():
			break
	_check(not seen.is_empty(), "his moves are shown first: %s" % [seen.keys()])
	_check(opto.health < health, "and they hurt (%d of %d)" % [opto.health, health])
	await _shot("raja_fight")
	world.party_opto.take_damage(9999)
	await _wait_scene()
	_check(_said() == CruiserEscape.RAJA_LOST, "knocked down: Raja wants more")
	await _advance_all()
	await _frames(4)
	_check(world.jobs.fight == "cruiser_raja" and is_instance_valid(escape.raja) and escape.raja != raja and opto.health == opto.max_health, "the fight starts again")
	raja = escape.raja
	_braced(opto, raja)
	raja.take_damage(700)
	await _wait_scene()
	_check(raja.health == 500 and _said() == CruiserEscape.SPRINKLER_LINES, "at half his health: the sprinklers")
	await _to_line(2)
	await _frames(20)
	_check(escape.rain.visible and raja._sprite.texture.resource_path == RajaTiger.WET_ART, "water everywhere; Raja is soaked")
	await _shot("sprinklers")
	_check(not escape.galley_lights.visible, "the lights stay on while Raja is fighting")
	await _to_line(6)
	_check(escape.galley_lights.visible and escape.hangar_lights.visible and not world.has_flag(CruiserEscape.RAJA_FLAG), "blackout during Donat's warning in the galley")
	await _shot("blackout")
	await _advance_all()
	await _wait_quiet()
	_check(world.has_flag(CruiserEscape.RAJA_FLAG) and world.jobs.fight == "" and not world.party_opto.test_move(Transform2D(0.0, hangar), Vector2(40, 0)), "he has run; the hangar door is open")

## A shove moves an enemy once in PUSH_REST seconds; the blows between only hurt.
func _braced(opto: OptoFighter, enemy: Enemy) -> void:
	var way := enemy.global_position.direction_to(opto.global_position)
	var spots := [enemy.global_position]
	var health := enemy.health
	for wait: float in [0.0, 0.0, OptoFighter.Shapes.PUSH_REST + 0.1]:
		opto.shapes.step(wait)
		opto.shapes._hit(enemy, 18, way, 12.0)
		spots.append(enemy.global_position)
	_check(spots[1] != spots[0] and spots[2] == spots[1] and spots[3] != spots[2], "shoved, then braced, then shoved again %s" % [spots])
	_check(enemy.health < health, "a braced enemy still takes the damage")

func _greblo() -> void:
	var arrival := world.party_opto.max_health - 20
	world.party_opto.health = arrival
	await _reload()
	_check(world.party_opto.health == arrival, "saved damage after Raja")
	world.move_player(world._walkable(escape.at("hangar")))
	await _wait_scene()
	_check(_said() == CruiserEscape.GREBLO_LINES, "Greblo waits at the escort")
	await _to_line(2)
	_check(escape.hangar_lights.visible and escape._greblo_intro.visible and world.jobs.fight == "", "Greblo speaks in the dark before combat")
	await _to_line(7)
	_check(escape._greblo_copy.visible, "the light catches a second Greblo")
	await _shot("greblo_intro")
	await _advance_all()
	await _frames(4)
	var greblo := escape.greblo
	_check(world.jobs.fight == "cruiser_greblo" and is_instance_valid(greblo), "the Greblo fight")
	_check(world.party_opto.health == arrival, "no healing before Greblo (%d)" % world.party_opto.health)
	greblo.try_banish(world.party_opto)
	await _wait_scene()
	_check(_said() == CruiserEscape.GREBLO_LOST, "knocked down by Greblo")
	await _advance_all()
	await _frames(4)
	greblo = escape.greblo
	_check(world.jobs.fight == "cruiser_greblo" and is_instance_valid(greblo) and world.party_opto.health == arrival,
		"the retry starts with the health they came with (%d)" % world.party_opto.health)
	_check(greblo.dvornik_crossbow, "Greblo has Dvornik's crossbow")
	# Keep the observer alive through several minutes of forced attacks.
	world.party_opto.set_meta("elite_armor", true)
	world.party_opto.armor = 999
	var age := greblo.potion_age
	var seen_left := greblo._seen_left
	greblo._seen_left = 0.0
	greblo.potion_age = 0.0
	greblo._show()
	_check(greblo.modulate.a == 0.0 and greblo.is_in_group("unseen") and not greblo._label.visible, "Greblo starts completely invisible, including his label")
	greblo.potion_age = 4.5
	greblo._show()
	_check(is_equal_approx(greblo.modulate.a, 0.5) and not greblo.is_in_group("unseen"), "his invisibility decays and the party can see his outline")
	greblo.potion_age = 8.0
	greblo._show()
	_check(greblo.modulate.a == 1.0, "after eight seconds the potion has worn off")
	greblo._drink()
	greblo._show()
	_check(greblo.modulate.a == 0.0, "another drink makes him completely invisible again")
	greblo.take_damage(10)
	_check(greblo.modulate.a == 1.0, "a hit immediately reveals him")
	greblo.potion_age = age
	greblo._seen_left = seen_left
	greblo.cover_state = ""
	greblo._cover_again = 0.0
	greblo._cover_pending = true
	_check(greblo.cover_rects.size() == 8 and greblo.cover_points.size() >= 12, "the escort, cargo, cabinet and service screens give him cover")
	var stages: Array = []
	var jumped := false
	var hide_blocked := false
	for i in 1800:
		# Keep the observer alive while the real AI moves round the hangar.
		world.party_opto.health = world.party_opto.max_health
		var from := greblo.global_position
		var state := greblo.cover_state
		await _frames(1)
		if state in ["seek", "flank"] and state == greblo.cover_state and from.distance_to(greblo.global_position) > 2.0:
			jumped = true
		if greblo.cover_state != "" and not stages.has(greblo.cover_state):
			stages.append(greblo.cover_state)
			await _shot("greblo_cover_" + greblo.cover_state)
		if greblo.cover_state == "hide":
			hide_blocked = greblo.cover_blocks(world.party_opto.global_position, greblo.global_position)
		if greblo.cover_visits > 0 and greblo.cover_flanks > 0:
			break
	_check(greblo.cover_visits > 0 and greblo.cover_flanks > 0, "he reaches cover and moves round to attack (%s, visits %d, flanks %d, at %s goal %s)" % [stages, greblo.cover_visits, greblo.cover_flanks, greblo.global_position, greblo.cover_goal])
	_check(hide_blocked and not jumped, "cover blocks the view, and he walks there without teleporting")
	for local: Vector2 in [Vector2(1940, 520), Vector2(1840, 680), Vector2(1908, 760)]:
		world.move_player(world._walkable(escape.deck(local)))
		greblo.take_damage(10)
		var visits := greblo.cover_visits
		var flanks := greblo.cover_flanks
		for i in 1800:
			world.party_opto.health = world.party_opto.max_health
			await _frames(1)
			if greblo.cover_visits > visits and greblo.cover_flanks > flanks:
				break
		_check(greblo.cover_visits > visits and greblo.cover_flanks > flanks,
			"cover still works with the player at %s (state %s, at %s, goal %s)" % [local, greblo.cover_state, greblo.global_position, greblo.cover_goal])
	_check(is_instance_valid(greblo.replacement), "after a hit a double comes out of cover")
	_check(greblo.lights.clock > 0 and greblo.lights.figures.size() >= 6, "red beams sweep Greblo and the doubles")
	await _doubles()
	world.move_player(world._walkable(escape.at("hangar")))
	# Check the crossbow separately: cover movement must not delay a forced shot.
	greblo.cover_points.clear()
	greblo.cover_state = ""
	await _frames(180)
	greblo._shots_fired = 0
	var kinds: Array = []
	var shapes: Array = []
	for k in 3:
		GameState.restore_health()
		greblo._turn = 1
		greblo._power_cooldown = 0.0
		for i in 120:
			await _frames(1)
			if greblo._shot != "":
				break
		kinds.append(greblo._shot)
		match greblo._shot:
			"explode":
				shapes.append(greblo._rings.size())
			"volley":
				shapes.append(greblo._volley_lines.size())
			"curve":
				var bolts := get_tree().get_nodes_in_group("dvornik_turning_bolt")
				shapes.append((bolts[0] as Dvornik.TurningBolt).path.size() - 2 if not bolts.is_empty() else 0)
		if k == 1:
			await _shot("greblo_volley")
		await _frames(80)
	_check(kinds == ["explode", "volley", "curve"], "the improved crossbow's three bolts in turn %s" % [kinds])
	_check(shapes == [2, 7, 2], "two exploding bolts, seven in the volley, two bends %s" % [shapes])
	GameState.restore_health()
	await _frames(120)
	await _shot("greblo_fight")
	while greblo.health > 360:
		greblo.take_damage(40)
	_check(greblo.trick_used and not greblo.has_escaped and greblo.lights.keys.is_finite(), "at 40% he drops false keys")
	var keys := greblo.lights.keys
	greblo.take_damage(9999)
	await _wait_scene()
	_check(_said() == CruiserEscape.GREBLO_SURRENDER and not greblo.has_escaped, "a second hit cannot skip the surrender")
	await _frames(390)
	_check(ui.scene_playing() and not greblo.ambush_started and greblo._bait_time == 0.0, "the trap waits for the player to close the dialogue")
	await _advance_all()
	await _frames(20)
	await _shot("false_keys")
	world.move_player(world._walkable(keys))
	for i in 150:
		await _frames(1)
		if greblo.ambush_started:
			break
	_check(greblo.ambush_started and greblo.bait.broken and greblo._warn_left > 0.9 and greblo._lunge_left == 0, "approaching the keys folds the cutout and warns before the lunge")
	_check(not world.has_flag(CruiserEscape.GREBLO_FLAG) and escape.cuffed(world.party_donat), "false keys do not unlock cuffs")
	_check(greblo.global_position.distance_to(keys) > 24.0 and greblo._lunge_dir.length() > 0.9, "Greblo moved away from the decoy and aimed back at Opto (%s from %s)" % [greblo.global_position, keys])
	await _shot("ambush")
	await _frames(72)
	_check(greblo._lunge_left > 0 or greblo._lunge_hit.size() > 0, "the Banishing lunge follows the warning")
	for i in 40:
		if greblo.has_escaped:
			break
		greblo.take_damage(80)
		await _frames(2)
	await _wait_scene()
	_check(_said() == CruiserEscape.GREBLO_BEATEN, "he withdraws; the key ring stays behind")
	await _advance_all()
	await _wait_scene()
	_check(_said().has(CruiserEscape.KEYS_LINES[0]) and _said().has(CruiserEscape.KEYS_MC[1]), "the keys: Donat, then MC")
	await _advance_all()
	await _wait_quiet()
	_check(world.has_flag(CruiserEscape.GREBLO_FLAG) and not escape._cuffs[world.party_donat].visible and not escape._cuffs[world.party_opto].visible, "the cuffs are off")
	_check(world.party_donat._gear.visible and world.party_opto._gear.visible and world.party_opto.visible, "Donat has his sword; Opto is with them")
	_check(world.party_donat.fights and world.party_opto.fights, "out of the cuffs, they fight again")
	_check(world.party.select(1) and world.party.controlled_actor() == world.party_donat, "the player can hand over to Donat again")
	world.party.select(0)
	await _reload()
	_check(world.area == "deck" and not ui.scene_playing() and world.spots["cruiser_escort"].visible and escape._veki_carried.visible, "a reload in the hangar: the escort, Veki on Donat's shoulder")

func _doubles() -> void:
	var doubles := get_tree().get_nodes_in_group("greblo_double")
	_check(doubles.size() == 4, "two cardboard Greblos and two mechanical doubles")
	var sliders: Array[GrebloDouble] = []
	var shooter: GrebloDouble
	var fake: GrebloDouble
	for dummy: GrebloDouble in doubles:
		if not dummy.mechanical:
			sliders.append(dummy)
		elif dummy.armed:
			shooter = dummy
		else:
			fake = dummy
	if shooter == null or fake == null or sliders.size() != 2:
		_check(false, "both types of double are present")
		return
	world.move_player(world._walkable(escape.deck(Vector2(1900, 680))))
	var slider_from := sliders[0].global_position
	var shots := shooter.shots_fired
	var feints := fake.feints
	var real_warning := false
	var false_warning := false
	for i in 480:
		world.party_opto.health = world.party_opto.max_health
		await _frames(1)
		real_warning = real_warning or shooter._warning_left > 0.0
		false_warning = false_warning or fake._warning_left > 0.0
		if i == 120:
			await _shot("greblo_doubles")
	_check(sliders[0].global_position.distance_to(slider_from) > 2.0, "cardboard figures move on their rails")
	_check(real_warning and shooter.shots_fired > shots and false_warning and fake.feints > feints, "one mechanism shoots, the other only imitates its warning")
	# Both the cargo lanes and the eastern service route are open to the player.
	var loader := world.tiled_loader
	var service := loader.get_walk_path(escape.deck(Vector2(2016, 430)), escape.deck(Vector2(2016, 788)))
	_check(service.size() > 2 and loader.is_walkable_position(escape.deck(Vector2(2016, 666))), "the player can use the service route too")
	for dummy: GrebloDouble in doubles:
		var gold := GameState.gold
		var opto := world.party_opto
		opto.global_position = world._walkable(dummy.global_position + Vector2(0, 12))
		opto.shapes.impact_left = 0
		opto.shapes.cast("hand", opto.global_position.direction_to(dummy.global_position))
		_check(dummy.broken and dummy.health == 0 and not is_instance_valid(dummy._warning), "Shield Hand knocks a double down and cancels its shot")
		_check(GameState.gold == gold, "no reward for a cardboard or mechanical figure")

func _board() -> void:
	world.player.glitch_meter = world.player.glitch_meter_max()
	if GameState.knows_glitch_move("evade"):
		world.player.glitch_evade()
		_check(absf(world.player._evade_left - float(GameData.GLITCH.evade_seconds)) < 0.01, "Evade keeps its duration")
		await _frames(60)
	world.use_spot("cruiser_escort")
	await _frames(2)
	_check(_said() == CruiserEscape.BOARD_LINES, "boarding the escort")
	await _advance_all()
	await _wait_quiet()
	for i in 90:
		await _frames(1)
		if world.area == "escort":
			break
	_check(world.has_flag(CruiserEscape.ESCAPED_FLAG) and world.area == "escort", "escaped: aboard the escort")
	await _wait_scene()
	await _advance_all()
	await _wait_quiet()
	_check(not escape.swarm.visible and not escape.brawl.visible, "the ship's locusts and fight are over for them")

func _opto_joined() -> void:
	var flags := GameState.defeated_persistent_enemies
	for id in [CruiserEscape.HAMMER_FLAG, CruiserEscape.PLATFORM_FLAG, CruiserEscape.CAGE_FLAG, CruiserEscape.HAND_FLAG, CruiserEscape.GEAR_FLAG, CruiserEscape.CELL_FLAG, CruiserEscape.DECK_FLAG, CruiserEscape.BUNKS_FLAG,
			CruiserEscape.HALL_FLAG, CruiserEscape.VEKI_FLAG, CruiserEscape.FORWARD_FLAG, CruiserEscape.RAJA_FLAG, CruiserEscape.GREBLO_FLAG,
			CruiserEscape.ESCAPED_FLAG, CruiserBrig.TOGETHER_FLAG]:
		flags.erase(PhoenixWorld.FLAG_PREFIX + id)
	_flag(CruiserBrig.OPTO_JOINED_FLAG)
	_flag(CruiserBrig.BEST_FLAG)
	world.capture_player_position()
	GameState.dijkhaven_position = [148, 1950]
	GameState.save_game(false)
	_check(game._load_saved_game(), "the save loads")
	await _frames(8)
	_take_world()
	_check(world.area == "brig" and _said().has(CruiserEscape.OPTO_MEETS[1]) and world.party_opto.visible, "Opto returns to the brig")
	await _advance_all()
	await _reload()
	await _advance_all()
	_check(String(GameState.equipment["armor"]) == "" and String(GameState.cruiser_locker.get("worn", "")) == "iron_armor" and not GameState.inventory.has("iron_armor"),
		"a save in the cell keeps the armor in the locker")
	for i in 3:
		_press_key()
	await _wait_scene()
	await _advance_all()
	await _wait_quiet()
	for id in ["cruiser_locker", "cruiser_desk"]:
		world.use_spot(id)
		await _frames(2)
		await _advance_all()
		await _wait_quiet()
	world.use_spot("cruiser_out")
	await _wait_scene()
	_check(world.party_opto.controlled, "Opto leads them on deck")
	await _advance_all()
	await _wait_quiet()
	_check(world.party_opto.visible and not escape._cuffs[world.party_opto].visible and world.party_opto._gear.visible, "uncuffed, with his shield")
	await _shot("opto_meets")
	for id in [CruiserEscape.HAMMER_FLAG, CruiserEscape.CAGE_FLAG, CruiserEscape.PLATFORM_FLAG, CruiserEscape.BUNKS_FLAG, CruiserEscape.HALL_FLAG, CruiserEscape.VEKI_FLAG, CruiserEscape.FORWARD_FLAG, CruiserEscape.RAJA_FLAG]:
		world.set_flag(id)
	escape.sync()
	world.move_player(world._walkable(escape.at("hangar")))
	await _wait_scene()
	_check(_said().has(CruiserEscape.GREBLO_OPTO[1]), "Greblo knows what Opto did")
	await _advance_all()
	await _frames(4)
	_check(not world.teams.entry_of(world.party_opto).is_empty(), "Opto fights Greblo")
	var greblo := escape.greblo
	greblo.take_damage(9999)
	await _wait_scene()
	_check(_said() == CruiserEscape.GREBLO_SURRENDER, "even a heavy hit with Opto present triggers the surrender")
	await _advance_all()
	for i in 40:
		if greblo.has_escaped:
			break
		greblo.take_damage(80)
		await _frames(2)
	await _wait_scene()
	await _advance_all()
	await _wait_scene()
	_check(_said().has(CruiserEscape.OPTO_STAYS[1]) and _said().has(CruiserEscape.KEYS_MC[1]), "Opto stays: go without me")
	await _advance_all()
	await _wait_quiet()
	_check(world.has_flag(CruiserEscape.OPTO_LEFT_FLAG) and not world.party_opto.visible, "he has gone back into the ship")
	await _reload()
	_check(not world.party_opto.visible and world.spots["cruiser_escort"].visible, "a reload keeps him gone")

# ---------- helpers ----------

func _select_action(index: int) -> InputEvent:
	var event := InputEventAction.new()
	event.action = TravelParty.SELECT_ACTIONS[index]
	event.pressed = true
	return event

func _kill_foes() -> void:
	for foe in world.jobs.foes.duplicate():
		if is_instance_valid(foe):
			foe.take_damage(9999)
	await _frames(10)

func _said() -> Array:
	return ui._scene_lines.map(func(line: Dictionary) -> Array: return [line["speaker"], line["text"]])

func _to_line(index: int) -> void:
	for i in 40:
		if not ui.scene_playing() or ui._scene_index >= index:
			return
		ui.advance_scene()
		await _frames(1)

func _to_choice() -> void:
	for i in 60:
		if not ui.scene_playing() or ui.scene_lines_left() == 0:
			return
		ui.advance_scene()
		await _frames(1)

func _advance_all() -> void:
	await _to_choice()
	if ui.scene_playing() and _labels().size() == 1 and _labels()[0].begins_with("Close"):
		ui.advance_scene()
	await _frames(2)

func _labels() -> Array:
	var out: Array = []
	for button in ui.scene_buttons.get_children():
		if not button.is_queued_for_deletion():
			out.append(String((button as Button).text))
	return out

func _wait_scene() -> void:
	for i in 180:
		await _frames(1)
		if ui.scene_playing():
			return

func _wait_quiet() -> void:
	for i in 180:
		await _frames(1)
		if not ui.scene_playing() and not escape._busy:
			return

func _reload() -> void:
	world._save()
	_check(game._load_saved_game(), "the save loads")
	await _frames(8)
	_take_world()

func _shot(name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OS.get_environment("XDG_DATA_HOME") + "/%s.png" % name)

func _banned_words() -> void:
	var found: Array = []
	for path in ["res://scripts/world/cruiser_escape.gd", "res://scripts/actors/raja_tiger.gd"]:
		var text := FileAccess.get_file_as_string(path).to_lower()
		for word in ["killers", "execute", "execution"]:
			if text.contains(word):
				found.append("%s in %s" % [word, path])
	_check(found.is_empty(), "no banned words %s" % [found])

func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame

func _check(ok: bool, what: String) -> void:
	if what.is_empty():
		return
	checks += 1
	if not ok:
		failures += 1
		print("FAIL: " + what)

func _finish() -> void:
	print("cruiser_escape_smoke: %d checks, %d failures" % [checks, failures])
	get_tree().quit(1 if failures > 0 else 0)
