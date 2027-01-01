extends Node

const IskraInvestigationData = preload("res://scripts/world/iskra_investigation_data.gd")

signal health_changed(current: int, maximum: int)
signal gold_changed(amount: int)
signal inventory_changed
signal equipment_changed
signal job_changed
signal squad_changed
signal notification_requested(message: String)
signal save_finished(success: bool)
signal military_changed
signal player_defeated

const SAVE_PATH := "user://paprika_save.json"
const SAVE_BACKUP_PATH := "user://paprika_save.backup.json"
const SAVE_SCHEMA := 27
const KALAFAT_SAVE_SCHEMA := 27
const SKRAPA_SAVE_SCHEMA := 26
const LEDOMAT_SAVE_SCHEMA := 25
const TRANSFER_SAVE_SCHEMA := 24
const ROCK77_SAVE_SCHEMA := 23
const PHOENIX_SAVE_SCHEMA := 22
const AMBAR_SAVE_SCHEMA := 21
const SKAMP_SAVE_SCHEMA := 20
const BAVARIN_SAVE_SCHEMA := 19
const SMOKVA_SAVE_SCHEMA := 18
const ROCK_SAVE_SCHEMA := 17
const OTPORNIK_SAVE_SCHEMA := 16
const ISKRA_SAVE_SCHEMA := 15
const SKOLJKA_SAVE_SCHEMA := 14
const EMBASSY_SAVE_SCHEMA := 13
const POMIDOR_SAVE_SCHEMA := 12
const ARTICHOKE_SAVE_SCHEMA := 11
const MILITARY_ROUND_SAVE_SCHEMA := 10
const STATION_SAVE_SCHEMA := 9
const CAMP_UNLOCK_SAVE_SCHEMA := 8
const PAPRIKA_LOCAL_RECRUIT_SCHEMA := 7
const BRUDET_TEAM_SAVE_SCHEMA := 6
const PAPRIKA_LAYOUT_SCHEMA := 5
const PLANET_SAVE_SCHEMA := 4
const SQUAD_SAVE_SCHEMA := 3
const PAPRIKA_OLD_SOUTH_Y := 352.0
const PAPRIKA_OLD_SOUTH_ROW := 22
const PAPRIKA_LAYOUT_SHIFT := 768.0
const PAPRIKA_FIELD_ROW_SHIFT := 48
const PLANETS := ["paprika", "brudet", "station", "artichoke", "pomidor", "chvarak", "engineeria", "skoljka", "iskra", "otpornik", "rock", "smokva", "bavarin", "skamp", "ambar", "phoenix", "rock77", "transfer_station", "ledomat", "skrapa", "kalafat"]
const SKRAPA_PLANETS := ["paprika", "brudet", "station", "artichoke", "pomidor", "chvarak", "engineeria", "skoljka", "iskra", "otpornik", "rock", "smokva", "bavarin", "skamp", "ambar", "phoenix", "rock77", "transfer_station", "ledomat", "skrapa"]
const LEDOMAT_PLANETS := ["paprika", "brudet", "station", "artichoke", "pomidor", "chvarak", "engineeria", "skoljka", "iskra", "otpornik", "rock", "smokva", "bavarin", "skamp", "ambar", "phoenix", "rock77", "transfer_station", "ledomat"]
const TRANSFER_PLANETS := ["paprika", "brudet", "station", "artichoke", "pomidor", "chvarak", "engineeria", "skoljka", "iskra", "otpornik", "rock", "smokva", "bavarin", "skamp", "ambar", "phoenix", "rock77", "transfer_station"]
const ROCK77_PLANETS := ["paprika", "brudet", "station", "artichoke", "pomidor", "chvarak", "engineeria", "skoljka", "iskra", "otpornik", "rock", "smokva", "bavarin", "skamp", "ambar", "phoenix", "rock77"]
const PHOENIX_PLANETS := ["paprika", "brudet", "station", "artichoke", "pomidor", "chvarak", "engineeria", "skoljka", "iskra", "otpornik", "rock", "smokva", "bavarin", "skamp", "ambar", "phoenix"]
const AMBAR_PLANETS := ["paprika", "brudet", "station", "artichoke", "pomidor", "chvarak", "engineeria", "skoljka", "iskra", "otpornik", "rock", "smokva", "bavarin", "skamp", "ambar"]
const SKAMP_PLANETS := ["paprika", "brudet", "station", "artichoke", "pomidor", "chvarak", "engineeria", "skoljka", "iskra", "otpornik", "rock", "smokva", "bavarin", "skamp"]
const BAVARIN_PLANETS := ["paprika", "brudet", "station", "artichoke", "pomidor", "chvarak", "engineeria", "skoljka", "iskra", "otpornik", "rock", "smokva", "bavarin"]
const SMOKVA_PLANETS := ["paprika", "brudet", "station", "artichoke", "pomidor", "chvarak", "engineeria", "skoljka", "iskra", "otpornik", "rock", "smokva"]
const ROCK_PLANETS := ["paprika", "brudet", "station", "artichoke", "pomidor", "chvarak", "engineeria", "skoljka", "iskra", "otpornik", "rock"]
const OTPORNIK_PLANETS := ["paprika", "brudet", "station", "artichoke", "pomidor", "chvarak", "engineeria", "skoljka", "iskra", "otpornik"]
const ISKRA_PLANETS := ["paprika", "brudet", "station", "artichoke", "pomidor", "chvarak", "engineeria", "skoljka", "iskra"]
const SKOLJKA_PLANETS := ["paprika", "brudet", "station", "artichoke", "pomidor", "chvarak", "engineeria", "skoljka"]
const EMBASSY_PLANETS := ["paprika", "brudet", "station", "artichoke", "pomidor", "chvarak", "engineeria"]
const POMIDOR_PLANETS := ["paprika", "brudet", "station", "artichoke", "pomidor"]
const ARTICHOKE_PLANETS := ["paprika", "brudet", "station", "artichoke"]
const STATION_PLANETS := ["paprika", "brudet", "station"]
const LEGACY_PLANETS := ["paprika", "brudet"]
const BRUDET_ARRIVAL := Vector2(1450, 706)
const MILITARY_ARRIVAL := Vector2(224, 384)
const MILITARY_BARRACKS_ARRIVAL := Vector2(256, 340)
const ARTICHOKE_ARRIVAL := Vector2(304, 134)
const POMIDOR_ARRIVAL := Vector2(976, 1102)
## Set on Artichoke when General Hickey promotes the player to Captain; it opens
## the flight to Pomidor.
const POMIDOR_UNLOCK_FLAG := "artichoke_captain"
const CHVARAK_ARRIVAL := Vector2(144, 262)
## The crash site in the Engineeria forest.
const ENGINEERIA_ARRIVAL := Vector2(232, 1002)
## Set on Pomidor when the player agrees to guard Iva Most's diplomats; it opens
## the flight to Chvarak.
const EMBASSY_FLAG := "pomidor_embassy_accepted"
## Set when the diplomatic ship goes down in Engineeria. Chvarak closes behind it,
## and Engineeria has no flight out yet.
const CRASH_FLAG := "embassy_crashed"
## The landing pad on Skoljka's surface dock, where the Rudnik ore ship ties up.
const SKOLJKA_ARRIVAL := Vector2(1120, 200)
const ISKRA_ARRIVAL := Vector2(3448, 824)
const ISKRA_UNLOCK_FLAG := "skoljka_aftermath"
## In front of Otpornik's passenger terminal. The Iskra Dock Officer's passes are the only way there.
const OTPORNIK_ARRIVAL := Vector2(2392, 1144)
const OTPORNIK_UNLOCK_FLAG := "iskra_investigation_otpornik_passes"
## R-7, the rock on the way to Breece where Davor asks the Lasta to stop. Only
## the Lasta flies there, so a save on the rock needs her.
const ROCK_ARRIVAL := Vector2(232, 472)
const ROCK_UNLOCK_FLAG := "otpornik_lasta_bought"
## Set on R-7 when Martin's men take Davor; he is no longer with the party.
const DAVOR_TAKEN_FLAG := "rock_davor_taken"
## Smokva, Krešo's bar on a rock in the Sea of Propuh. The Lasta flies there
## from R-7 or Otpornik; setting that course sets the flag, and from then on the
## Lasta does not go back to Otpornik.
const SMOKVA_ARRIVAL := Vector2(248, 408)
const SMOKVA_UNLOCK_FLAG := "smokva_course_set"
## Bavarin, the Republic base in the desert where Martin holds Davor. The Lasta
## flies there from Smokva once the Purple Parrots' ship is beaten.
const BAVARIN_ARRIVAL := Vector2(200, 824)
const BAVARIN_UNLOCK_FLAG := "smokva_ship_battle_won"
## Skamp, the independent fishing village where Opto lives. The Lasta flies
## there from Smokva once Davor is freed on Bavarin; she lands on the meadow
## west of the village.
const SKAMP_ARRIVAL := Vector2(204, 316)
const SKAMP_UNLOCK_FLAG := "bavarin_davor_freed"
## Pajser on Ambar, where Julius lives. The Lasta flies there from Smokva once
## Davor wears the Elite Armor after Dvornik; she lands on the western meadow.
const AMBAR_ARRIVAL := Vector2(148, 844)
const AMBAR_UNLOCK_FLAG := "smokva_davor_armored"
## Phoenix, the capital of Breecia. The Lasta lands there after the Bjelko
## flashback, when the MC has woken on the way; she lands at the spaceport.
const PHOENIX_ARRIVAL := Vector2(212, 1180)
const PHOENIX_UNLOCK_FLAG := "ambar_dream_done"
## Rock 77, a dead rock a few hours from Phoenix where Gregorio meets the
## Sokoli. Reached only by the story, after the dinner in Phoenix: the Lasta
## lands on the south-west pad.
const ROCK77_ARRIVAL := Vector2(252, 748)
const ROCK77_UNLOCK_FLAG := "phoenix_dinner_done"
const TRANSFER_ARRIVAL := Vector2(132, 508)
const TRANSFER_UNLOCK_FLAG := "phoenix_mission_briefed"
const LEDOMAT_ARRIVAL := Vector2(300, 214)
## Donat goes to Ledomat once the Phoenix part of the homecoming is over.
const LEDOMAT_UNLOCK_FLAG := "phoenix_veki_left"
## Veki goes to Skrapa, the old KinderYouth school, once the MC is jailed under the arena.
const SKRAPA_ARRIVAL := Vector2(780, 646)
const SKRAPA_UNLOCK_FLAG := "phoenix_jailed"
const KALAFAT_ARRIVAL := Vector2(60, 180)
## Set when the MC merges with the Voice in the Dark on R-7 and becomes a Brine.
const BRINE_FLAG := "brine_merged"
const BRINE_MAX_HEALTH_BONUS := 52
const BRINE_DAMAGE_SCALE := 1.5
## One flag per learned level of Glitching: "glitch_level_1", "glitch_level_2", ...
const GLITCH_FLAG_PREFIX := "glitch_level_"
## One flag per glitch move learned on its own: "glitch_move_repeat", ...
const GLITCH_MOVE_PREFIX := "glitch_move_"
const SKAMP_THANKS_FLAG := "skamp_thanks_health"
## Donat's Repeat drill on the flight from Skamp (SmokvaWorld.drill_flag("repeat")).
const REPEAT_DRILL_FLAG := "skamp_flight_repeat_done"
## Set when the MC finishes Davor's drills on the Lasta.
const DAVOR_DRILLS_FLAG := "davor_drills_done"
## Tvrdium armor sends this share of every melee hit back to the attacker.
const TVRDIUM_RETURN_SHARE := 0.25
## Set on Rudnik when Captain Bruno promises two seats on the ore ship. A save on
## Skoljka needs it, because the ore ship is the only way there.
const PASSAGE_FLAG := "rudnik_passage_earned"
const SQUAD_BOUT_MAX_HEALTH := 24
## Max health after graduating from the training station.
const GRADUATED_MAX_HEALTH := 28
const MILITARY_STAGES := ["none", "depot", "barracks", "run", "spar", "squad", "range", "cannon", "trap", "sleep", "graduated"]
const MILITARY_DRILLS := ["run", "spar", "squad", "range", "cannon", "trap"]
const MILITARY_TRAINING_WEAPONS := ["training_club", "training_bow"]
const MILITARY_CANNON_TARGETS := ["cannon_target_0", "cannon_target_1", "cannon_target_2"]
const MILITARY_CANNON_PHASES := ["empty", "carried", "loaded"]
const MILITARY_TRAP_STEPS := ["trap_0", "trap_1", "trap_2"]
const MILITARY_TRAP_ITEM := "practice_mine"
const CAMP_JOB := "bandit_camp"
const CAMP_IDS := ["camp_bandit_0", "camp_bandit_1", "camp_bandit_2"]
const ROAD_JOB := "road_cleanup"
const ROAD_IDS := ["zombie_260", "zombie_262", "zombie_264"]
const BRUDET_SOLO_HACKER_JOB := "brudet_hacker_solo"
const BRUDET_SOLO_HACKER_ID := "brudet_solo_hacker_0"
const PAPRIKA_TEAM_IDS := {"road_cleanup": ROAD_IDS, "bandit_camp": CAMP_IDS}
const BRUDET_TEAM_IDS := {
	"brudet_monster_team": ["brudet_team_monster_0", "brudet_team_monster_1", "brudet_team_monster_2"],
	"brudet_bandit_team": ["brudet_team_bandit_0", "brudet_team_bandit_1", "brudet_team_bandit_2"],
	"brudet_hacker_team": ["brudet_team_hacker_0"],
}
const SQUAD_ORDERS := ["follow", "hold", "attack"]
const RECOVERY_SECONDS := 30.0
const BASIC_ARROW := "basic_arrow"
const ARROWS := [BASIC_ARROW, "bronze_arrow", "iron_arrow", "fire_arrow"]

var max_health: int = GameData.STARTING_MAX_HEALTH
var health: int = GameData.STARTING_MAX_HEALTH
## Extra health from a Life Potion, on top of `health`. Damage uses it up first, food cannot refill it and it is lost on defeat.
var potion_health := 0
# Davor's health between saves and planets; -1 means unhurt.
var davor_health := -1
# Donat's health between saves and planets, once he travels with the party; -1 means unhurt.
var olgra_health := -1
var donat_health := -1
# Opto's health between saves and planets, once he travels with the party; -1 means unhurt.
var opto_health := -1
## The companions the player is in (instance ids). While there is one the
## player's own body acts on its own and has double health: `max_health` and
## `health` are doubled, and the save stores the undoubled numbers.
var _controlled_bodies := {}
var gold: int = 0
var inventory: Dictionary = {"stick": 1, "bread": 1}
var equipment: Dictionary = {"weapon": "stick", "armor": "", "clothing": ""}
var selected_arrows := BASIC_ARROW
var active_jobs: Dictionary = {}
var tracked_job_id: String = ""
var completed_unique_jobs: Array[String] = []
var camp_unlocked: bool = false
var player_position := Vector2(320, 220)
var current_planet := "paprika"
var planet_positions: Dictionary = {"paprika": [320.0, 220.0], "brudet": [BRUDET_ARRIVAL.x, BRUDET_ARRIVAL.y], "station": [MILITARY_ARRIVAL.x, MILITARY_ARRIVAL.y], "artichoke": [ARTICHOKE_ARRIVAL.x, ARTICHOKE_ARRIVAL.y], "pomidor": [POMIDOR_ARRIVAL.x, POMIDOR_ARRIVAL.y], "chvarak": [CHVARAK_ARRIVAL.x, CHVARAK_ARRIVAL.y], "engineeria": [ENGINEERIA_ARRIVAL.x, ENGINEERIA_ARRIVAL.y], "skoljka": [SKOLJKA_ARRIVAL.x, SKOLJKA_ARRIVAL.y], "iskra": [ISKRA_ARRIVAL.x, ISKRA_ARRIVAL.y], "otpornik": [OTPORNIK_ARRIVAL.x, OTPORNIK_ARRIVAL.y], "rock": [ROCK_ARRIVAL.x, ROCK_ARRIVAL.y], "smokva": [SMOKVA_ARRIVAL.x, SMOKVA_ARRIVAL.y], "bavarin": [BAVARIN_ARRIVAL.x, BAVARIN_ARRIVAL.y], "skamp": [SKAMP_ARRIVAL.x, SKAMP_ARRIVAL.y], "ambar": [AMBAR_ARRIVAL.x, AMBAR_ARRIVAL.y], "phoenix": [PHOENIX_ARRIVAL.x, PHOENIX_ARRIVAL.y], "rock77": [ROCK77_ARRIVAL.x, ROCK77_ARRIVAL.y], "transfer_station": [TRANSFER_ARRIVAL.x, TRANSFER_ARRIVAL.y], "ledomat": [LEDOMAT_ARRIVAL.x, LEDOMAT_ARRIVAL.y], "skrapa": [SKRAPA_ARRIVAL.x, SKRAPA_ARRIVAL.y], "kalafat": [KALAFAT_ARRIVAL.x, KALAFAT_ARRIVAL.y]}
var current_area := "exterior"
var military_barracks_position := [MILITARY_BARRACKS_ARRIVAL.x, MILITARY_BARRACKS_ARRIVAL.y]
var military_stage := "none"
var military_storage: Dictionary = {}
var iskra_storage: Dictionary = {}
## The lockers on the Lasta's lower deck: item id -> count. The same lockers are
## reached in the ship on Otpornik and on Smokva.
var lasta_storage: Dictionary = {}
## Hull points the Lasta is missing. It is the damage that is kept, not the hull, so new plates
## come whole and a save from before this loads with a full hull.
var lasta_damage := 0
## The parts bought for the Lasta (GameData.LASTA_PARTS).
var lasta_parts: Array[String] = []
var iskra_gang_state: Dictionary = {}
## Where the party stands in Dijkhaven ([x, y] on its map), or [] (DijkhavenWorld, an area of the Phoenix save).
var dijkhaven_position: Array = []
## The party's place on Touch (TouchWorld).
var touch_position: Array = []
var oliver_position: Array = []
## What BugBeard had left after the fight on the silo (SiloRoof), for his next one; -1 before it.
var bugbeard_health := -1
## MC's armor in the guards' locker on Greblo's cruiser (CruiserEscape): {"worn": the armor he had on,
## "items": {item_id: count}}, or {} while he has it. Out of the inventory, so it can't be put on.
var cruiser_locker: Dictionary = {}
var iskra_investigation_state: Dictionary = {}
var military_stored_equipment: Dictionary = {"weapon": "", "armor": "", "clothing": ""}
var military_meal_credits := 0
var military_cannon_hits: Array[String] = []
var military_trap_progress := 0
var military_cannon_round_active := false
var military_cannon_phase := "empty"
var military_trap_round_active := false
var military_trap_equipped := false
var military_trap_mine_position: Array = []
var station_enlisted: bool:
	get:
		return military_stage != "none"
