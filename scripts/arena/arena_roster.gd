class_name ArenaRoster
extends RefCounted

## Who can fight in the hacker arena, and how each one is made. Every fighter is
## the game's own actor class with its own stats and powers, set up the way its
## story fight sets it up (the world script named in each comment). Changes for
## the arena:
##   - every Enemy is `relentless`, so it chases across the whole deck instead
##     of patrolling near where it started (the basic Hacker and Phase Hacker are
##     not relentless in the story);
##   - the companions are given the order "hunt" with no hunt area, so they go
##     for the nearest opponent wherever it is; they are never controlled, so
##     Davor keeps his full health (RaidSoldier.halve_when_controlled only
##     halves it while the player is in his body);
##   - Opto has his trained powers (practising);
##   - every Enemy's persistent id starts with "story_", so a beaten one is
##     freed instead of coming back after Enemy.RESPAWN_SECONDS.
##
## The MC's id carries his weapon and loadout: "mc:iron_spear" is the "now"
## loadout, "mc:bronze_spear:early" the early one. Plain "mc" is the MC with
## DEFAULT_MC_WEAPON. His health, Brine, drills, Glitching and armor come from
## the loadout (mc_loadout, apply_loadout).

const PARROT_ART := "res://assets/art/smokva/hackers/parrot_%s.png"
const DONAT_ART := "res://assets/art/smokva/donat.png"
const DAVOR_ART := "res://assets/art/engineeria/davor.png"
const OPTO_ART := "res://assets/art/skamp/opto.png"
const ROCK_ART := "res://assets/art/rock/%s.png"
const HACKER_ART := "res://assets/art/hacker.png"
const ROKO_SCRIPT := "res://scripts/actors/iskra_investigation_enemy.gd"
const ROKO_ART := "res://assets/art/iskra/investigation/npcs/pelican_hacker.png"
const ROKO_STATS := {"name": "Roko — Pelican Hacker", "level": 10, "max_health": 480, "damage": 30, "speed": 76.0, "armor": 3, "reward": 0, "event": ""}
const MC_ART := "res://art/concepts/source/player.png"
const MC_PICKER_ART := "res://assets/art/player_plain.png"

## The weapons the MC can be given, in the order Left/Right cycles them. The
## sword, spear and bow are the best of each kind the MC carries by Skamp (the
## Iron Sword from the shops, his Iron Spear and his Service Bow); the Tvrdium
## Sword is in GameData.ITEMS, though no story step gives it to the MC yet.
const MC_WEAPONS := ["iron_sword", "iron_spear", "service_bow", "tvrdium_sword"]
const DEFAULT_MC_WEAPON := "iron_sword"
## The weapons of the early loadout: the bronze and wooden ones from the shops.
const EARLY_WEAPONS := ["bronze_sword", "bronze_spear", "bronze_bow", "wood_sword", "wood_spear", "wood_bow"]
## The MC's loadouts, in the order L cycles them: "now" is the save's MC in the
## window (the reference MC without a save, and always in batch runs), "early"
## is the MC before Brine, the drills and Glitching.
const MC_LEVELS := ["now", "early"]
const EARLY_MAX_HEALTH := 100
const EARLY_ARMOR := "bronze_armor"

## Every fighter of the batch's one-on-one round robin, in table order. The MC
## fights once with each of the sword, spear and bow, in each loadout.
const FIGHTERS := ["luster", "puffa", "ruff",
	"scoot", "snoot", "burrow", "flaps",
	"pumpoo", "sandro", "fidger", "carrotnose", "shelly",
	"roko", "pyjama", "jumpsuit", "hacker", "phase_hacker", "zvonko", "mladen", "cena", "pjeskers", "flasta",
	"donat_duel", "donat", "davor", "opto", "mc:iron_sword", "mc:iron_spear", "mc:service_bow",
	"mc:bronze_sword:early", "mc:bronze_spear:early", "mc:bronze_bow:early"]