var station_graduated: bool:
	get:
		return military_stage == "graduated"
var training_stage: String:
	get:
		return military_stage
var canteen_credits: int:
	get:
		return military_meal_credits
var station_barracks_position: Array:
	get:
		return military_barracks_position
var field_regrowth: Dictionary = {}
var defeated_persistent_enemies: Array[String] = []
var play_seconds: float = 0.0
var fishing_ready_at: float = 0.0
var squad_recruits: Array[String] = []
var squad_members: Dictionary = {}
var squad_deployed := false
var controlled_member_id := "player"
var player_order := "follow"
var player_hold_position := [0.0, 0.0]
var camp_defeated_ids: Array[String] = []
var team_job_id := ""
var team_defeated_ids: Array[String] = []
var legacy_camp_roster := false

## Fullness: each meal or bandage fills the eater's stomach by its heal as a
## share of his max health, and food that would take it past FULLNESS_CAP
## (40% of max health) is refused. An empty stomach always takes one meal, so
## a low-health eater can still eat food bigger than his cap; it fills him to
## the cap, no further, so he never waits longer than 20 s. The stomach
## empties by FULLNESS_DRAIN (2% of max health) a second, so a full one is
## empty after 20 s. 40% lets the MC eat one big meal or two small ones at once
## and the drain limits food to 2% of max health a second over a long fight,
## so food helps without outhealing the fight. Both are shares of max health,
## so this feels the same at 20 health and at 300.
## Each eater has his own stomach: "mc", a companion id or a recruit id. The
## drain runs in _process, which stops while the tree is paused (menus). Not saved.
const FULLNESS_CAP := 0.4
const FULLNESS_DRAIN := 0.02
var fullness: Dictionary = {}

## How full `eater` is, as a share of his max health (0 to about FULLNESS_CAP).
func fullness_of(eater: String) -> float:
	return float(fullness.get(eater, 0.0))

## True when food healing `heal` would overfill `eater`, whose max health is `max_hp`.
func too_full(eater: String, heal: int, max_hp: int) -> bool:
	var now := fullness_of(eater)
	return now > 0.0 and now + float(heal) / float(maxi(1, max_hp)) > FULLNESS_CAP

## Fills `eater`'s stomach with `heal`. The inventory greys out food that
## would overfill it, so callers ask too_full first and refuse silently.
func fill(eater: String, heal: int, max_hp: int) -> void:
	fullness[eater] = minf(FULLNESS_CAP, fullness_of(eater) + float(heal) / float(maxi(1, max_hp)))

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE

func _process(delta: float) -> void:
	play_seconds += delta
	for eater: String in fullness.keys():
		fullness[eater] = float(fullness[eater]) - FULLNESS_DRAIN * delta
		if float(fullness[eater]) <= 0.0:
			fullness.erase(eater)
	var ready_fields: Array[String] = []
	for field_id: String in field_regrowth:
		field_regrowth[field_id] = maxf(0.0, float(field_regrowth[field_id]) - delta)
		if float(field_regrowth[field_id]) <= 0.0:
			ready_fields.append(field_id)
	for field_id in ready_fields:
		field_regrowth.erase(field_id)
	var recovered := false
	for villager_id in squad_recruits:
		var member: Dictionary = squad_members.get(villager_id, {})
		if float(member.get("recover_until", 0.0)) > 0.0 and play_seconds >= float(member["recover_until"]):
			member["recover_until"] = 0.0
			member["health"] = int(member.get("max_health", 24))
			squad_members[villager_id] = member
			recovered = true
	if recovered:
		squad_changed.emit()

func start_new_game() -> void:
	_controlled_bodies.clear()
	max_health = GameData.STARTING_MAX_HEALTH
	health = max_health
	potion_health = 0
	fullness.clear()
	gold = 0
	inventory = {"stick": 1, "bread": 1}
	equipment = {"weapon": "stick", "armor": "", "clothing": ""}
	selected_arrows = BASIC_ARROW
	active_jobs.clear()
	tracked_job_id = ""
	completed_unique_jobs.clear()
	camp_unlocked = false
	player_position = Vector2(320, 220)
	current_planet = "paprika"
	planet_positions = {"paprika": [player_position.x, player_position.y], "brudet": [BRUDET_ARRIVAL.x, BRUDET_ARRIVAL.y], "station": [MILITARY_ARRIVAL.x, MILITARY_ARRIVAL.y], "artichoke": [ARTICHOKE_ARRIVAL.x, ARTICHOKE_ARRIVAL.y], "pomidor": [POMIDOR_ARRIVAL.x, POMIDOR_ARRIVAL.y], "chvarak": [CHVARAK_ARRIVAL.x, CHVARAK_ARRIVAL.y], "engineeria": [ENGINEERIA_ARRIVAL.x, ENGINEERIA_ARRIVAL.y], "skoljka": [SKOLJKA_ARRIVAL.x, SKOLJKA_ARRIVAL.y], "iskra": [ISKRA_ARRIVAL.x, ISKRA_ARRIVAL.y], "otpornik": [OTPORNIK_ARRIVAL.x, OTPORNIK_ARRIVAL.y], "rock": [ROCK_ARRIVAL.x, ROCK_ARRIVAL.y], "smokva": [SMOKVA_ARRIVAL.x, SMOKVA_ARRIVAL.y], "bavarin": [BAVARIN_ARRIVAL.x, BAVARIN_ARRIVAL.y], "skamp": [SKAMP_ARRIVAL.x, SKAMP_ARRIVAL.y], "ambar": [AMBAR_ARRIVAL.x, AMBAR_ARRIVAL.y], "phoenix": [PHOENIX_ARRIVAL.x, PHOENIX_ARRIVAL.y], "rock77": [ROCK77_ARRIVAL.x, ROCK77_ARRIVAL.y], "transfer_station": [TRANSFER_ARRIVAL.x, TRANSFER_ARRIVAL.y], "ledomat": [LEDOMAT_ARRIVAL.x, LEDOMAT_ARRIVAL.y], "skrapa": [SKRAPA_ARRIVAL.x, SKRAPA_ARRIVAL.y], "kalafat": [KALAFAT_ARRIVAL.x, KALAFAT_ARRIVAL.y]}
	current_area = "exterior"
	military_barracks_position = [MILITARY_BARRACKS_ARRIVAL.x, MILITARY_BARRACKS_ARRIVAL.y]
	military_stage = "none"
	military_storage.clear()
	iskra_storage.clear()
	lasta_storage.clear()
	lasta_damage = 0
	lasta_parts.clear()
	iskra_gang_state.clear()
	dijkhaven_position = []
	touch_position = []
	oliver_position = []
	bugbeard_health = -1
	cruiser_locker = {}
	iskra_investigation_state.clear()
	davor_health = -1
	olgra_health = -1
	donat_health = -1
	opto_health = -1
	military_stored_equipment = {"weapon": "", "armor": "", "clothing": ""}
	military_meal_credits = 0
	military_cannon_hits.clear()
	military_trap_progress = 0
	military_cannon_round_active = false
	military_cannon_phase = "empty"
	military_trap_round_active = false
	military_trap_equipped = false
	military_trap_mine_position.clear()
	field_regrowth.clear()
	defeated_persistent_enemies.clear()
	play_seconds = 0.0
	fishing_ready_at = 0.0
	squad_recruits.clear()
	squad_members.clear()
	squad_deployed = false
	controlled_member_id = "player"
	player_order = "follow"
	player_hold_position = [0.0, 0.0]
	camp_defeated_ids.clear()
	team_job_id = ""
	team_defeated_ids.clear()
	legacy_camp_roster = false
	_emit_all()

func travel_fare(destination: String) -> int:
	if current_planet == "brudet" and destination == "station":
		return 0
	if current_planet == "station" and destination == "brudet":
		return 0
	if current_planet == "station" and destination == "artichoke" or current_planet == "artichoke" and destination == "station":
		return 0
	if current_planet == "artichoke" and destination == "pomidor" or current_planet == "pomidor" and destination in ["artichoke", "brudet"]:
		return 0
	if current_planet == "pomidor" and destination == "chvarak" or current_planet == "chvarak" and destination == "pomidor":
		return 0
	if current_planet == "paprika" and destination == "brudet":
		return GameData.TRAVEL_FARE
	if current_planet == "brudet" and destination == "paprika":
		return GameData.TRAVEL_FARE
	return -1

func can_travel(destination: String) -> bool:
	var fare := travel_fare(destination)
	if fare < 0:
		notify("That destination is unavailable.")
		return false
	if squad_deployed:
		notify("Finish the deployed squad mission before traveling.")
		return false
	if not squad_recruits.is_empty():
		notify("Dismiss your recruits before traveling.")
		return false
	if current_planet == "station" and (current_area != "exterior" or military_stage != "graduated"):
		notify("Finish training and sleep in the barracks before leaving the station.")
		return false
	if destination == "artichoke" and military_stage != "graduated":
		notify("Only graduated soldiers are sent to the Artichoke front.")
		return false
	if destination == "pomidor" and not defeated_persistent_enemies.has(POMIDOR_UNLOCK_FLAG):
		notify("Only officers sent by General Hickey fly to Pomidor.")
		return false
	if destination == "chvarak" and (not defeated_persistent_enemies.has(EMBASSY_FLAG) or defeated_persistent_enemies.has(CRASH_FLAG)):
		notify("The transport flies to Chvarak only with the Council's embassy.")
		return false
	if gold < fare:
		notify("You need %d gold to travel to %s." % [fare, destination.capitalize()])
		return false
	return true

func remember_player_position(position: Vector2) -> void:
	player_position = position
	if current_planet == "station" and current_area == "barracks":
		military_barracks_position = [position.x, position.y]
	else:
		planet_positions[current_planet] = [position.x, position.y]

func travel_to(destination: String, departure_position: Vector2) -> bool:
	if not can_travel(destination):
		return false
	GameAudio.play("engine")
	var fare := travel_fare(destination)
	planet_positions[current_planet] = [departure_position.x, departure_position.y]
	current_planet = destination
	current_area = "exterior"
	if destination == "station" and military_stage == "none":
		military_stage = "depot"
		military_changed.emit()
	var arrival: Array = planet_positions[destination]
	player_position = Vector2(float(arrival[0]), float(arrival[1]))
	if fare > 0:
		gold -= fare
		gold_changed.emit(gold)
	return true

## Moves the player to another planet when the story takes them there, such as
## the diplomatic ship going down in Engineeria. No fare and no travel rules.
func story_travel(destination: String, departure_position: Vector2) -> bool:
	if not planet_positions.has(destination):
		return false
	planet_positions[current_planet] = [departure_position.x, departure_position.y]
	current_planet = destination
	current_area = "exterior"
	var arrival: Array = planet_positions[destination]
	player_position = Vector2(float(arrival[0]), float(arrival[1]))
	return true

func enlist_military(departure_position: Vector2) -> bool:
	return travel_to("station", departure_position)

func return_from_military(departure_position: Vector2) -> bool:
	return travel_to("brudet", departure_position)

func enter_military_barracks(departure_position: Vector2) -> bool:
	if current_planet != "station" or current_area != "exterior":
		return false
	planet_positions["station"] = [departure_position.x, departure_position.y]
	current_area = "barracks"
	player_position = Vector2(float(military_barracks_position[0]), float(military_barracks_position[1]))
	military_changed.emit()
	return true

func exit_military_barracks(departure_position: Vector2) -> bool:
	if current_planet != "station" or current_area != "barracks":
		return false
	military_barracks_position = [departure_position.x, departure_position.y]
	current_area = "exterior"
	var arrival: Array = planet_positions["station"]
	player_position = Vector2(float(arrival[0]), float(arrival[1]))
	military_changed.emit()
	return true

func change_station_area(area: String, departure: Vector2) -> bool:
	if area == "barracks":
		return enter_military_barracks(departure)
	if area == "exterior":
		return exit_military_barracks(departure)
	return false

func add_gold(amount: int) -> void:
	if amount > 0:
		GameAudio.play("coin")
	gold = maxi(0, gold + amount)
	gold_changed.emit(gold)

func spend_gold(amount: int) -> bool:
	if amount < 0 or gold < amount:
		notify("You need %d gold." % amount)
		return false
	gold -= amount
	gold_changed.emit(gold)
	return true

func add_item(item_id: String, amount: int = 1) -> bool:
	if not GameData.ITEMS.has(item_id) or amount <= 0:
		return false
	inventory[item_id] = int(inventory.get(item_id, 0)) + amount
	inventory_changed.emit()
	return true

func remove_item(item_id: String, amount: int = 1) -> bool:
	var owned := int(inventory.get(item_id, 0))
	if amount <= 0 or owned - amount < reserved_item_count(item_id):
		return false
	owned -= amount
	if owned == 0:
		inventory.erase(item_id)
		if selected_arrows == item_id:
			selected_arrows = BASIC_ARROW
			equipment_changed.emit()
	else:
		inventory[item_id] = owned
	inventory_changed.emit()
	return true

func buy_item(item_id: String) -> bool:
	var definition := GameData.item(item_id)
	if definition.is_empty() or int(definition.get("buy", 0)) <= 0:
		notify("That item is not for sale.")
		return false
	var price := int(definition["buy"])
	if gold < price:
		notify("You need %d gold for %s." % [price, definition["name"]])
		return false
	gold -= price
	inventory[item_id] = int(inventory.get(item_id, 0)) + 1
	gold_changed.emit(gold)
	inventory_changed.emit()
	notify("Bought %s." % definition["name"])
	return true

func buy_arrow_bundle(item_id: String) -> bool:
	# Every arrow but the basic one, which never runs out; Fire Bolts only
	# Fivecap sells (game_ui _build_smokva_arms).
	if item_id not in ARROWS or item_id == BASIC_ARROW:
		return false
	var definition := GameData.item(item_id)
	var price := int(definition.get("bundle_price", 0))
	var count := int(definition.get("bundle_count", 0))
	if price <= 0 or count <= 0 or not spend_gold(price):
		return false
	add_item(item_id, count)
	notify("Bought %d %s." % [count, definition["name"]])
	return true

func select_arrows(item_id: String) -> bool:
	if not ARROWS.has(item_id) or (item_id != BASIC_ARROW and int(inventory.get(item_id, 0)) <= 0):
		return false
	selected_arrows = item_id
	equipment_changed.emit()
	return true

## The kind of arrow the last fire_arrow_damage() call used up (BASIC_ARROW
## when none was paid for), so the shot can burst if it was a Fire Bolt.
var last_fired_arrow := BASIC_ARROW

func fire_arrow_damage() -> int:
	if selected_arrows != BASIC_ARROW and int(inventory.get(selected_arrows, 0)) > 0:
		var item_id := selected_arrows
		if remove_item(item_id):
			last_fired_arrow = item_id
			return int(GameData.item(item_id).get("damage", 4))
	selected_arrows = BASIC_ARROW
	last_fired_arrow = BASIC_ARROW
	return 4

func free_item_count(item_id: String) -> int:
	return maxi(0, int(inventory.get(item_id, 0)) - reserved_item_count(item_id))

func can_discard_item(item_id: String) -> bool:
	var definition := GameData.item(item_id)
	if definition.is_empty() or definition.get("kind", "") == "key" or bool(definition.get("station_only", false)) or item_id == "military_uniform" or free_item_count(item_id) <= 0:
		return false
	if item_id == "field_mine":
		var world := get_tree().get_first_node_in_group("game_world")
		if world != null and world.get("player") != null and world.player.has_method("is_holding_field_mine") and world.player.is_holding_field_mine():
			return false
	return true

## Keys, station-only items and the military uniform stay with the player, as for
## discarding; equipped and squad-assigned copies are not free, so they stay too.
func can_store_on_lasta(item_id: String) -> bool:
	var definition := GameData.item(item_id)
	return not definition.is_empty() and definition.get("kind", "") != "key" and not bool(definition.get("station_only", false)) and item_id != "military_uniform"

## Moves `amount` free copies from the pack into the Lasta's lockers.
func store_on_lasta(item_id: String, amount: int) -> bool:
	if not can_store_on_lasta(item_id) or amount <= 0 or amount > free_item_count(item_id):
		return false
	if item_id == "field_mine" and not can_discard_item(item_id):
		return false  # a readied field mine is in the player's hands
	if not remove_item(item_id, amount):
		return false
	lasta_storage[item_id] = int(lasta_storage.get(item_id, 0)) + amount
	return true

## Moves `amount` copies from the Lasta's lockers back into the pack.
func take_from_lasta(item_id: String, amount: int) -> bool:
	var stored := int(lasta_storage.get(item_id, 0))
	if amount <= 0 or amount > stored or not add_item(item_id, amount):
		return false
	if stored == amount:
		lasta_storage.erase(item_id)
	else:
		lasta_storage[item_id] = stored - amount
	return true

# ---------- the Lasta's hull and parts ----------

## The share of her hull Veki patches the Lasta to, for nothing, before a battle.
const LASTA_FREE_PATCH := 0.5

func owns_lasta() -> bool:
	return defeated_persistent_enemies.has(ROCK_UNLOCK_FLAG) or smokva_course_set()

## The Lasta's numbers in a battle with the Phoenix refit and her parts, as if `extra` were fitted too.
func lasta_stats(extra: String = "") -> Dictionary:
	var ship := GameData.ship("lasta")
	var stats := {"hull": int(ship["hull"]), "tnt_damage": int(ship["tnt_damage"]), "reload": float(ship["reload"]), "hook_cooldown": ShipBattle.HOOK_COOLDOWN}
	if defeated_persistent_enemies.has(BattleShip.REFIT_FLAG):
		stats["hull"] += BattleShip.REFIT_HULL_BONUS
		stats["tnt_damage"] += BattleShip.REFIT_DAMAGE_BONUS
	for part_id: String in GameData.LASTA_PARTS:
		if part_id == extra or lasta_parts.has(part_id):
			var adds: Dictionary = GameData.LASTA_PARTS[part_id]["adds"]
			for stat: String in adds:
				stats[stat] += adds[stat]
	return stats

func lasta_max_hull() -> int:
	return int(lasta_stats()["hull"])

func lasta_hull() -> int:
	return maxi(1, lasta_max_hull() - lasta_damage)

## Keeps what is left of the hull after a battle, or after repairs.
func set_lasta_hull(hull: int) -> void:
	lasta_damage = lasta_max_hull() - clampi(hull, 1, lasta_max_hull())

## True when a yard can offer `part_id`: the winch only once she has a hook to wind.
func lasta_part_offered(part_id: String) -> bool:
	return owns_lasta() and (part_id != "winch" or defeated_persistent_enemies.has(ShipBattle.HOOK_FLAG))

func can_buy_lasta_part(part_id: String) -> bool:
	if not GameData.LASTA_PARTS.has(part_id) or lasta_parts.has(part_id) or not lasta_part_offered(part_id):
		return false
	var needs := String(GameData.LASTA_PARTS[part_id].get("needs", ""))
	return needs.is_empty() or lasta_parts.has(needs)

func buy_lasta_part(part_id: String) -> bool:
	if not can_buy_lasta_part(part_id) or not spend_gold(int(GameData.LASTA_PARTS[part_id]["price"])):
		return false
	lasta_parts.append(part_id)
	notify("Fitted to the Lasta: %s." % GameData.LASTA_PARTS[part_id]["name"])
	return true

## The hull points a yard can put back now: all that are missing, or as many as the gold pays for.
func lasta_repair_points() -> int:
	return mini(lasta_max_hull() - lasta_hull(), gold / GameData.LASTA_REPAIR_GOLD) if owns_lasta() else 0

## Repairs those points for gold and returns how many they were.
func repair_lasta() -> int:
	var points := lasta_repair_points()
	if points <= 0 or not spend_gold(points * GameData.LASTA_REPAIR_GOLD):
		return 0
	set_lasta_hull(lasta_hull() + points)
	notify("The Lasta's hull: %d of %d." % [lasta_hull(), lasta_max_hull()])
	return points

## Veki's own repairs before a battle, up to LASTA_FREE_PATCH of the hull. Returns the points she put back.
func patch_lasta() -> int:
	var before := lasta_hull()
	set_lasta_hull(maxi(before, ceili(lasta_max_hull() * LASTA_FREE_PATCH)))
	return lasta_hull() - before

func discard_item(item_id: String, amount: int = 1) -> bool:
	if not can_discard_item(item_id) or amount <= 0 or amount > free_item_count(item_id) or not remove_item(item_id, amount):
		return false
	notify("Discarded %d %s permanently." % [amount, GameData.item(item_id).get("name", item_id)])
	return true

func sell_item(item_id: String) -> bool:
	var definition := GameData.item(item_id)
	var price := int(definition.get("sell", 0))
	if definition.is_empty() or price <= 0 or not remove_item(item_id):
		notify("You cannot sell that item.")
		return false
	add_gold(price)
	notify("Sold %s for %d gold." % [definition["name"], price])
	return true

## Sells the entire unreserved stack in a single inventory change.
func sell_all_items(item_id: String) -> bool:
	var definition := GameData.item(item_id)
	var price := int(definition.get("sell", 0))
	var amount := int(inventory.get(item_id, 0)) - reserved_item_count(item_id)
	if definition.is_empty() or price <= 0 or amount <= 0 or not remove_item(item_id, amount):
		notify("You cannot sell that item.")
		return false
	add_gold(price * amount)
	notify("Sold %d %s for %d gold." % [amount, definition["name"], price * amount])
	return true

func equip_item(item_id: String) -> bool:
	if int(inventory.get(item_id, 0)) <= 0:
		notify("You do not own that item.")
		return false
	var definition := GameData.item(item_id)
	var kind := String(definition.get("kind", ""))
	if equipment.get(kind, "") != item_id and reserved_item_count(item_id) >= int(inventory.get(item_id, 0)):
		notify("Each equipped item needs its own inventory copy.")
		return false
	if kind == "weapon":
		equipment["weapon"] = item_id
	elif kind == "armor":
		equipment["armor"] = item_id
	elif kind == "clothing":
		equipment["clothing"] = item_id
	else:
		return false
	equipment_changed.emit()
	notify("Equipped %s." % definition["name"])
	return true

## Cycle through owned weapon types, excluding copies assigned to companions.
func cycle_weapon() -> bool:
	var current := String(equipment.get("weapon", ""))
	var available: Array[String] = []
	for item_id: String in inventory:
		if GameData.item(item_id).get("kind", "") == "weapon" and (item_id == current or free_item_count(item_id) > 0):
			available.append(item_id)
	available.sort()
	if available.is_empty() or (available.size() == 1 and available[0] == current):
		notify("No other weapon available.")
		return false
	return equip_item(available[(available.find(current) + 1) % available.size()])

func unequip_armor() -> bool:
	if String(equipment.get("armor", "")).is_empty():
		return false
	equipment["armor"] = ""
	equipment_changed.emit()
	notify("Armor removed and kept in your inventory.")
	return true

## Drinks a Life Potion for LIFE_POTION_HEALTH extra health. Only one dose works at a time.
func drink_life_potion() -> bool:
	if potion_health > 0:
		notify("A Life Potion is already working. Another dose would be wasted.")
		return false
	if not remove_item("life_potion"):
		return false
	potion_health = GameData.LIFE_POTION_HEALTH
	health_changed.emit(health, max_health)
	notify("Drank a Life Potion: %d extra health until it is used up or you are defeated." % potion_health)
	return true

func lose_potion_health() -> void:
	if potion_health == 0:
		return
	potion_health = 0
	health_changed.emit(health, max_health)

func use_food(item_id: String) -> bool:
	var definition := GameData.item(item_id)
	if definition.get("kind", "") != "food" or health >= max_health or not inventory.has(item_id):
		return false
	if too_full("mc", int(definition.get("heal", 0)), max_health):
		return false
	if not remove_item(item_id):
		return false
	fill("mc", int(definition.get("heal", 0)), max_health)
	health = mini(max_health, health + int(definition.get("heal", 0)))
	health_changed.emit(health, max_health)
	notify("Bandaged your wounds." if item_id == "bandage" else "Ate %s." % definition["name"])
	return true

## The companions who travel with the player and are fed back on their feet
## (feed_companion). Each is the node in the group of the same name, and each
## has its health saved in "<id>_health" (-1 unhurt, 0 down).
const COMPANIONS := ["donat", "davor", "opto", "olgra"]

## The companion `id` (one of COMPANIONS) in the world, or null.
func companion_node(id: String) -> Node:
	var tree := Engine.get_main_loop() as SceneTree
	return tree.get_first_node_in_group(id) if tree != null and COMPANIONS.has(id) else null

## Davor's Cut comes from his book, under a table in the fencing school on Touch (TouchWorld).
func knows_davor_cut() -> bool:
	return defeated_persistent_enemies.has(PhoenixWorld.FLAG_PREFIX + TouchWorld.BOOK_FLAG)

func davor_node() -> Node:
	return companion_node("davor")

func opto_node() -> Node:
	return companion_node("opto")

## Stores the health companion `id` has on his own, when he is in the world.
func capture_companion_health(id: String) -> int:
	var body := companion_node(id)
	if body != null:
		set(id + "_health", _autonomous_health(body))
	return int(get(id + "_health"))

func capture_davor_health() -> int:
	return capture_companion_health("davor")

func capture_opto_health() -> int:
	return capture_companion_health("opto")

## Called after a world adds companion `id` at full health: puts him in his
## group, sets where he is carried when left behind downed (the player's
## respawn point), and gives him the health he had when the game was saved or
## the party left the last planet. Saved at 0 he is down until fed.
## Set when the MC gives Davor Dvornik's Elite Armor after the Istrator duel.
const DAVOR_ARMOR_FLAG := "smokva_davor_armored"
const DAVOR_ARMORED_ART := "res://assets/art/engineeria/davor_armored.png"

func davor_armored() -> bool:
	return defeated_persistent_enemies.has(DAVOR_ARMOR_FLAG)

## Puts the Elite Armor on Davor's body once he has it: Dvornik's gold plate
## over his clothes, its protection, +200 health and +15 attack.
func dress_davor(body: Node) -> void:
	if davor_armored():
		wear_elite_armor(body)

## The Elite Armor on Davor's body, whether or not the story has reached it
## (the arena uses this directly).
func wear_elite_armor(body: Node) -> void:
	if body == null or body.has_meta("elite_armor"):
		return
	body.set_meta("elite_armor", true)
	var armor_item := GameData.item("elite_armor")
	var sprite: Sprite2D = body.get("_sprite")
	if sprite != null:
		sprite.texture = load(DAVOR_ARMORED_ART) as Texture2D
		sprite.position = Vector2(-sprite.texture.get_width() * 0.5, -sprite.texture.get_height() + 2)
	body.armor = int(armor_item.get("protection", 0))
	var health_bonus := int(armor_item.get("health_bonus", 0))
	body.max_health = int(body.max_health) + health_bonus
	body.health = int(body.health) + health_bonus
	# A strike_damage of 0 means the RaidSoldier default of 10 per blow.
	var strike := int(body.strike_damage) if int(body.strike_damage) > 0 else 10
	body.strike_damage = strike + int(armor_item.get("damage_bonus", 0))
	if body.has_method("_refresh_health_bar"):
		body._refresh_health_bar()

func apply_companion_health(id: String, body: Node) -> void:
	body.add_to_group(id)
	if id == "davor":
		dress_davor(body)
	var world: Node = body.get("_world")
	if world != null and world.get("player") != null:
		body.return_point = world.player.respawn_position
	var saved := int(get(id + "_health"))
	if saved > 0:
		body.health = mini(saved, int(body.max_health))
		body._refresh_health_bar()
	elif saved == 0 and not bool(body.down):
		body.knock_down()

## Called after a world adds Opto to the party at full health.
func apply_opto_health(opto: Node) -> void:
	apply_companion_health("opto", opto)

## Opto's shield-ball moves ("ball_run", "ball_roll"), each learned on its own
## because his training teaches them one drill at a time. Stored as
## OPTO_MOVE_PREFIX + move in defeated_persistent_enemies, so saves keep them.
const OPTO_MOVE_PREFIX := "opto_move_"

## Records where the hit that just landed on `body` came from, as the meta
## HIT_FROM_META (left alone for a hit with no source, Vector2.ZERO). The
## crater floors of the KinderYouth school read and clear it: a hit near the
## edge of the shaft knocks the body to the floor below (PhoenixCrater).
const HIT_FROM_META := "hit_from"

func note_hit(body: Node, source_position: Vector2) -> void:
	if source_position != Vector2.ZERO:
		body.set_meta(HIT_FROM_META, source_position)

func knows_opto_move(move: String) -> bool:
	return defeated_persistent_enemies.has(OPTO_MOVE_PREFIX + move)

## Returns false if Opto already knew `move`.
func learn_opto_move(move: String) -> bool:
	if knows_opto_move(move):
		return false
	defeated_persistent_enemies.append(OPTO_MOVE_PREFIX + move)
	military_changed.emit()
	return true

func _autonomous_health(body: Node) -> int:
	return int(body.call("autonomous_health")) if body.has_method("autonomous_health") else int(body.health)

## True while the player is in a companion's body, so their own has double health.
func player_body_doubled() -> bool:
	return not _controlled_bodies.is_empty()

## Called by RaidSoldier when the player takes or leaves `body`.
func set_body_controlled(body: Node, on: bool) -> void:
	var before := player_body_doubled()
	if on:
		_controlled_bodies[body.get_instance_id()] = true
	else:
		_controlled_bodies.erase(body.get_instance_id())
	var after := player_body_doubled()
	if before == after:
		return
	if after:
		max_health *= 2
		health *= 2
	else:
		max_health = maxi(1, max_health / 2)
		health = mini(ceili(health / 2.0), max_health)
	health_changed.emit(health, max_health)

## The player's health as saved: undoubled while they are in a companion's body.
func _saved_health() -> Vector2i:
	if player_body_doubled():
		var saved_max := maxi(1, max_health / 2)
		return Vector2i(mini(ceili(health / 2.0), saved_max), saved_max)
	return Vector2i(health, max_health)

# Called after a world spawns Davor at full health.
func apply_davor_health(davor: Node) -> void:
	apply_companion_health("davor", davor)

## True when companion `id` is in the world and hurt or down, so food can help him.
func companion_wounded(id: String) -> bool:
	var body := companion_node(id)
	return body != null and (bool(body.down) or int(body.health) < int(body.max_health))

## The companions in the world who are hurt or down, in the order of COMPANIONS.
func wounded_companions() -> Array[String]:
	var out: Array[String] = []
	for id: String in COMPANIONS:
		if companion_wounded(id):
			out.append(id)
	return out

func davor_wounded() -> bool:
	return companion_wounded("davor")

## Gives food `item_id` to companion `id`. A downed companion gets up with a
## quarter of his health plus what the food heals; companions only get up this
## way. A hurt one is healed as the player would be. False when he is not hurt,
## or the item is not food the player has.
func feed_companion(id: String, item_id: String) -> bool:
	var definition := GameData.item(item_id)
	var body := companion_node(id)
	if definition.get("kind", "") != "food" or not companion_wounded(id) or not inventory.has(item_id):
		return false
	var heal := int(definition.get("heal", 0))
	var display_name := String(body.get("soldier_name")) if body.get("soldier_name") != null else id.capitalize()
	if too_full(id, heal, int(body.max_health)):
		return false
	if not remove_item(item_id):
		return false
	fill(id, heal, int(body.max_health))
	if bool(body.down):
		body.revive(int(body.max_health) / 4 + heal)
		set(id + "_health", _autonomous_health(body))
		notify("%s is back on his feet." % display_name)
		return true
	body.health = mini(int(body.max_health), int(body.health) + heal)
	body._refresh_health_bar()
	set(id + "_health", _autonomous_health(body))
	notify("%s %s. Health %d/%d." % [display_name, "is bandaged" if item_id == "bandage" else "ate " + String(definition["name"]), body.health, body.max_health])
	return true