const NAMES := {
	"luster": "Luster", "puffa": "Puffa", "ruff": "Ruff",
	"scoot": "Scoot", "snoot": "Snoot", "burrow": "Burrow", "flaps": "Flaps",
	"pumpoo": "Pumpoo", "sandro": "Sandro", "fidger": "Fidger", "carrotnose": "Mr. CarrotNose", "shelly": "Shelly",
	"roko": "Roko", "pyjama": "Pyjama Hacker", "jumpsuit": "Jumpsuit Hacker", "hacker": "Hacker", "phase_hacker": "Phase Hacker",
	"zvonko": "Zvonko", "mladen": "Mladen", "cena": "Cena", "pjeskers": "Colonel Pjeskers", "flasta": "Flasta",
	"donat_duel": "Donat (duel)", "donat": "Donat", "davor": "Davor", "opto": "Opto", "mc": "MC",
}
## Short names for the picker's cells.
const SHORT_NAMES := {"carrotnose": "CarrotNose", "pyjama": "Pyjama", "jumpsuit": "Jumpsuit", "phase_hacker": "Phase H.", "pjeskers": "Pjeskers", "donat_duel": "Donat duel"}
const POWERS := {
	"luster": "bolt ring", "puffa": "dash", "ruff": "split, decoy",
	"scoot": "hype ring", "snoot": "peck flurry", "burrow": "digs under", "flaps": "glide, eggs, glitch",
	"pumpoo": "ice jet", "sandro": "mind control, disguise", "fidger": "spin", "carrotnose": "snowmen, snowballs", "shelly": "circle run",
	"roko": "tar, phase jump", "pyjama": "strike", "jumpsuit": "strike", "hacker": "quick strike", "phase_hacker": "phase jump",
	"zvonko": "club throws, bow", "mladen": "seal, rule book",
	"cena": "invisible, ignores armor", "pjeskers": "cooks, heals allies, traps", "flasta": "rage, pink echo, second form",
	"donat_duel": "slash, glitch dash, evade", "donat": "slash, glitch", "davor": "sword, leap", "opto": "rings, shield, gold armor",
}
const GROUPS := {
	"parrots": ["luster", "puffa", "ruff"],
	"kiwis": ["scoot", "snoot", "burrow", "flaps"],
	"turtles": ["pumpoo", "sandro", "fidger", "carrotnose", "shelly"],
	"squad": ["davor", "donat", "opto", "mc"],
	"admins": ["zvonko", "mladen"],
	"sokoli": ["cena", "pjeskers", "flasta"],
}
const GROUP_ORDER := ["parrots", "kiwis", "turtles", "squad", "admins", "sokoli"]
const GROUP_NAMES := {"parrots": "Purple Parrots", "kiwis": "Bordeu Kiwis", "turtles": "Snow Turtles", "squad": "Lastans", "admins": "Dvornik's Admins", "sokoli": "Sokoli"}
## The picker's rows. Donat in his duel is in the squad's row, after the companions.
const PICKER_ROWS := [
	["LASTANS", ["mc", "donat", "davor", "opto", "donat_duel"]],
	["PARROTS", ["luster", "puffa", "ruff"]],
	["KIWIS", ["scoot", "snoot", "burrow", "flaps"]],
	["TURTLES", ["pumpoo", "sandro", "fidger", "carrotnose", "shelly"]],
	["OTHERS", ["roko", "pyjama", "jumpsuit", "hacker", "phase_hacker"]],
	["ADMINS", ["zvonko", "mladen"]],
	["SOKOLI", ["cena", "pjeskers", "flasta"]],
]
## Fighters of the party's side (Player and the companions).
const PARTY := ["donat", "davor", "opto", "mc"]
## Companion health, armor and speed as SkampWorld._sync_party sets them, and Opto's from OptoFighter.
const COMPANION_HEALTH := {"donat": 320, "davor": 260, "opto": OptoFighter.MAX_HEALTH_OPTO}

## Where the "now" loadout came from, set by mc_loadout: "save" or "reference".
static var mc_source := "reference"
## Each loadout's GameState values: flags (Brine, drills, Glitching), max_health,
## armor, arrows and arrow_count. Set by mc_loadout.
static var _levels := {}

## Davor in Dvornik's Elite Armor (GameState.wear_elite_armor). Plain "davor"
## is Davor without it; Left/Right on his slot switches between the two.
const ELITE_DAVOR := "davor:elite"

static func is_elite_davor(id: String) -> bool:
	return id == ELITE_DAVOR