func feed_davor(item_id: String) -> bool:
	return feed_companion("davor", item_id)

func military_claim_uniform() -> bool:
	if current_planet != "station" or current_area != "exterior" or military_stage != "depot":
		return false
	# The depot issues one uniform per enlistment history, not one per visit.
	if int(inventory.get("military_uniform", 0)) != 0 or military_storage.has("military_uniform"):
		return false
	inventory["military_uniform"] = 1
	military_stored_equipment["clothing"] = equipment.get("clothing", "")
	equipment["clothing"] = "military_uniform"
	military_stage = "barracks"
	inventory_changed.emit()
	equipment_changed.emit()
	military_changed.emit()
	return true

func military_store_gear() -> bool:
	if current_planet != "station" or current_area != "barracks" or military_stage != "barracks" or not military_storage.is_empty():
		return false
	if equipment.get("clothing", "") != "military_uniform" or int(inventory.get("military_uniform", 0)) != 1 or not squad_recruits.is_empty():
		return false
	var stored: Dictionary = {}
	for item_id in inventory:
		if item_id == "military_uniform":
			continue
		if item_id == MILITARY_TRAP_ITEM or MILITARY_TRAINING_WEAPONS.has(item_id) or reserved_item_count(String(item_id)) > int(inventory[item_id]):
			return false
		stored[item_id] = inventory[item_id]
	military_storage = stored
	military_stored_equipment["weapon"] = equipment.get("weapon", "")
	military_stored_equipment["armor"] = equipment.get("armor", "")
	inventory = {"military_uniform": 1}
	equipment = {"weapon": "", "armor": "", "clothing": "military_uniform"}
	selected_arrows = BASIC_ARROW
	military_stage = "run"
	inventory_changed.emit()
	equipment_changed.emit()
	military_changed.emit()
	return true

## The guards take MC's armor, the one he wears and the spares in his pack (not the copies his
## squad wears), into the locker. False when it is there already.
func lock_away_armor() -> bool:
	if not cruiser_locker.is_empty():
		return false
	var worn := String(equipment.get("armor", ""))
	var items: Dictionary = {}
	for item_id: String in inventory.keys():
		if GameData.item(item_id).get("kind", "") != "armor":
			continue
		var count := int(inventory[item_id]) - reserved_item_count(item_id) + (1 if item_id == worn else 0)
		if count <= 0:
			continue
		items[item_id] = count
		inventory[item_id] = int(inventory[item_id]) - count
		if int(inventory[item_id]) <= 0:
			inventory.erase(item_id)
	cruiser_locker = {"worn": worn, "items": items}
	equipment["armor"] = ""
	inventory_changed.emit()
	equipment_changed.emit()
	return true

## Back out of the locker, and the armor he wore back on. False when the locker is empty.
func take_armor_from_locker() -> bool:
	if cruiser_locker.is_empty():
		return false
	var items: Dictionary = cruiser_locker.get("items", {})
	for item_id: String in items:
		inventory[item_id] = int(inventory.get(item_id, 0)) + int(items[item_id])
	var worn := String(cruiser_locker.get("worn", ""))
	if not worn.is_empty() and int(inventory.get(worn, 0)) > 0:
		equipment["armor"] = worn
	cruiser_locker = {}
	inventory_changed.emit()
	equipment_changed.emit()
	return true

func _valid_locker(value: Variant) -> Dictionary:
	if not value is Dictionary or (value as Dictionary).is_empty():
		return {}
	var locker: Dictionary = value
	var items: Dictionary = {}
	if locker.get("items", null) is Dictionary:
		for item_id in locker["items"]:
			if GameData.item(String(item_id)).get("kind", "") == "armor" and int(locker["items"][item_id]) > 0:
				items[String(item_id)] = int(locker["items"][item_id])
	return {"worn": String(locker.get("worn", "")), "items": items}

func military_withdraw_gear() -> bool:
	if current_planet != "station" or current_area != "barracks" or military_stage != "graduated" or military_storage.is_empty():
		return false
	for item_id in military_storage:
		inventory[item_id] = int(inventory.get(item_id, 0)) + int(military_storage[item_id])
	military_storage.clear()
	for slot in ["weapon", "armor", "clothing"]:
		equipment[slot] = military_stored_equipment[slot]
	military_stored_equipment = {"weapon": "", "armor": "", "clothing": ""}
	inventory_changed.emit()
	equipment_changed.emit()
	military_changed.emit()
	return true

func _military_weapon_for_stage(stage: String) -> String:
	if stage in ["spar", "squad"]:
		return "training_club"
	if stage == "range":
		return "training_bow"
	return ""

func military_training_weapon() -> bool:
	if current_planet != "station" or current_area != "exterior" or MILITARY_STAGES.find(military_stage) < MILITARY_STAGES.find("run") or military_stage == "graduated":
		return false
	if inventory.get("military_uniform", 0) != 1 or equipment.get("clothing", "") != "military_uniform":
		return false
	var expected := _military_weapon_for_stage(military_stage)
	var equipped := String(equipment.get("weapon", ""))
	if not equipped.is_empty() and not MILITARY_TRAINING_WEAPONS.has(equipped):
		return false
	for item_id in MILITARY_TRAINING_WEAPONS:
		var owned := int(inventory.get(item_id, 0))
		if owned != (1 if equipped == item_id else 0):
			return false
	if equipped == expected:
		return true
	if not equipped.is_empty():
		inventory.erase(equipped)
	if not expected.is_empty():
		inventory[expected] = 1
	equipment["weapon"] = expected
	inventory_changed.emit()
	equipment_changed.emit()
	return true

func _military_training_ready() -> bool:
	if current_planet != "station" or current_area != "exterior" or equipment.get("clothing", "") != "military_uniform" or equipment.get("armor", "") != "":
		return false
	var expected := _military_weapon_for_stage(military_stage)
	if equipment.get("weapon", "") != expected:
		return false
	var expected_inventory: Dictionary = {"military_uniform": 1}
	if not expected.is_empty():
		expected_inventory[expected] = 1
	if military_stage == "trap" and military_trap_round_active and not military_trap_mine_placed():
		expected_inventory[MILITARY_TRAP_ITEM] = 1
	return inventory == expected_inventory

func _military_finish_drill(next_stage: String) -> void:
	military_stage = next_stage
	military_training_weapon()
	military_meal_credits += 1
	military_changed.emit()

func military_complete_drill(drill: String) -> bool:
	if not _military_training_ready() or not drill in ["run", "spar", "squad", "range"] or military_stage != drill:
		return false
	var next_stage: String = MILITARY_STAGES[MILITARY_STAGES.find(drill) + 1]
	_military_finish_drill(next_stage)
	if drill == "squad" and max_health < SQUAD_BOUT_MAX_HEALTH:
		var gained := SQUAD_BOUT_MAX_HEALTH - max_health
		max_health = SQUAD_BOUT_MAX_HEALTH
		health = mini(health + gained, max_health)
		health_changed.emit(health, max_health)
		notify("The squad bout has made you tougher. Max health rises to %d." % max_health)
	return true

func military_start_cannon_round() -> bool:
	if not _military_training_ready() or military_stage != "cannon" or military_cannon_round_active:
		return false
	military_cannon_round_active = true
	military_cannon_phase = "empty"
	military_changed.emit()
	return true

func military_take_cannon_charge() -> bool:
	if not _military_training_ready() or military_stage != "cannon" or not military_cannon_round_active or military_cannon_phase != "empty":
		return false
	military_cannon_phase = "carried"
	military_changed.emit()
	return true

func military_load_cannon() -> bool:
	if not _military_training_ready() or military_stage != "cannon" or not military_cannon_round_active or military_cannon_phase != "carried":
		return false
	military_cannon_phase = "loaded"
	military_changed.emit()
	return true

func military_record_cannon_hit(target_id: String) -> bool:
	if not _military_training_ready() or military_stage != "cannon" or not military_cannon_round_active or military_cannon_phase != "loaded" or not MILITARY_CANNON_TARGETS.has(target_id) or military_cannon_hits.has(target_id):
		return false
	military_cannon_hits.append(target_id)
	military_cannon_phase = "empty"
	if military_cannon_hits.size() == MILITARY_CANNON_TARGETS.size():
		military_cannon_round_active = false
		_military_finish_drill("trap")
	else:
		military_changed.emit()
	return true

func military_start_trap_round() -> bool:
	if not _military_training_ready() or military_stage != "trap" or military_trap_round_active or military_trap_equipped or military_trap_mine_placed() or inventory.has(MILITARY_TRAP_ITEM):
		return false
	military_trap_round_active = true
	inventory[MILITARY_TRAP_ITEM] = 1
	inventory_changed.emit()
	military_changed.emit()
	return true

func military_equip_practice_mine(equipped: bool = true) -> bool:
	if not _military_training_ready() or military_stage != "trap" or not military_trap_round_active or military_trap_mine_placed() or int(inventory.get(MILITARY_TRAP_ITEM, 0)) != 1:
		return false
	if military_trap_equipped == equipped:
		return true
	military_trap_equipped = equipped
	equipment_changed.emit()
	military_changed.emit()
	return true

func military_place_practice_mine(position: Vector2) -> bool:
	if not _military_training_ready() or military_stage != "trap" or not military_trap_round_active or not military_trap_equipped or military_trap_mine_placed() or int(inventory.get(MILITARY_TRAP_ITEM, 0)) != 1 or not position.is_finite():
		return false
	inventory.erase(MILITARY_TRAP_ITEM)
	military_trap_mine_position = [position.x, position.y]
	military_trap_equipped = false
	inventory_changed.emit()
	equipment_changed.emit()
	military_changed.emit()
	return true

func military_trap_mine_placed() -> bool:
	return military_trap_round_active and _valid_point(military_trap_mine_position)

func military_restart_trap_round() -> bool:
	if not _military_training_ready() or military_stage != "trap" or not military_trap_round_active:
		return false
	var returned_mine := military_trap_mine_placed()
	if returned_mine:
		if inventory.has(MILITARY_TRAP_ITEM):
			return false
		inventory[MILITARY_TRAP_ITEM] = 1
		military_trap_mine_position.clear()
		military_trap_equipped = false
		inventory_changed.emit()
	equipment_changed.emit()
	military_changed.emit()
	return true

func military_record_trap_step(step_id: String) -> bool:
	if not _military_training_ready() or military_stage != "trap" or not military_trap_round_active or not military_trap_mine_placed() or military_trap_progress >= MILITARY_TRAP_STEPS.size() or MILITARY_TRAP_STEPS[military_trap_progress] != step_id:
		return false
	military_trap_progress += 1
	military_trap_round_active = false
	military_trap_equipped = false
	military_trap_mine_position.clear()
	if military_trap_progress == MILITARY_TRAP_STEPS.size():
		_military_finish_drill("sleep")
	else:
		military_changed.emit()
	return true

func military_eat_meal() -> bool:
	if current_planet != "station" or current_area != "exterior" or military_meal_credits <= 0:
		return false
	military_meal_credits -= 1
	# The canteen serves a meal rather than creating an inventory item.
	health = mini(max_health, health + 10)
	health_changed.emit(health, max_health)
	military_changed.emit()
	return true

func military_sleep() -> bool:
	if current_planet != "station" or current_area != "barracks" or not military_stage in ["sleep", "graduated"]:
		return false
	if military_stage != "graduated":
		notify("Training has made you tougher. Max health rises to %d." % GRADUATED_MAX_HEALTH)
	military_stage = "graduated"
	max_health = maxi(max_health, GRADUATED_MAX_HEALTH)
	restore_health()
	military_changed.emit()
	return true

func issue_military_uniform() -> bool:
	return military_claim_uniform()

func store_military_belongings() -> bool:
	return military_store_gear()

func withdraw_military_belongings() -> bool:
	return military_withdraw_gear()

func redeem_military_meal() -> bool:
	return military_eat_meal()

func sleep_in_barracks() -> bool:
	return military_sleep()

func station_checkpoint_done(checkpoint_id: String) -> bool:
	if not MILITARY_DRILLS.has(checkpoint_id):
		return false
	return MILITARY_STAGES.find(military_stage) > MILITARY_STAGES.find(checkpoint_id)

func station_complete_checkpoint(checkpoint_id: String, result: Dictionary = {}) -> bool:
	if checkpoint_id in ["run", "spar", "squad", "range"]:
		return military_complete_drill(checkpoint_id)
	if checkpoint_id == "cannon":
		return military_record_cannon_hit(String(result.get("target_id", "")))
	if checkpoint_id == "trap":
		return military_record_trap_step(String(result.get("step_id", "")))
	return false

func heal_recruit(villager_id: String, item_id: String) -> bool:
	if not squad_recruits.has(villager_id) or recruit_recovering(villager_id):
		return false
	var member: Dictionary = squad_members[villager_id]
	var food := GameData.item(item_id)
	if food.get("kind", "") != "food" or int(member["health"]) >= int(member["max_health"]) or not inventory.has(item_id):
		return false
	var heal := int(food.get("heal", 0))
	if too_full(villager_id, heal, int(member["max_health"])):
		return false
	if not remove_item(item_id):
		return false
	fill(villager_id, heal, int(member["max_health"]))
	member["health"] = mini(int(member["max_health"]), int(member["health"]) + int(food.get("heal", 0)))
	squad_members[villager_id] = member
	squad_changed.emit()
	return true

func weapon_definition() -> Dictionary:
	return GameData.item(String(equipment.get("weapon", "stick")))

func armor_protection() -> int:
	var armor_id := String(equipment.get("armor", ""))
	return int(GameData.item(armor_id).get("protection", 0))

func damage_player(raw_damage: int, bypass_armor: bool = false) -> int:
	var protection := 0 if bypass_armor else armor_protection()
	var applied := GameData.armored_damage(raw_damage, protection)
	if applied == 0:
		notify("Your armor blocked the hit.")
		return 0
	var absorbed := mini(potion_health, applied)
	potion_health -= absorbed
	if absorbed > 0 and potion_health == 0:
		notify("The Life Potion's strength is used up.")
	health = maxi(0, health - (applied - absorbed))
	health_changed.emit(health, max_health)
	return applied

func restore_health() -> void:
	health = max_health
	health_changed.emit(health, max_health)

## More max health. The MC gets the points gained and keeps his wounds.
func _grow_max_health(gained: int) -> void:
	max_health += gained
	health = mini(health + gained, max_health)
	health_changed.emit(health, max_health)

func is_brine() -> bool:
	return defeated_persistent_enemies.has(BRINE_FLAG)

func davor_taken() -> bool:
	return defeated_persistent_enemies.has(DAVOR_TAKEN_FLAG)

## True once the Lasta has set course for Smokva; Otpornik is closed after that.
func smokva_course_set() -> bool:
	return defeated_persistent_enemies.has(SMOKVA_UNLOCK_FLAG)

## Sets course for Smokva. The Lasta does not fly back to Otpornik afterwards.
func set_smokva_course() -> void:
	if not smokva_course_set():
		defeated_persistent_enemies.append(SMOKVA_UNLOCK_FLAG)
		military_changed.emit()

## The merge with the Voice: more max health, full health, and stronger attacks
## from then on (see brine_damage). Happens once.
func become_brine() -> bool:
	if is_brine():
		return false
	defeated_persistent_enemies.append(BRINE_FLAG)
	max_health += BRINE_MAX_HEALTH_BONUS
	restore_health()
	military_changed.emit()
	return true

## The player's attack damage, raised once the MC is a Brine.
func brine_damage(damage: int) -> int:
	return ceili(damage * BRINE_DAMAGE_SCALE) if is_brine() else damage

## The level of Glitching the MC knows: the highest N with the flag
## "glitch_level_N", 0 if none. GameData.GLITCH_LEVELS says what each level gives.
func glitch_level() -> int:
	var level := 0
	for n in range(1, GameData.GLITCH_LEVELS.size()):
		if defeated_persistent_enemies.has(GLITCH_FLAG_PREFIX + str(n)):
			level = n
	return level

## Teaches Glitching up to `level` (Donat teaches level 1 on the Lasta). Returns
## false if the MC already knows that level or the level does not exist.
func learn_glitch(level: int) -> bool:
	if level < 1 or level >= GameData.GLITCH_LEVELS.size() or glitch_level() >= level:
		return false
	for n in range(1, level + 1):
		var flag := GLITCH_FLAG_PREFIX + str(n)
		if not defeated_persistent_enemies.has(flag):
			defeated_persistent_enemies.append(flag)
	military_changed.emit()
	return true

## True if a learned level of Glitching gives `move` ("evade", "combo", ...),
## or the move was learned on its own (learn_glitch_move).
func knows_glitch_move(move: String) -> bool:
	if defeated_persistent_enemies.has(GLITCH_MOVE_PREFIX + move):
		return true
	for n in range(1, glitch_level() + 1):
		if (GameData.GLITCH_LEVELS[n].get("moves", []) as Array).has(move):
			return true
	return false

## Learns one move of a Glitching level on its own: Glitching II comes in two
## parts (Repeat from Donat, Phase Strike in the Dvornik duel). Once every move
## of a level is known, that level is learned too. Returns false if the move
## was already known.
func learn_glitch_move(move: String) -> bool:
	if knows_glitch_move(move):
		return false
	defeated_persistent_enemies.append(GLITCH_MOVE_PREFIX + move)
	for n in range(1, GameData.GLITCH_LEVELS.size()):
		var moves: Array = GameData.GLITCH_LEVELS[n].get("moves", [])
		if moves.is_empty() or glitch_level() >= n or glitch_level() < n - 1:
			continue
		if moves.all(func(m: String) -> bool: return defeated_persistent_enemies.has(GLITCH_MOVE_PREFIX + m)):
			learn_glitch(n)
	military_changed.emit()
	return true

## The glitch moves the MC knows with their keys, for the inventory, such as
## "C Evade  X Combo  Z Repeat  G Phase Strike  hold F Ground Trap  Y Ground Wave
## B Ground Wall"; "" if none.
func glitch_moves_text() -> String:
	var parts := []
	for pair: Array in [["evade", "C Evade"], ["combo", "X Combo"], ["repeat", "Z Repeat"], ["phase_strike", "G Phase Strike"], ["ground_trap", "hold F Ground Trap"], ["ground_wave", "Y Ground Wave"], ["ground_wall", "B Ground Wall"]]:
		if knows_glitch_move(String(pair[0])):
			parts.append(pair[1])
	return "  ".join(parts)

## Dalibor's thanks when Opto joins the party on Skamp: more max health,
## once (SKAMP_THANKS_FLAG).
func give_skamp_thanks() -> bool:
	if defeated_persistent_enemies.has(SKAMP_THANKS_FLAG):
		return false
	defeated_persistent_enemies.append(SKAMP_THANKS_FLAG)
	# While the player is in a companion's body the MC's own health is shown
	# doubled (player_body_doubled), so the gain is doubled with it.
	_grow_max_health(GameData.SKAMP_THANKS_HEALTH * (2 if player_body_doubled() else 1))
	military_changed.emit()
	return true

## Saves from before Glitching II. Donat's Repeat drill comes after Davor's
## drills on the flight from Skamp and before the Snow Turtles. A save still
## before the Turtles simply gets the drill from Donat. A save past them
## (they hooked the Lasta) has the drill counted as done and Repeat taught on
## load, since the flight never comes back to that point. Past Opto joining
## without Dalibor's thanks, the +20 max health is given once.
func _catch_up_old_save() -> void:
	if defeated_persistent_enemies.has("skamp_opto_joined") and not defeated_persistent_enemies.has(SKAMP_THANKS_FLAG):
		defeated_persistent_enemies.append(SKAMP_THANKS_FLAG)
		max_health += GameData.SKAMP_THANKS_HEALTH
		health = mini(max_health, health + GameData.SKAMP_THANKS_HEALTH)
	var past_turtles := defeated_persistent_enemies.has("skamp_flight_turtles_hooked") or defeated_persistent_enemies.has("skamp_flight_turtles_done")
	if past_turtles and not defeated_persistent_enemies.has(REPEAT_DRILL_FLAG):
		defeated_persistent_enemies.append(REPEAT_DRILL_FLAG)
		learn_glitch_move("repeat")

const PHOENIX_TRAINING_REWARD_FLAG := "phoenix_training_health_reward"
const PHOENIX_MC_HEALTH_BONUS := 30
## Opto has half his autonomous health while controlled: this gives +30 then.
const PHOENIX_OPTO_HEALTH_BONUS := 60

func complete_phoenix_training() -> bool:
	if defeated_persistent_enemies.has(PHOENIX_TRAINING_REWARD_FLAG):
		return false
	defeated_persistent_enemies.append(PHOENIX_TRAINING_REWARD_FLAG)
	_grow_max_health(PHOENIX_MC_HEALTH_BONUS * (2 if player_body_doubled() else 1))
	var opto := opto_node()
	if opto != null and opto.has_method("grow_to_full_health"):
		opto.grow_to_full_health()
	military_changed.emit()
	return true

func davor_drills_done() -> bool:
	return defeated_persistent_enemies.has(DAVOR_DRILLS_FLAG)

## Davor's drills on the Lasta: more max health, and from then on
## faster walking and quicker attacks (move_speed_scale, attack_speed_scale).
## Happens once.
func complete_davor_drills() -> bool:
	if davor_drills_done():
		return false
	defeated_persistent_enemies.append(DAVOR_DRILLS_FLAG)
	_grow_max_health(GameData.DAVOR_DRILL_HEALTH)
	military_changed.emit()
	return true

## How much faster the MC walks after Davor's drills.
func move_speed_scale() -> float:
	return GameData.DAVOR_DRILL_SPEED_SCALE if davor_drills_done() else 1.0

## How much quicker the MC attacks after Davor's drills; the attack cooldown is
## divided by it.
func attack_speed_scale() -> float:
	return GameData.DAVOR_DRILL_ATTACK_SPEED_SCALE if davor_drills_done() else 1.0

## The hit that Tvrdium armor sends back to a melee attacker: a quarter of the
## raw damage before armor, at least 1.
static func tvrdium_return(damage: int) -> int:
	return maxi(1, roundi(damage * TVRDIUM_RETURN_SHARE))

## The node that struck from `source`: a body in `group` standing within 1 px
## of it. Melee attackers pass their own position as the source of a hit, so
## this finds them; a projectile's position matches nobody. A zero source never
## matches, which is how a returned hit marks itself as not to be returned again.
static func tvrdium_attacker(tree: SceneTree, source: Vector2, groups: Array) -> Node2D:
	if tree == null or source == Vector2.ZERO:
		return null
	for group in groups:
		for candidate in tree.get_nodes_in_group(group):
			if candidate is Node2D and is_instance_valid(candidate) and candidate.has_method("take_damage") and (candidate as Node2D).global_position.distance_to(source) <= 1.0:
				return candidate
	return null

func hacker_defeated() -> bool:
	for enemy_id in defeated_persistent_enemies:
		if enemy_id.begins_with("hacker_"):
			return true
	return false

func _clear_paprika_hacker_defeats() -> void:
	for enemy_id in defeated_persistent_enemies.duplicate():
		if enemy_id.begins_with("hacker_"):
			defeated_persistent_enemies.erase(enemy_id)


func team_planet(job_id: String) -> String:
	if PAPRIKA_TEAM_IDS.has(job_id):
		return "paprika"
	if BRUDET_TEAM_IDS.has(job_id):
		return "brudet"
	return ""

func team_recruit_region(job_id: String) -> String:
	return "south" if job_id == ROAD_JOB else ("north" if job_id == CAMP_JOB else "brudet")

func recruit_villager(villager_id: String, position: Vector2) -> bool:
	if team_job_id.is_empty() or not active_jobs.has(team_job_id) or current_planet != team_planet(team_job_id) or squad_deployed or squad_recruits.size() >= 2 or squad_recruits.has(villager_id) or not _valid_recruit_id(villager_id, current_planet):
		return false
	if current_planet == "paprika" and _paprika_recruit_region(villager_id) != team_recruit_region(team_job_id):
		return false
	squad_recruits.append(villager_id)
	squad_members[villager_id] = {
		"health": 24, "max_health": 24, "weapon": "militia_club", "armor": "",
		"order": "follow", "position": [position.x, position.y],
		"hold_position": [position.x, position.y], "recover_until": 0.0,
	}
	squad_changed.emit()
	return true

func dismiss_recruit(villager_id: String) -> bool:
	if squad_deployed or not squad_recruits.has(villager_id):
		return false
	squad_recruits.erase(villager_id)
	squad_members.erase(villager_id)
	squad_changed.emit()
	return true

func deploy_squad() -> bool:
	if team_job_id.is_empty() or not active_jobs.has(team_job_id) or current_planet != team_planet(team_job_id) or squad_deployed or squad_recruits.size() != 2:
		return false
	squad_deployed = true
	squad_changed.emit()
	notify("Squad assembled. Lead them to the forest bandit camp." if team_job_id == CAMP_JOB else "Squad assembled. Follow the mission markers and clear the targets.")
	return true

func set_controlled_member(member_id: String) -> bool:
	if member_id != "player":
		if not squad_deployed or not squad_recruits.has(member_id) or recruit_recovering(member_id):
			return false
	if controlled_member_id == member_id:
		return true
	controlled_member_id = member_id
	squad_changed.emit()
	return true

func set_squad_order(member_id: String, order: String, at: Vector2) -> bool:
	if not squad_deployed or not SQUAD_ORDERS.has(order) or (member_id != "player" and not squad_recruits.has(member_id)):
		return false
	if member_id == "player":
		player_order = order
		player_hold_position = [at.x, at.y]
	else:
		var member: Dictionary = squad_members[member_id]
		member["order"] = order
		member["hold_position"] = [at.x, at.y]
		squad_members[member_id] = member
	squad_changed.emit()
	return true

func recruit_recovering(villager_id: String) -> bool:
	var member: Dictionary = squad_members.get(villager_id, {})
	return int(member.get("health", 1)) <= 0 or float(member.get("recover_until", 0.0)) > play_seconds

func damage_recruit(villager_id: String, raw_damage: int) -> bool:
	if not squad_deployed or not squad_recruits.has(villager_id) or recruit_recovering(villager_id):
		return false
	var member: Dictionary = squad_members[villager_id]
	var protection := int(GameData.item(String(member.get("armor", ""))).get("protection", 0))
	var applied := GameData.armored_damage(raw_damage, protection)
	if applied == 0:
		return false
	member["health"] = maxi(0, int(member["health"]) - applied)
	if int(member["health"]) == 0:
		member["recover_until"] = play_seconds + RECOVERY_SECONDS
		member["order"] = "follow"
		if controlled_member_id == villager_id:
			controlled_member_id = "player"
		notify("%s is recovering in the city." % villager_id if current_planet == "brudet" else "%s is recovering in the village." % villager_id)
	squad_members[villager_id] = member
	squad_changed.emit()
	return true

func equip_recruit(villager_id: String, slot: String, item_id: String) -> bool:
	if not squad_recruits.has(villager_id) or not slot in ["weapon", "armor"]:
		return false
	if not item_id.is_empty() and String(GameData.item(item_id).get("kind", "")) != slot:
		return false
	if slot == "weapon" and item_id.is_empty():
		item_id = "militia_club"
	var member: Dictionary = squad_members[villager_id]
	if member[slot] == item_id:
		return true
	if item_id != "militia_club" and not item_id.is_empty() and reserved_item_count(item_id) >= int(inventory.get(item_id, 0)):
		if int(inventory.get(item_id, 0)) <= 0 or equipment.get(slot, "") != item_id:
			notify("Each equipped item needs its own inventory copy.")
			return false
		equipment[slot] = ""
		equipment_changed.emit()
	member[slot] = item_id
	squad_members[villager_id] = member
	squad_changed.emit()
	inventory_changed.emit()
	return true

func reserved_item_count(item_id: String) -> int:
	var count := 0
	for equipped in equipment.values():
		if equipped == item_id:
			count += 1
	for villager_id in squad_recruits:
		for slot in ["weapon", "armor"]:
			if squad_members[villager_id][slot] == item_id:
				count += 1
	return count

func record_camp_defeat(enemy_id: String) -> bool:
	if not squad_deployed or team_job_id != CAMP_JOB or not active_jobs.has(CAMP_JOB) or not CAMP_IDS.has(enemy_id) or camp_defeated_ids.has(enemy_id):
		return false
	camp_defeated_ids.append(enemy_id)
	if not defeated_persistent_enemies.has(enemy_id):
		defeated_persistent_enemies.append(enemy_id)
	active_jobs[CAMP_JOB] = camp_defeated_ids.size()
	job_changed.emit()
	if active_job_ready(CAMP_JOB):
		notify("Camp cleared. Return to the northern mercenary center for your reward.")
	return true

func record_road_defeat(enemy_id: String) -> bool:
	if not squad_deployed or team_job_id != ROAD_JOB or not active_jobs.has(ROAD_JOB) or not ROAD_IDS.has(enemy_id) or team_defeated_ids.has(enemy_id):
		return false
	team_defeated_ids.append(enemy_id)
	active_jobs[ROAD_JOB] = team_defeated_ids.size()
	job_changed.emit()
	if active_job_ready(ROAD_JOB):
		notify("Road cleared. Return to the first-village mercenary center for your reward.")
	return true

func record_solo_hacker_defeat(enemy_id: String) -> bool:
	if enemy_id != BRUDET_SOLO_HACKER_ID or current_planet != "brudet" or not active_jobs.has(BRUDET_SOLO_HACKER_JOB) or not team_job_id.is_empty() or active_job_ready(BRUDET_SOLO_HACKER_JOB):
		return false
	active_jobs[BRUDET_SOLO_HACKER_JOB] = 1
	job_changed.emit()
	notify("Teleporting hacker defeated. Return to Brudet Town Hall for your reward.")
	return true


func record_team_defeat(enemy_id: String) -> bool:
	if not squad_deployed or not BRUDET_TEAM_IDS.has(team_job_id) or not active_jobs.has(team_job_id):
		return false
	if not BRUDET_TEAM_IDS[team_job_id].has(enemy_id) or team_defeated_ids.has(enemy_id):
		return false
	team_defeated_ids.append(enemy_id)
	active_jobs[team_job_id] = team_defeated_ids.size()
	job_changed.emit()
	if active_job_ready(team_job_id):
		notify("Cleanup complete. Return to Brudet Town Hall for your reward.")
	return true

func _release_squad() -> void:
	team_job_id = ""
	team_defeated_ids.clear()
	legacy_camp_roster = false
	squad_deployed = false
	squad_recruits.clear()
	squad_members.clear()
	controlled_member_id = "player"
	player_order = "follow"
	player_hold_position = [0.0, 0.0]
	squad_changed.emit()

func _valid_recruit_id(villager_id: String, planet: String) -> bool:
	var parts := villager_id.split("_")
	if planet == "brudet":
		if parts.size() != 4 or parts[0] != "villager" or parts[1] != "river" or not String(parts[2]).is_valid_int() or not String(parts[3]).is_valid_int():
			return false
		var index := int(parts[2])
		return index >= 1 and index <= 30 and parts[2] == "%02d" % index and int(parts[3]) == index + 44
	if planet != "paprika" or parts.size() != 2 or not String(parts[1]).is_valid_int():
		return false
	if parts[0] == "resident":
		return int(parts[1]) >= 0 and int(parts[1]) <= 25 and parts[1] == "%02d" % int(parts[1])
	var object_id := int(parts[1])
	return object_id >= 37 and object_id <= 50 and parts[0] == "villager%d" % ((object_id - 37) % 6 + 1)

func _paprika_recruit_region(villager_id: String) -> String:
	if not _valid_recruit_id(villager_id, "paprika"):
		return ""
	if villager_id.begins_with("resident_") and villager_id != "resident_00":
		return "north"
	return "south"

func accept_job(job_id: String) -> bool:
	var definition := GameData.job(job_id)
	if definition.is_empty():
		return false
	if job_id == "brudet_hacker_team":
		notify("That squad mission is no longer offered. Ask for the solo hacker bounty instead.")
		return false
	if bool(definition.get("team", false)) and (not team_job_id.is_empty() or active_jobs.has(BRUDET_SOLO_HACKER_JOB) or current_planet != team_planet(job_id)):
		notify("Finish or abandon your current solo hacker or squad mission first." if not team_job_id.is_empty() or active_jobs.has(BRUDET_SOLO_HACKER_JOB) else "This squad mission belongs on another planet.")
		return false
	if job_id == BRUDET_SOLO_HACKER_JOB and (current_planet != "brudet" or not team_job_id.is_empty()):
		notify("Visit Brudet without an active squad mission for the solo hacker bounty.")
		return false
	if job_id == CAMP_JOB and not camp_unlocked:
		notify("Clear the marked forest road zombies and claim that reward to unlock the bandit camp mission.")
		return false
	if job_id == "hacker_bounty" and not completed_unique_jobs.has(CAMP_JOB) and not active_jobs.has(job_id):
		notify("Claim the bandit camp reward before accepting the hacker bounty.")
		return false
	if active_jobs.has(job_id):
		notify("That job is already active.")
		return false
	if not bool(definition.get("repeatable", false)) and completed_unique_jobs.has(job_id):
		notify("That job is already complete.")
		return false
	if job_id == "hacker_bounty":
		_clear_paprika_hacker_defeats()
	active_jobs[job_id] = 0
	tracked_job_id = job_id
	if bool(definition.get("team", false)):
		team_job_id = job_id
		team_defeated_ids.clear()
	job_changed.emit()
	var hint := String(definition.get("location_hint", ""))
	notify("Accepted: %s. %s" % [definition["name"], hint] if not hint.is_empty() else "Accepted: %s" % definition["name"])
	return true

func track_job(job_id: String) -> bool:
	if not active_jobs.has(job_id):
		return false
	tracked_job_id = job_id
	job_changed.emit()
	notify("Tracking: %s" % GameData.job(job_id).get("name", job_id))
	return true