## "mc:iron_spear" -> "mc"; any other id is returned as it is.
static func base_id(id: String) -> String:
	return id.get_slice(":", 0)

static func mc_weapon(id: String) -> String:
	return id.get_slice(":", 1) if ":" in id else DEFAULT_MC_WEAPON

static func mc_level(id: String) -> String:
	return id.get_slice(":", 2) if id.count(":") >= 2 else "now"

static func with_weapon(weapon: String, level: String = "now") -> String:
	return "mc:" + weapon + ("" if level == "now" else ":" + level)

static func weapons_for(level: String) -> Array:
	return EARLY_WEAPONS if level == "early" else MC_WEAPONS

static func is_mc(id: String) -> bool:
	return base_id(id) == "mc"

static func display_name(id: String) -> String:
	if GROUPS.has(id):
		return String(GROUP_NAMES[id])
	if "+" in id:
		var names := PackedStringArray()
		for part in id.split("+"):
			names.append(display_name(part))
		return " + ".join(names)
	if is_elite_davor(id):
		return "Elite Davor"
	if is_mc(id) and ":" in id:
		var weapon := String(GameData.item(mc_weapon(id)).get("name", mc_weapon(id)))
		return "MC (%s)" % weapon if mc_level(id) == "now" else "MC %s (%s)" % [mc_level(id), weapon]
	return String(NAMES.get(id, id))

static func short_name(id: String) -> String:
	return String(SHORT_NAMES.get(base_id(id), NAMES.get(base_id(id), id)))

static func members(id: String) -> Array:
	if GROUPS.has(id):
		return (GROUPS[id] as Array).duplicate()
	if "+" in id:
		return Array(id.split("+"))
	return [id]

## True when the two sides can fight: neither is empty, nobody is on both, and
## there is at most one MC (there is only one GameState).
static func can_fight(side_a: Array, side_b: Array) -> bool:
	if side_a.is_empty() or side_b.is_empty():
		return false
	var seen := {}
	var mcs := 0
	for id: String in side_a + side_b:
		var key := base_id(id)
		if seen.has(key):
			return false
		seen[key] = true
		if key == "mc":
			mcs += 1
	return mcs <= 1

## The sprite for the picker.
static func picker_art(id: String) -> String:
	match base_id(id):
		"luster", "puffa", "ruff":
			return PARROT_ART % base_id(id)
		"scoot", "snoot", "burrow", "flaps":
			return SkampKiwi.ART % base_id(id)
		"pumpoo", "sandro", "fidger", "carrotnose", "shelly":
			return SnowTurtle.ART % base_id(id)
		"roko":
			return ROKO_ART
		"pyjama":
			return ROCK_ART % "hacker"
		"jumpsuit":
			return ROCK_ART % "hacker_trooper"
		"hacker", "phase_hacker":
			return HACKER_ART
		"donat", "donat_duel":
			return DONAT_ART
		"davor":
			return GameState.DAVOR_ARMORED_ART if is_elite_davor(id) else DAVOR_ART
		"opto":
			return OPTO_ART
		"zvonko", "mladen":
			return KizaruAdmin.ART % base_id(id)
		"cena":
			return CenaBoss.ART
		"pjeskers":
			return PjeskersBoss.ART
		"flasta":
			return FlastaBoss.ART
	return MC_PICKER_ART

## A short line for a picker slot: level, health and main powers.
static func stat_line(id: String) -> String:
	var key := base_id(id)
	if key == "mc":
		var level: Dictionary = _levels.get(mc_level(id), {})
		var flags: Array = level.get("flags", [])
		var parts := PackedStringArray(["HP %d" % int(level.get("max_health", GameState.max_health))])
		if flags.has(GameState.BRINE_FLAG):
			parts.append("Brine")
		parts.append("glitch" if flags.any(func(flag: String) -> bool: return flag.begins_with("glitch_level_")) else "no glitch")
		parts.append(String(GameData.item(String(level.get("armor", ""))).get("name", "no armor")))
		return "  ".join(parts)
	if is_elite_davor(id):
		var elite := GameData.item("elite_armor")
		return "HP %d  armor %d  %s" % [int(COMPANION_HEALTH[key]) + int(elite.get("health_bonus", 0)), int(elite.get("protection", 0)), POWERS.get(key, "")]
	if COMPANION_HEALTH.has(key):
		return "HP %d  %s" % [int(COMPANION_HEALTH[key]), POWERS.get(key, "")]
	var enemy_id := _enemy_id(key)
	var data := GameData.enemy(enemy_id)
	var level := int(data.get("level", 0))
	var health := int(data.get("max_health", 0))
	if key == "roko":
		level = int(ROKO_STATS["level"])
		health = int(ROKO_STATS["max_health"])
	return "Lv%d HP %d  %s" % [level, health, POWERS.get(key, "")]