func abandon_job(job_id: String = "") -> void:
	var selected := job_id if not job_id.is_empty() else tracked_job_id
	if not active_jobs.has(selected):
		return
	if selected == team_job_id:
		if squad_deployed:
			notify("The squad mission cannot be abandoned after deployment.")
			return
		_release_squad()
		if selected == CAMP_JOB:
			camp_defeated_ids.clear()
	if selected == "hacker_bounty":
		_clear_paprika_hacker_defeats()
	active_jobs.erase(selected)
	if tracked_job_id == selected:
		tracked_job_id = String(active_jobs.keys()[0]) if not active_jobs.is_empty() else ""
	job_changed.emit()
	notify("Job abandoned: %s" % GameData.job(selected).get("name", selected))

func record_event(event_name: String, amount: int = 1) -> bool:
	if current_planet == "station" or event_name in ["camp_bandit_defeated", "team_target_defeated"] or amount <= 0:
		return false
	var matched := false
	for job_id: String in active_jobs.keys():
		var definition := GameData.job(job_id)
		if String(definition.get("event", "")) != event_name or job_id == BRUDET_SOLO_HACKER_JOB:
			continue
		if (definition.get("issuer", "") in ["mercenary", "north_mercenary"] and current_planet != "paprika") or (definition.get("issuer", "") == "river_town_hall" and current_planet != "brudet"):
			continue
		matched = true
		var target := int(definition.get("target", 1))
		var before := int(active_jobs[job_id])
		active_jobs[job_id] = mini(target, before + amount)
		if before < target and int(active_jobs[job_id]) >= target:
			notify("%s complete. Return for your reward." % definition["name"])
	if matched:
		job_changed.emit()
	return matched

func active_job_ready(job_id: String = "") -> bool:
	var selected := job_id if not job_id.is_empty() else tracked_job_id
	if not active_jobs.has(selected):
		return false
	return int(active_jobs[selected]) >= int(GameData.job(selected).get("target", 1))

func claim_job(issuer: String, job_id: String = "") -> bool:
	var selected := job_id if not job_id.is_empty() else tracked_job_id
	var expected_ids: Array = PAPRIKA_TEAM_IDS.get(selected, BRUDET_TEAM_IDS.get(selected, []))
	var defeated_count := camp_defeated_ids.size() if selected == CAMP_JOB else team_defeated_ids.size()
	if not active_job_ready(selected) or (selected == team_job_id and (not squad_deployed or defeated_count != expected_ids.size())):
		notify("The job is not ready to claim.")
		return false
	var definition := GameData.job(selected)
	if String(definition.get("issuer", "")) != issuer:
		notify("Return to the place that issued this job.")
		return false
	var reward := int(definition.get("reward", 0))
	if not bool(definition.get("repeatable", false)):
		completed_unique_jobs.append(selected)
	active_jobs.erase(selected)
	if tracked_job_id == selected:
		tracked_job_id = String(active_jobs.keys()[0]) if not active_jobs.is_empty() else ""
	if selected == team_job_id:
		_release_squad()
	if selected == ROAD_JOB:
		camp_unlocked = true
	add_gold(reward)
	job_changed.emit()
	notify("%s: %d gold earned." % [definition["name"], reward])
	return true

func job_summary(job_id: String = "") -> String:
	var selected := job_id if not job_id.is_empty() else tracked_job_id
	if not active_jobs.has(selected):
		return "No active job"
	var definition := GameData.job(selected)
	return "%s  %d/%d (%d active)" % [definition.get("name", selected), int(active_jobs[selected]), int(definition.get("target", 1)), active_jobs.size()]

func mark_field_harvested(field_id: String) -> void:
	field_regrowth[field_id] = GameData.FIELD_REGROWTH_SECONDS

func field_is_ready(field_id: String) -> bool:
	return not field_regrowth.has(field_id)

func field_seconds_remaining(field_id: String) -> float:
	return float(field_regrowth.get(field_id, 0.0))

func notify(message: String) -> void:
	notification_requested.emit(message)

## `announce` false keeps the "Game saved." banner off the screen (a story step
## that saves while something is on screen); failures are still announced.
func save_game(announce: bool = true) -> bool:
	if current_planet == "station" and current_area == "barracks":
		military_barracks_position = [player_position.x, player_position.y]
	else:
		planet_positions[current_planet] = [player_position.x, player_position.y]
	var data := {
		"schema": SAVE_SCHEMA,
		"current_planet": current_planet,
		"planet_positions": planet_positions,
		"current_area": current_area,
		"military_barracks_position": military_barracks_position,
		"military_stage": military_stage,
		"military_storage": military_storage,
		"iskra_storage": iskra_storage,
		"lasta_storage": lasta_storage,
		"lasta_damage": lasta_damage,
		"lasta_parts": lasta_parts,
		"iskra_gang_state": iskra_gang_state,
		"dijkhaven_position": dijkhaven_position,
		"touch_position": touch_position,
		"oliver_position": oliver_position,
		"bugbeard_health": bugbeard_health,
		"cruiser_locker": cruiser_locker,
		"iskra_investigation_state": iskra_investigation_state,
		"military_stored_equipment": military_stored_equipment,
		"military_meal_credits": military_meal_credits,
		"military_cannon_hits": military_cannon_hits,
		"military_trap_progress": military_trap_progress,
		"military_cannon_round_active": military_cannon_round_active,
		"davor_health": capture_davor_health(),
		"donat_health": capture_companion_health("donat"),
		"olgra_health": capture_companion_health("olgra"),
		"opto_health": capture_opto_health(),
		"military_cannon_phase": military_cannon_phase,
		"military_trap_round_active": military_trap_round_active,
		"military_trap_equipped": military_trap_equipped,
		"military_trap_mine_position": military_trap_mine_position,
		"health": _saved_health().x,
		"max_health": _saved_health().y,
		"potion_health": potion_health,
		"gold": gold,
		"inventory": inventory,
		"equipment": equipment,
		"selected_arrows": selected_arrows,
		"active_jobs": active_jobs,
		"tracked_job_id": tracked_job_id,
		"completed_unique_jobs": completed_unique_jobs,
		"camp_unlocked": camp_unlocked,
		"player_position": [player_position.x, player_position.y],
		"field_regrowth": field_regrowth,
		"defeated_persistent_enemies": defeated_persistent_enemies,
		"play_seconds": play_seconds,
		"fishing_ready_at": fishing_ready_at,
		"squad_recruits": squad_recruits,
		"squad_members": squad_members,
		"squad_deployed": squad_deployed,
		"controlled_member_id": controlled_member_id,
		"player_order": player_order,
		"player_hold_position": player_hold_position,
		"camp_defeated_ids": camp_defeated_ids,
		"team_job_id": team_job_id,
		"team_defeated_ids": team_defeated_ids,
		"legacy_camp_roster": legacy_camp_roster,
	}
	var json_text := JSON.stringify(data, "\t")
	var temp_path := SAVE_PATH + ".tmp"
	var file := FileAccess.open(temp_path, FileAccess.WRITE)
	if file == null:
		notify("Could not write the save file.")
		save_finished.emit(false)
		return false
	file.store_string(json_text)
	file.flush()
	file.close()
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(temp_path))
	if not _valid_save(parsed):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(temp_path))
		notify("Save validation failed.")
		save_finished.emit(false)
		return false
	var global_save := ProjectSettings.globalize_path(SAVE_PATH)
	var global_backup := ProjectSettings.globalize_path(SAVE_BACKUP_PATH)
	var global_temp := ProjectSettings.globalize_path(temp_path)
	var had_primary := FileAccess.file_exists(SAVE_PATH)
	if had_primary:
		if FileAccess.file_exists(SAVE_BACKUP_PATH) and DirAccess.remove_absolute(global_backup) != OK:
			notify("Could not replace the backup save.")
			save_finished.emit(false)
			return false
		if DirAccess.rename_absolute(global_save, global_backup) != OK:
			notify("Could not preserve the previous save.")
			save_finished.emit(false)
			return false
	var success := DirAccess.rename_absolute(global_temp, global_save) == OK
	if not success and had_primary:
		DirAccess.rename_absolute(global_backup, global_save)
	if announce or not success:
		notify("Game saved." if success else "Could not finish saving the game.")
	save_finished.emit(success)
	return success

func _migrate_old_paprika_layout(data: Dictionary) -> Dictionary:
	var migrated := data.duplicate(true)
	if int(migrated["schema"]) >= PLANET_SAVE_SCHEMA:
		var positions: Dictionary = migrated["planet_positions"]
		positions["paprika"] = _migrate_old_paprika_point(positions["paprika"])
	if int(migrated["schema"]) < PLANET_SAVE_SCHEMA or String(migrated.get("current_planet", "paprika")) == "paprika":
		migrated["player_position"] = _migrate_old_paprika_point(migrated["player_position"])
	if int(migrated["schema"]) >= SQUAD_SAVE_SCHEMA:
		for villager_id in migrated["squad_members"]:
			var member: Dictionary = migrated["squad_members"][villager_id]
			member["position"] = _migrate_old_paprika_point(member["position"])
			member["hold_position"] = _migrate_old_paprika_point(member["hold_position"])
		migrated["player_hold_position"] = _migrate_old_paprika_point(migrated["player_hold_position"])
	var timers: Dictionary = {}
	for field_id in migrated["field_regrowth"]:
		var new_id := String(field_id)
		var parts := new_id.split(":")
		if parts.size() == 3 and parts[0] == "paprika" and parts[1].is_valid_int() and parts[2].is_valid_int() and int(parts[2]) >= PAPRIKA_OLD_SOUTH_ROW:
			new_id = "paprika:%s:%d" % [parts[1], int(parts[2]) + PAPRIKA_FIELD_ROW_SHIFT]
		timers[new_id] = migrated["field_regrowth"][field_id]
	migrated["field_regrowth"] = timers
	return migrated

func _migrate_old_paprika_point(point: Array) -> Array:
	var x := float(point[0])
	var y := float(point[1])
	# Players could stand beside the old work-office door just above the inserted rows.
	var near_old_work_office := x >= 712.0 and x <= 808.0 and y >= 330.0 and y < PAPRIKA_OLD_SOUTH_Y
	return [x, y + PAPRIKA_LAYOUT_SHIFT] if y >= PAPRIKA_OLD_SOUTH_Y or near_old_work_office else point.duplicate()

## Loads the quick save, or the save file at `path` (the start screen's Load list).
func load_game(path: String = "") -> bool:
	var source := path if path != "" else SAVE_PATH
	if not FileAccess.file_exists(source):
		source = SAVE_BACKUP_PATH
	if not FileAccess.file_exists(source):
		notify("No save file exists yet.")
		return false
	var data = JSON.parse_string(FileAccess.get_file_as_string(source))
	if not _valid_save(data) and FileAccess.file_exists(SAVE_BACKUP_PATH):
		data = JSON.parse_string(FileAccess.get_file_as_string(SAVE_BACKUP_PATH))
	if not _valid_save(data):
		notify("The save file is invalid.")
		return false
	if int(data["schema"]) < PAPRIKA_LAYOUT_SCHEMA:
		data = _migrate_old_paprika_layout(data)
	# The loaded numbers are undoubled; the bodies of the old world no longer count.
	_controlled_bodies.clear()
	max_health = maxi(1, int(data.get("max_health", GameData.STARTING_MAX_HEALTH)))
	var saved_military_stage := String(data.get("military_stage", "none"))
	if saved_military_stage == "graduated":
		max_health = maxi(max_health, GRADUATED_MAX_HEALTH)
	elif MILITARY_STAGES.find(saved_military_stage) >= MILITARY_STAGES.find("range"):
		max_health = maxi(max_health, SQUAD_BOUT_MAX_HEALTH)
	health = clampi(int(data.get("health", max_health)), 0, max_health)
	potion_health = clampi(int(data.get("potion_health", 0)), 0, GameData.LIFE_POTION_HEALTH)
	gold = maxi(0, int(data.get("gold", 0)))
	inventory = data.get("inventory", {"stick": 1}).duplicate(true)
	for item_id in inventory:
		inventory[item_id] = int(inventory[item_id])
	equipment = data.get("equipment", {"weapon": "stick", "armor": "", "clothing": ""}).duplicate(true)
	selected_arrows = String(data.get("selected_arrows", BASIC_ARROW))
	active_jobs.clear()
	if int(data.get("schema", -1)) == 1:
		var legacy_job := String(data.get("active_job_id", ""))
		if not legacy_job.is_empty():
			active_jobs[legacy_job] = int(data.get("active_job_progress", 0))
		tracked_job_id = legacy_job
	else:
		for job_id in data.get("active_jobs", {}):
			active_jobs[job_id] = int(data["active_jobs"][job_id])
		tracked_job_id = String(data.get("tracked_job_id", ""))
	completed_unique_jobs.clear()
	for job_id in data.get("completed_unique_jobs", []):
		completed_unique_jobs.append(String(job_id))
	var pos: Array = data.get("player_position", [320, 220])
	player_position = Vector2(float(pos[0]), float(pos[1])) if pos.size() >= 2 else Vector2(320, 220)
	current_planet = String(data.get("current_planet", "paprika"))
	planet_positions = data.get("planet_positions", {"paprika": [player_position.x, player_position.y], "brudet": [BRUDET_ARRIVAL.x, BRUDET_ARRIVAL.y]}).duplicate(true)
	if int(data["schema"]) < STATION_SAVE_SCHEMA:
		planet_positions["station"] = [MILITARY_ARRIVAL.x, MILITARY_ARRIVAL.y]
	if int(data["schema"]) < ARTICHOKE_SAVE_SCHEMA:
		planet_positions["artichoke"] = [ARTICHOKE_ARRIVAL.x, ARTICHOKE_ARRIVAL.y]
	if int(data["schema"]) < POMIDOR_SAVE_SCHEMA:
		planet_positions["pomidor"] = [POMIDOR_ARRIVAL.x, POMIDOR_ARRIVAL.y]
	if int(data["schema"]) < EMBASSY_SAVE_SCHEMA:
		planet_positions["chvarak"] = [CHVARAK_ARRIVAL.x, CHVARAK_ARRIVAL.y]
		planet_positions["engineeria"] = [ENGINEERIA_ARRIVAL.x, ENGINEERIA_ARRIVAL.y]
	if int(data["schema"]) < SKOLJKA_SAVE_SCHEMA:
		planet_positions["skoljka"] = [SKOLJKA_ARRIVAL.x, SKOLJKA_ARRIVAL.y]
	if int(data["schema"]) < ISKRA_SAVE_SCHEMA:
		planet_positions["iskra"] = [ISKRA_ARRIVAL.x, ISKRA_ARRIVAL.y]
	if int(data["schema"]) < OTPORNIK_SAVE_SCHEMA:
		planet_positions["otpornik"] = [OTPORNIK_ARRIVAL.x, OTPORNIK_ARRIVAL.y]
	if int(data["schema"]) < ROCK_SAVE_SCHEMA:
		planet_positions["rock"] = [ROCK_ARRIVAL.x, ROCK_ARRIVAL.y]
	if int(data["schema"]) < SMOKVA_SAVE_SCHEMA:
		planet_positions["smokva"] = [SMOKVA_ARRIVAL.x, SMOKVA_ARRIVAL.y]
	if int(data["schema"]) < BAVARIN_SAVE_SCHEMA:
		planet_positions["bavarin"] = [BAVARIN_ARRIVAL.x, BAVARIN_ARRIVAL.y]
	if int(data["schema"]) < SKAMP_SAVE_SCHEMA:
		planet_positions["skamp"] = [SKAMP_ARRIVAL.x, SKAMP_ARRIVAL.y]
	if int(data["schema"]) < AMBAR_SAVE_SCHEMA:
		planet_positions["ambar"] = [AMBAR_ARRIVAL.x, AMBAR_ARRIVAL.y]
	if int(data["schema"]) < PHOENIX_SAVE_SCHEMA:
		planet_positions["phoenix"] = [PHOENIX_ARRIVAL.x, PHOENIX_ARRIVAL.y]
	if int(data["schema"]) < TRANSFER_SAVE_SCHEMA:
		planet_positions["transfer_station"] = [TRANSFER_ARRIVAL.x, TRANSFER_ARRIVAL.y]
	if int(data["schema"]) < ROCK77_SAVE_SCHEMA:
		planet_positions["rock77"] = [ROCK77_ARRIVAL.x, ROCK77_ARRIVAL.y]
	if int(data["schema"]) < LEDOMAT_SAVE_SCHEMA:
		planet_positions["ledomat"] = [LEDOMAT_ARRIVAL.x, LEDOMAT_ARRIVAL.y]
	if int(data["schema"]) < SKRAPA_SAVE_SCHEMA:
		planet_positions["skrapa"] = [SKRAPA_ARRIVAL.x, SKRAPA_ARRIVAL.y]
	if int(data["schema"]) < KALAFAT_SAVE_SCHEMA:
		planet_positions["kalafat"] = [KALAFAT_ARRIVAL.x, KALAFAT_ARRIVAL.y]
	current_area = String(data.get("current_area", "exterior"))
	military_barracks_position = data.get("military_barracks_position", [MILITARY_BARRACKS_ARRIVAL.x, MILITARY_BARRACKS_ARRIVAL.y]).duplicate()
	military_stage = String(data.get("military_stage", "none"))
	military_storage = data.get("military_storage", {}).duplicate(true)
	for item_id in military_storage:
		military_storage[item_id] = int(military_storage[item_id])
	iskra_gang_state = data.get("iskra_gang_state", {}).duplicate(true)
	dijkhaven_position = data["dijkhaven_position"].duplicate() if _valid_point(data.get("dijkhaven_position", null)) else []
	oliver_position = data["oliver_position"].duplicate() if _valid_point(data.get("oliver_position", null)) else []
	touch_position = data["touch_position"].duplicate() if _valid_point(data.get("touch_position", null)) else []
	bugbeard_health = int(data.get("bugbeard_health", -1))
	cruiser_locker = _valid_locker(data.get("cruiser_locker", {}))
	iskra_investigation_state = data.get("iskra_investigation_state", {}).duplicate(true)
	davor_health = int(data.get("davor_health", -1))
	donat_health = int(data.get("donat_health", -1))
	olgra_health = int(data.get("olgra_health", -1))
	opto_health = int(data.get("opto_health", -1))
	var loaded_davor := davor_node()
	if loaded_davor != null:
		apply_davor_health(loaded_davor)
	iskra_storage = data.get("iskra_storage", {}).duplicate(true)
	for item_id in iskra_storage:
		iskra_storage[item_id] = int(iskra_storage[item_id])
	lasta_storage = data.get("lasta_storage", {}).duplicate(true)
	for item_id in lasta_storage:
		lasta_storage[item_id] = int(lasta_storage[item_id])
	lasta_damage = int(data.get("lasta_damage", 0))
	lasta_parts.clear()
	for part_id in data.get("lasta_parts", []):
		lasta_parts.append(String(part_id))
	military_stored_equipment = data.get("military_stored_equipment", {"weapon": "", "armor": "", "clothing": ""}).duplicate(true)
	military_meal_credits = int(data.get("military_meal_credits", 0))
	military_cannon_hits.clear()
	for target_id in data.get("military_cannon_hits", []):
		military_cannon_hits.append(String(target_id))
	military_trap_progress = int(data.get("military_trap_progress", 0))
	if int(data["schema"]) >= MILITARY_ROUND_SAVE_SCHEMA:
		military_cannon_round_active = bool(data["military_cannon_round_active"])
		military_cannon_phase = String(data["military_cannon_phase"])
		military_trap_round_active = bool(data["military_trap_round_active"])
		military_trap_equipped = bool(data["military_trap_equipped"])
		military_trap_mine_position = data["military_trap_mine_position"].duplicate()
	else:
		military_cannon_round_active = false
		military_cannon_phase = "empty"
		military_trap_round_active = false
		military_trap_equipped = false
		military_trap_mine_position.clear()
	if current_area == "exterior":
		planet_positions[current_planet] = [player_position.x, player_position.y]
	field_regrowth = data.get("field_regrowth", {}).duplicate(true)
	defeated_persistent_enemies.clear()
	for enemy_id in data.get("defeated_persistent_enemies", []):
		defeated_persistent_enemies.append(String(enemy_id))
	# Saves past Opto's goodbye on Skamp from before Davor's training on the
	# flight to Smokva was in the game count the training as done.
	if defeated_persistent_enemies.has("skamp_farewell") and not defeated_persistent_enemies.has("skamp_flight_started"):
		for flag: String in ["skamp_flight_started", "skamp_flight_seen", "skamp_flight_moving_shield_done", "skamp_flight_two_rings_done", "skamp_flight_golden_armor_done", "skamp_flight_trained", "skamp_flight_done"]:
			defeated_persistent_enemies.append(flag)
	# The Snow Turtles board the Lasta on that flight, before she lands. A save
	# that landed before their fight was in the game goes back on board, in
	# flight, with the training done, and meets them there.
	if defeated_persistent_enemies.has("skamp_flight_done") and not defeated_persistent_enemies.has("skamp_flight_turtles_done"):
		defeated_persistent_enemies.erase("skamp_flight_done")
	_catch_up_old_save()
	camp_unlocked = bool(data["camp_unlocked"]) if int(data["schema"]) >= CAMP_UNLOCK_SAVE_SCHEMA else (hacker_defeated() or active_jobs.has(CAMP_JOB) or completed_unique_jobs.has(CAMP_JOB))
	play_seconds = maxf(0.0, float(data.get("play_seconds", 0.0)))
	fishing_ready_at = float(data.get("fishing_ready_at", 0.0))
	squad_recruits.clear()
	for villager_id in data.get("squad_recruits", []):
		squad_recruits.append(String(villager_id))
	squad_members = data.get("squad_members", {}).duplicate(true)
	squad_deployed = bool(data.get("squad_deployed", false))
	controlled_member_id = String(data.get("controlled_member_id", "player"))
	player_order = String(data.get("player_order", "follow"))
	player_hold_position = data.get("player_hold_position", [0.0, 0.0]).duplicate()
	camp_defeated_ids.clear()
	for enemy_id in data.get("camp_defeated_ids", []):
		camp_defeated_ids.append(String(enemy_id))
	team_job_id = String(data.get("team_job_id", CAMP_JOB if active_jobs.has(CAMP_JOB) else ""))
	team_defeated_ids.clear()
	for enemy_id in data.get("team_defeated_ids", []):
		team_defeated_ids.append(String(enemy_id))
	legacy_camp_roster = bool(data.get("legacy_camp_roster", false))
	if int(data["schema"]) < BRUDET_TEAM_SAVE_SCHEMA and current_planet == "brudet" and not squad_recruits.is_empty():
		_release_squad()
		team_job_id = CAMP_JOB if active_jobs.has(CAMP_JOB) else ""
	if int(data["schema"]) < PAPRIKA_LOCAL_RECRUIT_SCHEMA and team_job_id == CAMP_JOB and current_planet == "paprika":
		for villager_id in squad_recruits.duplicate():
			if _paprika_recruit_region(villager_id) == "north":
				continue
			if squad_deployed:
				legacy_camp_roster = true
			else:
				squad_recruits.erase(villager_id)
				squad_members.erase(villager_id)
	_emit_all()
	notify("Game loaded.")
	return true

func _valid_save(data: Variant) -> bool:
	if not data is Dictionary:
		return false
	var schema = data.get("schema", -1)
	if not _is_number(schema) or float(schema) != float(int(schema)) or int(schema) not in [1, 2, SQUAD_SAVE_SCHEMA, PLANET_SAVE_SCHEMA, PAPRIKA_LAYOUT_SCHEMA, BRUDET_TEAM_SAVE_SCHEMA, PAPRIKA_LOCAL_RECRUIT_SCHEMA, CAMP_UNLOCK_SAVE_SCHEMA, STATION_SAVE_SCHEMA, MILITARY_ROUND_SAVE_SCHEMA, ARTICHOKE_SAVE_SCHEMA, POMIDOR_SAVE_SCHEMA, EMBASSY_SAVE_SCHEMA, SKOLJKA_SAVE_SCHEMA, ISKRA_SAVE_SCHEMA, OTPORNIK_SAVE_SCHEMA, ROCK_SAVE_SCHEMA, SMOKVA_SAVE_SCHEMA, BAVARIN_SAVE_SCHEMA, SKAMP_SAVE_SCHEMA, AMBAR_SAVE_SCHEMA, PHOENIX_SAVE_SCHEMA, ROCK77_SAVE_SCHEMA, TRANSFER_SAVE_SCHEMA, LEDOMAT_SAVE_SCHEMA, SKRAPA_SAVE_SCHEMA, KALAFAT_SAVE_SCHEMA]:
		return false
	schema = int(schema)
	var item_counts = data.get("inventory", null)
	var gear = data.get("equipment", null)
	var location = data.get("player_position", null)
	var timers = data.get("field_regrowth", null)
	if not item_counts is Dictionary or not gear is Dictionary or not location is Array or not timers is Dictionary:
		return false
	if location.size() != 2 or not _is_number(location[0]) or not _is_number(location[1]):
		return false
	if schema >= PLANET_SAVE_SCHEMA:
		var planet = data.get("current_planet", null)
		var positions = data.get("planet_positions", null)
		var allowed_planets: Array = PLANETS if schema >= KALAFAT_SAVE_SCHEMA else SKRAPA_PLANETS if schema >= SKRAPA_SAVE_SCHEMA else LEDOMAT_PLANETS if schema >= LEDOMAT_SAVE_SCHEMA else TRANSFER_PLANETS if schema >= TRANSFER_SAVE_SCHEMA else ROCK77_PLANETS if schema >= ROCK77_SAVE_SCHEMA else PHOENIX_PLANETS if schema >= PHOENIX_SAVE_SCHEMA else AMBAR_PLANETS if schema >= AMBAR_SAVE_SCHEMA else SKAMP_PLANETS if schema >= SKAMP_SAVE_SCHEMA else BAVARIN_PLANETS if schema >= BAVARIN_SAVE_SCHEMA else SMOKVA_PLANETS if schema >= SMOKVA_SAVE_SCHEMA else ROCK_PLANETS if schema >= ROCK_SAVE_SCHEMA else OTPORNIK_PLANETS if schema >= OTPORNIK_SAVE_SCHEMA else ISKRA_PLANETS if schema >= ISKRA_SAVE_SCHEMA else SKOLJKA_PLANETS if schema >= SKOLJKA_SAVE_SCHEMA else EMBASSY_PLANETS if schema >= EMBASSY_SAVE_SCHEMA else POMIDOR_PLANETS if schema >= POMIDOR_SAVE_SCHEMA else ARTICHOKE_PLANETS if schema >= ARTICHOKE_SAVE_SCHEMA else STATION_PLANETS if schema >= STATION_SAVE_SCHEMA else LEGACY_PLANETS
		if not planet is String or not allowed_planets.has(planet) or not positions is Dictionary or positions.size() != allowed_planets.size():
			return false
		for planet_id in allowed_planets:
			if not positions.has(planet_id) or not _valid_point(positions[planet_id]):
				return false
		if schema < BRUDET_TEAM_SAVE_SCHEMA and planet == "brudet" and data.get("squad_deployed", false):
			return false
		var fishing_time = data.get("fishing_ready_at", null)
		if not _is_number(fishing_time) or float(fishing_time) < 0.0:
			return false
	for number_field in ["health", "max_health", "gold", "play_seconds"]:
		if not _is_number(data.get(number_field, null)) or float(data[number_field]) < 0.0:
			return false
	if float(data["max_health"]) < 1.0 or float(data["health"]) > float(data["max_health"]):
		return false
	if data.has("potion_health") and (not _is_number(data["potion_health"]) or float(data["potion_health"]) < 0.0 or float(data["potion_health"]) > GameData.LIFE_POTION_HEALTH):
		return false
	for item_id in item_counts:
		if not GameData.ITEMS.has(item_id) or not _is_number(item_counts[item_id]) or float(item_counts[item_id]) < 0.0:
			return false
		if schema >= STATION_SAVE_SCHEMA and float(item_counts[item_id]) != float(int(item_counts[item_id])):
			return false
	var saved_arrows = data.get("selected_arrows", BASIC_ARROW)
	if not saved_arrows is String or not ARROWS.has(saved_arrows) or (saved_arrows != BASIC_ARROW and int(item_counts.get(saved_arrows, 0)) <= 0):
		return false
	for slot in ["weapon", "armor", "clothing"]:
		var equipped = gear.get(slot, null)
		if not equipped is String or (not equipped.is_empty() and (not GameData.ITEMS.has(equipped) or int(item_counts.get(equipped, 0)) < 1)):
			return false
	var jobs: Dictionary = {}
	var tracked: String = ""
	if schema == 1:
		var legacy_job = data.get("active_job_id", null)
		var legacy_progress = data.get("active_job_progress", null)
		if not legacy_job is String or not _is_number(legacy_progress) or float(legacy_progress) < 0.0:
			return false
		if not legacy_job.is_empty():
			jobs[legacy_job] = legacy_progress
			tracked = legacy_job
		elif float(legacy_progress) != 0.0:
			return false
	else:
		var saved_jobs = data.get("active_jobs", null)
		var saved_tracking = data.get("tracked_job_id", null)
		if not saved_jobs is Dictionary or not saved_tracking is String:
			return false
		jobs = saved_jobs
		tracked = saved_tracking
	if not tracked.is_empty() and not jobs.has(tracked):
		return false
	if tracked.is_empty() and not jobs.is_empty():
		return false
	for job_id in jobs:
		var progress = jobs[job_id]
		if (schema < SQUAD_SAVE_SCHEMA and job_id == CAMP_JOB) or (schema < BRUDET_TEAM_SAVE_SCHEMA and BRUDET_TEAM_IDS.has(job_id)) or (schema < PAPRIKA_LOCAL_RECRUIT_SCHEMA and job_id == ROAD_JOB) or (schema < CAMP_UNLOCK_SAVE_SCHEMA and job_id == BRUDET_SOLO_HACKER_JOB):
			return false
		if not job_id is String or not GameData.JOBS.has(job_id) or not _is_number(progress):
			return false
		if float(progress) < 0.0 or float(progress) > float(GameData.job(job_id).get("target", 0)) or float(progress) != float(int(progress)):
			return false
	for field_id in timers:
		if not field_id is String or not _is_number(timers[field_id]) or float(timers[field_id]) < 0.0:
			return false
	var unique_jobs = data.get("completed_unique_jobs", null)
	var defeated = data.get("defeated_persistent_enemies", null)
	if not unique_jobs is Array or not defeated is Array:
		return false
	if schema >= CAMP_UNLOCK_SAVE_SCHEMA and not data.get("camp_unlocked", null) is bool:
		return false
	for completed_id in unique_jobs:
		if not completed_id is String or not GameData.JOBS.has(completed_id):
			return false
		if (schema < SQUAD_SAVE_SCHEMA and completed_id == CAMP_JOB) or (schema < CAMP_UNLOCK_SAVE_SCHEMA and completed_id == BRUDET_SOLO_HACKER_JOB):
			return false
		if jobs.has(completed_id) and not bool(GameData.job(completed_id).get("repeatable", false)):
			return false
	for enemy_id in defeated:
		if not enemy_id is String:
			return false
	if not IskraInvestigationData.valid_state(data.get("iskra_investigation_state", {})):
		return false
	var gang_state = data.get("iskra_gang_state", {})
	if not gang_state is Dictionary:
		return false
	for key in gang_state:
		if key not in ["pressure_version", "shipment_seconds", "rescue_seconds", "prisoner_a_x", "prisoner_a_y", "prisoner_b_x", "prisoner_b_y", "search_version", "search_stage", "search_wait", "search_rival_x", "search_rival_y", "search_miro_x", "search_miro_y", "search_miro_stop", "search_miro_wait", "search_fighter_health"]:
			return false
		if not _is_number(gang_state[key]) or not is_finite(float(gang_state[key])) or float(gang_state[key]) < 0.0 or float(gang_state[key]) > (75.0 if String(key).ends_with("_seconds") else 10000.0):
			return false
	var hotel_storage = data.get("iskra_storage", {})
	if not hotel_storage is Dictionary:
		return false
	if not hotel_storage.is_empty() and not defeated.has("iskra_room_rented"):
		return false
	for item_id in hotel_storage:
		var count = hotel_storage[item_id]
		if not GameData.ITEMS.has(item_id) or GameData.item(item_id).get("kind", "") == "key" or not _is_number(count):
			return false
		if float(count) <= 0.0 or float(count) != float(int(count)):
			return false
	var ship_storage = data.get("lasta_storage", {})
	if not ship_storage is Dictionary:
		return false
	for item_id in ship_storage:
		var count = ship_storage[item_id]
		if not can_store_on_lasta(String(item_id)) or not _is_number(count) or float(count) <= 0.0 or float(count) != float(int(count)):
			return false
	var hull_damage = data.get("lasta_damage", 0)
	if not _is_number(hull_damage) or float(hull_damage) < 0.0 or float(hull_damage) != float(int(hull_damage)):
		return false
	var ship_parts = data.get("lasta_parts", [])
	if not ship_parts is Array:
		return false
	for part_id in ship_parts:
		if not part_id is String or not GameData.LASTA_PARTS.has(part_id) or ship_parts.count(part_id) > 1:
			return false
	if schema >= SQUAD_SAVE_SCHEMA and not _valid_squad_save(data, jobs, item_counts, gear):
		return false
	if schema >= STATION_SAVE_SCHEMA and not _valid_military_save(data, item_counts, gear):
		return false
	return true