static func _enemy_id(key: String) -> String:
	match key:
		"luster", "puffa", "ruff":
			return "parrot_" + key
		"scoot", "snoot", "burrow", "flaps":
			return "kiwi_" + key
		"pumpoo", "sandro", "fidger", "carrotnose", "shelly":
			return "turtle_" + key
		"pyjama":
			return "void_hacker"
		"jumpsuit":
			return "hacker_trooper"
		"zvonko", "mladen":
			return "admin_" + key
	return key

## Works out the MC's two loadouts and sets up the "now" one in GameState, in
## memory only (the arena never saves).
## "now": with `use_save` and a save on disk, the save is read (never written)
## for his maximum health, Brine, Davor's drills, the Glitching he has learned,
## his armor and his arrows. Otherwise, and always in batch runs and tests, he
## is the reference MC: the MC as he arrives at Skamp in the story (the Skamp
## saves): 100 health (28 from graduating, 52 from Brine, 20 from Davor's
## drills), Brine, the drills, Glitching I (Evade and Combo), Iron Armor and
## plain arrows.
## "early": 100 health, no Brine, no drills, no Glitching, Bronze Armor, plain
## arrows, and a bronze or wooden weapon.
## The weapon is set per fight (spawn).
static func mc_loadout(use_save: bool) -> void:
	var data := {}
	if use_save and FileAccess.file_exists(GameState.SAVE_PATH):
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(GameState.SAVE_PATH))
		if parsed is Dictionary:
			data = parsed
	var now := {"flags": [GameState.BRINE_FLAG, GameState.DAVOR_DRILLS_FLAG, "glitch_level_1"],
		"max_health": GameState.GRADUATED_MAX_HEALTH + GameState.BRINE_MAX_HEALTH_BONUS + GameData.DAVOR_DRILL_HEALTH,
		"armor": "iron_armor", "arrows": GameState.BASIC_ARROW, "arrow_count": 0}
	mc_source = "reference"
	if not data.is_empty():
		mc_source = "save"
		var flags := []
		for flag in data.get("defeated_persistent_enemies", []):
			if _is_mc_flag(String(flag)):
				flags.append(flag)
		var gear: Dictionary = data.get("equipment", {}) if data.get("equipment", {}) is Dictionary else {}
		var inventory: Dictionary = data.get("inventory", {}) if data.get("inventory", {}) is Dictionary else {}
		var arrows := String(data.get("selected_arrows", GameState.BASIC_ARROW))
		now = {"flags": flags, "max_health": maxi(1, int(data.get("max_health", GameState.max_health))),
			"armor": String(gear.get("armor", "")), "arrows": arrows, "arrow_count": int(inventory.get(arrows, 0))}
	_levels = {"now": now, "early": {"flags": [], "max_health": EARLY_MAX_HEALTH, "armor": EARLY_ARMOR,
		"arrows": GameState.BASIC_ARROW, "arrow_count": 0}}
	apply_loadout("now")
	GameState.equipment["weapon"] = DEFAULT_MC_WEAPON

static func _is_mc_flag(flag: String) -> bool:
	return flag == GameState.BRINE_FLAG or flag == GameState.DAVOR_DRILLS_FLAG or flag.begins_with("glitch_level_")

## Puts a loadout's values into GameState (in memory) and gives the MC full health.
static func apply_loadout(level_id: String) -> void:
	if _levels.is_empty():
		mc_loadout(false)
	var level: Dictionary = _levels.get(level_id, _levels["now"])
	var flags: Array = []
	for flag in GameState.defeated_persistent_enemies:
		if not _is_mc_flag(String(flag)):
			flags.append(flag)
	flags.append_array(level["flags"])
	GameState.defeated_persistent_enemies.assign(flags)
	GameState.max_health = int(level["max_health"])
	GameState.equipment["armor"] = String(level["armor"])
	GameState.selected_arrows = String(level["arrows"])
	if String(level["arrows"]) != GameState.BASIC_ARROW:
		GameState.inventory[String(level["arrows"])] = int(level["arrow_count"])
	GameState.potion_health = 0
	GameState.restore_health()