func _valid_military_save(data: Dictionary, item_counts: Dictionary, gear: Dictionary) -> bool:
	var schema := int(data["schema"])
	var cannon_round_active := false
	var cannon_phase := "empty"
	var trap_round_active := false
	var trap_equipped := false
	var trap_position: Array = []
	if schema >= MILITARY_ROUND_SAVE_SCHEMA:
		var saved_cannon_active = data.get("military_cannon_round_active", null)
		var saved_cannon_phase = data.get("military_cannon_phase", null)
		var saved_trap_active = data.get("military_trap_round_active", null)
		var saved_trap_equipped = data.get("military_trap_equipped", null)
		var saved_trap_position = data.get("military_trap_mine_position", null)
		if not saved_cannon_active is bool or not saved_cannon_phase is String or not saved_trap_active is bool or not saved_trap_equipped is bool or not saved_trap_position is Array:
			return false
		cannon_round_active = saved_cannon_active
		cannon_phase = saved_cannon_phase
		trap_round_active = saved_trap_active
		trap_equipped = saved_trap_equipped
		trap_position = saved_trap_position
		if not MILITARY_CANNON_PHASES.has(cannon_phase) or (not trap_position.is_empty() and not _valid_point(trap_position)):
			return false
	elif item_counts.has(MILITARY_TRAP_ITEM):
		return false
	var trap_mine_placed := not trap_position.is_empty()
	var has_held_trap_mine := item_counts.has(MILITARY_TRAP_ITEM) and int(item_counts[MILITARY_TRAP_ITEM]) == 1
	var stage = data.get("military_stage", null)
	var area = data.get("current_area", null)
	var storage = data.get("military_storage", null)
	var stored_gear = data.get("military_stored_equipment", null)
	var credits = data.get("military_meal_credits", null)
	var hits = data.get("military_cannon_hits", null)
	var trap = data.get("military_trap_progress", null)
	if not stage is String or not MILITARY_STAGES.has(stage) or not area is String or not area in ["exterior", "barracks"]:
		return false
	if not _valid_point(data.get("military_barracks_position", null)) or not storage is Dictionary or not stored_gear is Dictionary or stored_gear.size() != 3:
		return false
	if not _is_number(credits) or float(credits) != float(int(credits)) or int(credits) < 0 or not hits is Array or not _is_number(trap) or float(trap) != float(int(trap)) or int(trap) < 0 or int(trap) > MILITARY_TRAP_STEPS.size():
		return false
	var stage_index := MILITARY_STAGES.find(stage)
	var drills_done := clampi(stage_index - MILITARY_STAGES.find("run"), 0, MILITARY_DRILLS.size())
	if int(credits) > drills_done:
		return false
	if stage == "none" and (data["current_planet"] == "station" or area != "exterior"):
		return false
	if stage != "none" and stage != "graduated" and data["current_planet"] != "station":
		return false
	if area == "barracks" and data["current_planet"] != "station":
		return false
	if data["current_planet"] == "artichoke" and stage != "graduated":
		return false
	if data["current_planet"] == "pomidor" and not Array(data.get("defeated_persistent_enemies", [])).has(POMIDOR_UNLOCK_FLAG):
		return false
	if data["current_planet"] == "chvarak" and not Array(data.get("defeated_persistent_enemies", [])).has(EMBASSY_FLAG):
		return false
	if data["current_planet"] == "engineeria" and not Array(data.get("defeated_persistent_enemies", [])).has(CRASH_FLAG):
		return false
	if data["current_planet"] == "skoljka" and not Array(data.get("defeated_persistent_enemies", [])).has(PASSAGE_FLAG):
		return false
	if data["current_planet"] == "iskra" and not Array(data.get("defeated_persistent_enemies", [])).has(ISKRA_UNLOCK_FLAG):
		return false
	if data["current_planet"] == "otpornik" and not Array(data.get("defeated_persistent_enemies", [])).has(OTPORNIK_UNLOCK_FLAG):
		return false
	if data["current_planet"] == "rock" and not Array(data.get("defeated_persistent_enemies", [])).has(ROCK_UNLOCK_FLAG):
		return false
	if data["current_planet"] == "smokva" and not Array(data.get("defeated_persistent_enemies", [])).has(SMOKVA_UNLOCK_FLAG):
		return false
	if data["current_planet"] == "bavarin" and not Array(data.get("defeated_persistent_enemies", [])).has(BAVARIN_UNLOCK_FLAG):
		return false
	if data["current_planet"] == "skamp" and not Array(data.get("defeated_persistent_enemies", [])).has(SKAMP_UNLOCK_FLAG):
		return false
	if data["current_planet"] == "ambar" and not Array(data.get("defeated_persistent_enemies", [])).has(AMBAR_UNLOCK_FLAG):
		return false
	if data["current_planet"] == "phoenix" and not Array(data.get("defeated_persistent_enemies", [])).has(PHOENIX_UNLOCK_FLAG):
		return false
	if data["current_planet"] == "transfer_station" and not Array(data.get("defeated_persistent_enemies", [])).has(TRANSFER_UNLOCK_FLAG):
		return false
	if data["current_planet"] == "rock77" and not Array(data.get("defeated_persistent_enemies", [])).has(ROCK77_UNLOCK_FLAG):
		return false
	if data["current_planet"] == "ledomat" and not Array(data.get("defeated_persistent_enemies", [])).has(LEDOMAT_UNLOCK_FLAG):
		return false
	if data["current_planet"] == "skrapa" and not Array(data.get("defeated_persistent_enemies", [])).has(SKRAPA_UNLOCK_FLAG):
		return false
	if schema >= MILITARY_ROUND_SAVE_SCHEMA:
		if (not cannon_round_active and cannon_phase != "empty") or (cannon_round_active and stage != "cannon") or (stage != "cannon" and cannon_phase != "empty"):
			return false
		if (stage != "cannon" and cannon_round_active) or (trap_round_active and stage != "trap") or (stage != "trap" and (trap_round_active or trap_equipped or trap_mine_placed)):
			return false
		if trap_equipped and (not trap_round_active or trap_mine_placed or not has_held_trap_mine):
			return false
		if trap_round_active:
			if trap_mine_placed:
				if item_counts.has(MILITARY_TRAP_ITEM) or trap_equipped:
					return false
			elif not has_held_trap_mine:
				return false
		elif item_counts.has(MILITARY_TRAP_ITEM):
			return false
	if stage == "none" and (not storage.is_empty() or item_counts.has("military_uniform") or credits != 0):
		return false
	for item_id in storage:
		if item_id in ["military_uniform", MILITARY_TRAP_ITEM] or MILITARY_TRAINING_WEAPONS.has(item_id) or not GameData.ITEMS.has(item_id) or not _is_number(storage[item_id]) or float(storage[item_id]) != float(int(storage[item_id])) or int(storage[item_id]) <= 0:
			return false
	for slot in ["weapon", "armor", "clothing"]:
		var equipped = stored_gear.get(slot, null)
		if not equipped is String or MILITARY_TRAINING_WEAPONS.has(equipped) or (not equipped.is_empty() and (not GameData.ITEMS.has(equipped) or GameData.item(equipped).get("kind", "") != slot)):
			return false
		if not equipped.is_empty():
			var from_storage: bool = stage_index >= MILITARY_STAGES.find("run") and not (stage == "graduated" and storage.is_empty())
			var personal: Dictionary = storage if from_storage else item_counts
			if int(personal.get(equipped, 0)) < 1:
				return false
	if stage in ["none", "depot"] or (stage == "graduated" and storage.is_empty()):
		if stored_gear != {"weapon": "", "armor": "", "clothing": ""}:
			return false
	if stage == "depot" and (not storage.is_empty() or item_counts.has("military_uniform")):
		return false
	if stage == "barracks" and not storage.is_empty():
		return false
	if stage_index >= MILITARY_STAGES.find("barracks") and stage != "graduated":
		if int(item_counts.get("military_uniform", 0)) != 1 or gear.get("clothing", "") != "military_uniform":
			return false
	var expected_training_weapon := _military_weapon_for_stage(stage)
	if stage == "graduated" or stage_index < MILITARY_STAGES.find("run"):
		expected_training_weapon = ""
	for item_id in MILITARY_TRAINING_WEAPONS:
		if int(item_counts.get(item_id, 0)) != (1 if item_id == expected_training_weapon else 0) or (item_counts.has(item_id) and item_id != expected_training_weapon):
			return false
	if stage == "graduated" and MILITARY_TRAINING_WEAPONS.has(gear.get("weapon", "")):
		return false
	if stage_index >= MILITARY_STAGES.find("run") and stage != "graduated":
		var expected_inventory_size := 1 if expected_training_weapon.is_empty() else 2
		if schema >= MILITARY_ROUND_SAVE_SCHEMA and stage == "trap" and trap_round_active and has_held_trap_mine:
			expected_inventory_size += 1
		if item_counts.size() != expected_inventory_size or gear.get("weapon", "") != expected_training_weapon or gear.get("armor", "") != "":
			return false
	var expected_hits: int = 0 if stage_index < MILITARY_STAGES.find("cannon") else (MILITARY_CANNON_TARGETS.size() if stage_index > MILITARY_STAGES.find("cannon") else hits.size())
	if hits.size() != expected_hits or (stage == "cannon" and hits.size() >= MILITARY_CANNON_TARGETS.size()):
		return false
	var seen_hits: Dictionary = {}
	for target_id in hits:
		if not target_id is String or not MILITARY_CANNON_TARGETS.has(target_id) or seen_hits.has(target_id):
			return false
		seen_hits[target_id] = true
	if stage_index < MILITARY_STAGES.find("trap") and int(trap) != 0 or stage == "trap" and int(trap) >= MILITARY_TRAP_STEPS.size() or stage_index > MILITARY_STAGES.find("trap") and int(trap) != MILITARY_TRAP_STEPS.size():
		return false
	return true

func _valid_squad_save(data: Dictionary, jobs: Dictionary, item_counts: Dictionary, gear: Dictionary) -> bool:
	var recruits = data.get("squad_recruits", null)
	var members = data.get("squad_members", null)
	var deployed = data.get("squad_deployed", null)
	var controlled = data.get("controlled_member_id", null)
	var order = data.get("player_order", null)
	var hold = data.get("player_hold_position", null)
	var casualties = data.get("camp_defeated_ids", null)
	if not recruits is Array or not members is Dictionary or not deployed is bool or not controlled is String or not order is String or not _valid_point(hold) or not casualties is Array:
		return false
	if recruits.size() > 2 or recruits.size() != members.size() or not SQUAD_ORDERS.has(order):
		return false
	var schema := int(data["schema"])
	var team_id = data.get("team_job_id", CAMP_JOB if jobs.has(CAMP_JOB) else "")
	var team_ids = data.get("team_defeated_ids", [])
	if schema >= BRUDET_TEAM_SAVE_SCHEMA and (not team_id is String or not team_ids is Array):
		return false
	if schema >= PAPRIKA_LOCAL_RECRUIT_SCHEMA and not data.get("legacy_camp_roster", null) is bool:
		return false
	if schema >= BRUDET_TEAM_SAVE_SCHEMA:
		var active_team_jobs := 0
		for job_id in jobs:
			if bool(GameData.job(job_id).get("team", false)):
				active_team_jobs += 1
		if active_team_jobs > 1 or (not team_id.is_empty()) != (active_team_jobs == 1):
			return false
		if schema >= CAMP_UNLOCK_SAVE_SCHEMA and jobs.has(BRUDET_SOLO_HACKER_JOB) and active_team_jobs > 0:
			return false
		if not team_id.is_empty() and (not jobs.has(team_id) or not bool(GameData.job(team_id).get("team", false))):
			return false
		if not team_id.is_empty() and (deployed or not recruits.is_empty()) and String(data["current_planet"]) != team_planet(team_id):
			return false
		if deployed and (team_id.is_empty() or recruits.size() != 2):
			return false
		if team_id.is_empty() and (not recruits.is_empty() or deployed):
			return false
	else:
		if deployed and (not jobs.has(CAMP_JOB) or recruits.size() != 2):
			return false
		if not jobs.has(CAMP_JOB) and (not recruits.is_empty() or deployed):
			return false
	if schema >= PAPRIKA_LOCAL_RECRUIT_SCHEMA and bool(data["legacy_camp_roster"]) and (team_id != CAMP_JOB or not deployed):
		return false
	if jobs.has(CAMP_JOB) or data["completed_unique_jobs"].has(CAMP_JOB):
		if schema >= CAMP_UNLOCK_SAVE_SCHEMA:
			if not data["camp_unlocked"]:
				return false
		else:
			var hacker_found := false
			for enemy_id in data["defeated_persistent_enemies"]:
				if String(enemy_id).begins_with("hacker_"):
					hacker_found = true
			if not hacker_found:
				return false
	if controlled != "player" and (not deployed or not recruits.has(controlled)):
		return false
	var reserved: Dictionary = {}
	for item_id in gear.values():
		if item_id != "":
			reserved[item_id] = int(reserved.get(item_id, 0)) + 1
	for villager_id in recruits:
		if not villager_id is String or not _valid_recruit_id(villager_id, "paprika" if schema < BRUDET_TEAM_SAVE_SCHEMA else String(data["current_planet"])) or not members.has(villager_id):
			return false
		if schema >= PAPRIKA_LOCAL_RECRUIT_SCHEMA and String(data["current_planet"]) == "paprika" and _paprika_recruit_region(villager_id) != team_recruit_region(team_id) and not bool(data["legacy_camp_roster"]):
			return false
		var member = members[villager_id]
		if not member is Dictionary or not _valid_point(member.get("position", null)) or not _valid_point(member.get("hold_position", null)):
			return false
		if not _is_number(member.get("health", null)) or not _is_number(member.get("max_health", null)) or not _is_number(member.get("recover_until", null)):
			return false
		if float(member["max_health"]) < 1.0 or float(member["health"]) < 0.0 or float(member["health"]) > float(member["max_health"]) or float(member["recover_until"]) < 0.0:
			return false
		if float(member["health"]) != float(int(member["health"])) or float(member["max_health"]) != float(int(member["max_health"])):
			return false
		if (int(member["health"]) == 0 and float(member["recover_until"]) <= 0.0) or (int(member["health"]) > 0 and float(member["recover_until"]) > float(data["play_seconds"])):
			return false
		if not SQUAD_ORDERS.has(member.get("order", null)):
			return false
		for slot in ["weapon", "armor"]:
			var item_id = member.get(slot, null)
			if not item_id is String or (slot == "weapon" and item_id.is_empty()):
				return false
			if item_id == "militia_club" and slot == "weapon":
				continue
			if not item_id.is_empty():
				if String(GameData.item(item_id).get("kind", "")) != slot:
					return false
				reserved[item_id] = int(reserved.get(item_id, 0)) + 1
		if controlled == villager_id and (int(member["health"]) <= 0 or float(member["recover_until"]) > float(data["play_seconds"])):
			return false
	for item_id in reserved:
		if int(reserved[item_id]) > int(item_counts.get(item_id, 0)):
			return false
	if casualties.size() > CAMP_IDS.size() or (not jobs.has(CAMP_JOB) and not casualties.is_empty() and not data["completed_unique_jobs"].has(CAMP_JOB)):
		return false
	var seen: Dictionary = {}
	for enemy_id in casualties:
		if not enemy_id is String or not CAMP_IDS.has(enemy_id) or seen.has(enemy_id):
			return false
		seen[enemy_id] = true
	if jobs.has(CAMP_JOB) and (int(jobs[CAMP_JOB]) != casualties.size() or (not deployed and not casualties.is_empty())):
		return false
	if data["completed_unique_jobs"].has(CAMP_JOB) and casualties.size() != CAMP_IDS.size():
		return false
	for enemy_id in CAMP_IDS:
		if data["defeated_persistent_enemies"].has(enemy_id) != casualties.has(enemy_id):
			return false
	if schema >= BRUDET_TEAM_SAVE_SCHEMA:
		if team_id == CAMP_JOB or team_id.is_empty():
			if not team_ids.is_empty():
				return false
		else:
			var expected_ids: Array = BRUDET_TEAM_IDS.get(team_id, ROAD_IDS if team_id == ROAD_JOB and schema >= PAPRIKA_LOCAL_RECRUIT_SCHEMA else [])
			if expected_ids.is_empty() or team_ids.size() > expected_ids.size() or not deployed and not team_ids.is_empty():
				return false
			var seen_team: Dictionary = {}
			for enemy_id in team_ids:
				if not enemy_id is String or not expected_ids.has(enemy_id) or seen_team.has(enemy_id):
					return false
				seen_team[enemy_id] = true
			if int(jobs[team_id]) != team_ids.size():
				return false
	return true

func _valid_point(value: Variant) -> bool:
	return value is Array and value.size() == 2 and _is_number(value[0]) and _is_number(value[1])

func _is_number(value: Variant) -> bool:
	return value is int or value is float

func _emit_all() -> void:
	health_changed.emit(health, max_health)
	gold_changed.emit(gold)
	inventory_changed.emit()
	equipment_changed.emit()
	job_changed.emit()
	military_changed.emit()