## The weapon the save has equipped, when it is one of MC_WEAPONS; else the default.
static func saved_weapon() -> String:
	if mc_source == "save" and FileAccess.file_exists(GameState.SAVE_PATH):
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(GameState.SAVE_PATH))
		if parsed is Dictionary and parsed.get("equipment", {}) is Dictionary:
			var weapon := String(parsed["equipment"].get("weapon", ""))
			if weapon in MC_WEAPONS:
				return weapon
	return DEFAULT_MC_WEAPON

## Makes fighter `id` for `team` at `at`, registers it with the world's teams and
## adds it to the world. `tag` keeps the persistent ids (and so each actor's
## random numbers) different from one round to the next.
static func spawn(world: ArenaWorld, id: String, team: int, at: Vector2, tag: String) -> Node2D:
	var key := base_id(id)
	var sid := "story_arena_%s_%s" % [tag, key]
	var node: Node2D
	match key:
		"luster", "puffa", "ruff":
			# SmokvaWorld._parrots_enter
			var parrot := SmokvaBrawler.new()
			parrot.configure("parrot_" + key, PARROT_ART % key, at, sid)
			parrot.relentless = true
			node = parrot
		"scoot", "snoot", "burrow", "flaps":
			# SkampWorld: SkampKiwi.create
			var kiwi := SkampKiwi.new()
			kiwi.configure("kiwi_" + key, SkampKiwi.ART % key, at, sid)
			node = kiwi
		"pumpoo", "sandro", "fidger", "carrotnose", "shelly":
			# SmokvaWorld.start_turtle_fight: SnowTurtle.create
			var turtle := SnowTurtle.new()
			turtle.configure("turtle_" + key, SnowTurtle.ART % key, at, sid)
			if key == "pumpoo":
				# The deck has no standpipe; he refills on his own side of it.
				turtle.refill_point = world.walkable(Vector2(at.x, ArenaWorld.CENTRE.y))
			node = turtle
		"roko":
			# IskraInvestigationEncounters._spawn_enemy
			var roko: Enemy = load(ROKO_SCRIPT).new()
			roko.set("actor_id", "pelican_hacker")
			roko.set("encounter_id", "arena")
			roko.set("encounter_bounds", ArenaWorld.DECK.grow(8.0))
			roko.set("mode", "attack")
			roko.relentless = true
			roko.guard_radius = ArenaWorld.DECK.size.length()
			roko.configure("phase_hacker", ROKO_ART, at, sid)
			roko.definition.merge(ROKO_STATS, true)
			roko.max_health = int(roko.definition["max_health"])
			roko.health = roko.max_health
			node = roko
		"pyjama", "jumpsuit":
			# SpaceRockWorld: the two hackers on R-7
			var rock := Enemy.new()
			rock.configure(_enemy_id(key), ROCK_ART % ("hacker" if key == "pyjama" else "hacker_trooper"), at, sid)
			rock.relentless = true
			node = rock
		"hacker", "phase_hacker":
			# GameWorld._spawn_enemy (Paprika)
			var hacker := Enemy.new()
			hacker.configure(key, HACKER_ART, at, sid)
			hacker.relentless = true
			node = hacker
		"zvonko", "mladen":
			# SmokvaWorld on the Kizaru's bridge: KizaruAdmin.create. Two Admins
			# on one team are paired by pair_admins after the team is made.
			var admin := KizaruAdmin.create(key, at, sid)
			var teams := world.teams
			admin.opposes = func(body: Node) -> bool: return teams.team_of(body) >= 0 and teams.team_of(body) != teams.team_of(admin)
			node = admin
		"cena", "pjeskers", "flasta":
			# AmbarWorld._make_foe, as in the ballroom (escape_share 0: no running off)
			var sokol: SokolEnemy
			if key == "cena":
				sokol = CenaBoss.new()
				sokol.configure(key, CenaBoss.ART, at, sid)
			elif key == "flasta":
				sokol = FlastaBoss.new()
				sokol.configure(key, FlastaBoss.ART, at, sid)
			else:
				var pjeskers := PjeskersBoss.new()
				pjeskers.configure(key, PjeskersBoss.ART, at, sid)
				pjeskers.hold_at = Vector2.ZERO
				# The deck has no stoves; he cooks on his own side of it.
				pjeskers.stove = world.walkable(Vector2(at.x, ArenaWorld.CENTRE.y))
				sokol = pjeskers
			sokol.relentless = true
			sokol.escape_share = 0.0
			node = sokol
		"donat_duel":
			# SmokvaWorld.start_duel
			var duel := SmokvaBrawler.new()
			duel.configure("donat_duel", DONAT_ART, at, sid)
			duel.relentless = true
			node = duel
		"donat":
			# SkampWorld._sync_party: Donat as a companion
			var donat := DonatFighter.new()
			donat.configure("donat", "Donat", DONAT_ART, at, "sword", 0, world)
			donat.max_health = int(COMPANION_HEALTH["donat"])
			donat.health = donat.max_health
			donat.armor = 3
			donat.speed = 92.0
			donat.strike_damage = int(GameData.enemy("donat_duel").get("damage", 28))
			donat.strike_cooldown = 1.1
			donat.hunt(Vector2.INF, at, "hunt")
			node = donat
		"davor":
			# SkampWorld._sync_party: Davor as a companion
			var davor := RaidSoldier.new()
			davor.configure("davor", "Davor", DAVOR_ART, at, "sword", 1, world)
			davor.max_health = int(COMPANION_HEALTH["davor"])
			davor.health = davor.max_health
			davor.halve_when_controlled = true
			davor.speed = 100.0
			davor.strike_damage = 30
			davor.strike_cooldown = 0.6
			davor.follow_sight = 140.0
			davor.can_leap = true
			# Elite Davor: in Dvornik's Elite Armor (6 armor, +200 health, +15 attack).
			if is_elite_davor(id):
				GameState.wear_elite_armor(davor)
			davor.hunt(Vector2.INF, at, "hunt")
			node = davor
		"opto":
			# SkampWorld: OptoFighter.create, with the powers from the Skamp flight drills
			var opto := OptoFighter.create(world, at, 2)
			opto.practising = true
			opto.hunt(Vector2.INF, at, "hunt")
			node = opto
		"mc":
			apply_loadout(mc_level(id))
			GameState.equipment["weapon"] = mc_weapon(id)
			var mc := Player.new()
			mc.configure(MC_ART, at, Rect2(Vector2.ZERO, world.tiled_loader.map_size))
			mc.respawn_position = ArenaWorld.OFF_DECK
			mc.respawn_location_name = "the arena"
			node = mc
		_:
			push_error("Unknown arena fighter: " + id)
			return null
	node.name = "%s_team%d" % [String(NAMES[key]).replace(" ", "").replace(".", "").replace("(", "_").replace(")", ""), team]
	world.teams.register(node, team, true, display_name(id) if key == "mc" else String(NAMES[key]), id)
	world.actors_root.add_child(node)
	if node is RaidSoldier:
		(node as RaidSoldier)._refresh_health_bar()
	if node is Player:
		_ready_mc(world, node as Player)
	return node

static func _ready_mc(world: ArenaWorld, mc: Player) -> void:
	var camera := mc.get_node_or_null("Camera") as Camera2D
	if camera != null:
		camera.enabled = false
	mc.set_process_unhandled_input(false)
	GameState.potion_health = 0
	GameState.restore_health()
	mc.glitch_meter = mc.glitch_meter_max()
	world.teams.mc = mc
	world.teams.mc_beaten = false
	world.mc_ai = ArenaMcAi.new()
	world.use_mc(mc)
	# A knock-out sends the MC to his respawn point with full health; in the
	# arena that is the end of his fight.
	mc.respawned.connect(func() -> void:
		world.teams.mc_beaten = true
		mc.visible = false
		mc.collision_layer = 0
		mc.velocity = Vector2.ZERO
		mc.process_mode = Node.PROCESS_MODE_DISABLED)
