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
## Dvornik without his gold armor (the Krpa coat) fights at about level 12 in
## the arena: health and damage near the other level-12 fighters (the Sleeper,
## Donat's duel, Burrow), about four fifths of his level-15 damage.
const DVORNIK_PLAIN_STATS := {"level": 12, "max_health": 600, "damage": 24, "throw_damage": 24, "dash_damage": 21, "explode_damage": 26,
	"bolt_damage": 12, "curve_damage": 18, "armor": 4}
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
## window (the reference MC without a save, and always in batch runs),
## "cruiser" is the MC as he leaves Greblo's cruiser, with ArenaMcGroundAi, which
## uses Glitching III, "breecia" the MC in the Breecia arc after Gregorio's
## training (the same health, moves and armor, with the older ArenaMcAi), "early"
## is the MC before Brine, the drills and Glitching.
const MC_LEVELS := ["now", "cruiser", "breecia", "early"]
## The Breecia MC's health: the reference MC's 100, Dalibor's thanks on Skamp
## and the reward for Gregorio's training in Phoenix.
static func breecia_max_health() -> int:
	return GameState.GRADUATED_MAX_HEALTH + GameState.BRINE_MAX_HEALTH_BONUS + GameData.DAVOR_DRILL_HEALTH + GameData.SKAMP_THANKS_HEALTH + GameState.PHOENIX_MC_HEALTH_BONUS
## The MC's level in the arena, beside the other fighters' levels. The game
## itself gives the MC no level; this is only for the picker and the seeding.
const MC_LEVEL := 14
## Opto's level from the cruiser onward, shown in the picker; it changes no stats.
const CRUISER_OPTO_LEVEL := 17
const EARLY_MAX_HEALTH := 100
const EARLY_ARMOR := "bronze_armor"

## Every fighter of the batch's one-on-one round robin, in table order. The MC
## fights once with each of the sword, spear and bow, in each loadout.
const FIGHTERS := ["luster", "puffa", "ruff",
	"scoot", "snoot", "burrow", "flaps",
	"pumpoo", "sandro", "fidger", "carrotnose", "shelly",
	"roko", "pyjama", "jumpsuit", "hacker", "phase_hacker", "zvonko", "mladen", "dvornik_plain", "cena", "pjeskers", "flasta",
	"stipki", "bojko", "malko", "bailiff", "two_tone", "sleeper", "sevina", "hank", "raja", "zeravica",
	"donat_duel", "donat", "davor", "opto", "olgra", "mc:iron_sword", "mc:iron_spear", "mc:service_bow",
	"mc:bronze_sword:early", "mc:bronze_spear:early", "mc:bronze_bow:early"]
const NAMES := {
	"luster": "Luster", "puffa": "Puffa", "ruff": "Ruff",
	"scoot": "Scoot", "snoot": "Snoot", "burrow": "Burrow", "flaps": "Flaps",
	"pumpoo": "Pumpoo", "sandro": "Sandro", "fidger": "Fidger", "carrotnose": "Mr. CarrotNose", "shelly": "Shelly",
	"roko": "Roko", "pyjama": "Pyjama Hacker", "jumpsuit": "Jumpsuit Hacker", "hacker": "Hacker", "phase_hacker": "Phase Hacker",
	"zvonko": "Zvonko", "mladen": "Mladen", "dvornik_plain": "Dvornik (no armor)", "cena": "Cena", "pjeskers": "Colonel Pjeskers", "flasta": "Flasta",
	"stipki": "Štipki", "bojko": "Bojko", "malko": "Malko", "bailiff": "The Bailiff", "two_tone": "Two-Tone", "sleeper": "The Sleeper", "sevina": "Sevina",
	"hank": "Hank", "raja": "Raja", "zeravica": "Žeravica",
	"donat_duel": "Donat (duel)", "donat": "Donat", "davor": "Davor", "opto": "Opto", "olgra": "Olgra", "mc": "MC",
}
## Short names for the picker's cells.
const SHORT_NAMES := {"carrotnose": "CarrotNose", "pyjama": "Pyjama", "jumpsuit": "Jumpsuit", "phase_hacker": "Phase H.", "pjeskers": "Pjeskers", "donat_duel": "Donat duel", "bailiff": "Bailiff", "two_tone": "Two-Tone", "sleeper": "Sleeper", "dvornik_plain": "Dvornik"}
const POWERS := {
	"luster": "bolt ring", "puffa": "dash", "ruff": "split, decoy",
	"scoot": "hype ring", "snoot": "peck flurry", "burrow": "digs under", "flaps": "glide, eggs, glitch",
	"pumpoo": "ice jet", "sandro": "mind control, disguise", "fidger": "spin", "carrotnose": "snowmen, snowballs", "shelly": "circle run",
	"roko": "tar, phase jump", "pyjama": "strike", "jumpsuit": "strike", "hacker": "quick strike", "phase_hacker": "phase jump",
	"zvonko": "club throws, bow", "mladen": "seal, rule book",
	"dvornik_plain": "throws, gold dash, crossbow",
	"stipki": "bow burst, raised ground, leap, bura wind",
	"bojko": "lance, heavy lance, hussar wings, glitch dash",
	"malko": "broadsword, war pipes, tree throw, fake jump, jump, glitch wall",
	"cena": "invisible, ignores armor", "pjeskers": "cooks, heals allies, traps", "flasta": "rage, pink echo, second form",
	"sevina": "spear thrust and throw, spear ring, phalanx, camera strike, vault, spear field",
	"hank": "rocket fan, rocket line, star burst, barrage, evade, Hitbox Slip",
	"raja": "pounce, claw combo, roar stun, circling, tail sweep",
	"zeravica": "fire ball, fire whips, scorched ground, Fire Girl, hot air",
	"bailiff": "cuffs on a chain", "two_tone": "copies, tracks", "sleeper": "slow bubble, yawns",
	"donat_duel": "slash, glitch dash, evade", "donat": "slash, glitch", "donat_ledomat": "slash, glitch, crosscut", "davor": "sword, leap", "opto": "rings, shield, gold armor",
	"olgra": "counter, chat overflow, double repeat",
	"opto_cruiser": "shield armour, hammer, hand, rings, balls",
	"opto_storm": "rings, shield, gold armor, ball run/roll, shield link, +20%",
}
const GROUPS := {
	"parrots": ["luster", "puffa", "ruff"],
	"kiwis": ["scoot", "snoot", "burrow", "flaps"],
	"turtles": ["pumpoo", "sandro", "fidger", "carrotnose", "shelly"],
	"squad": ["davor", "donat", "opto", "mc"],
	"admins": ["zvonko", "mladen", "dvornik_plain"],
	"sokoli": ["cena", "pjeskers", "flasta"],
	"ledomat": ["bailiff", "two_tone", "sleeper"],
	"kud": ["stipki", "bojko", "malko"],
	"bugbeard": ["hank", "raja", "zeravica"],
}
const GROUP_ORDER := ["parrots", "kiwis", "turtles", "squad", "admins", "sokoli", "ledomat", "kud", "bugbeard"]
const GROUP_NAMES := {"parrots": "Purple Parrots", "kiwis": "Bordeu Kiwis", "turtles": "Snow Turtles", "squad": "Lastans", "admins": "Dvornik's Admins", "sokoli": "Sokoli", "ledomat": "Ledomat Hackers", "kud": "KUD", "bugbeard": "BugBeard's crew"}
## The picker's rows. Donat in his duel is in the squad's row, after the companions.
const PICKER_ROWS := [
	["LASTANS", ["mc", "donat", "davor", "opto", "olgra", "donat_duel"]],
	["PARROTS", ["luster", "puffa", "ruff"]],
	["KIWIS", ["scoot", "snoot", "burrow", "flaps"]],
	["TURTLES", ["pumpoo", "sandro", "fidger", "carrotnose", "shelly"]],
	["OTHERS", ["roko", "pyjama", "jumpsuit", "hacker", "phase_hacker"]],
	["ADMINS", ["zvonko", "mladen", "dvornik_plain", "sevina"]],
	["SOKOLI", ["cena", "pjeskers", "flasta"]],
	["LEDOMAT", ["bailiff", "two_tone", "sleeper"]],
	["KUD", ["stipki", "bojko", "malko"]],
	["BUGBEARD", ["hank", "raja", "zeravica"]],
]
## Fighters of the party's side (Player and the companions).
const PARTY := ["donat", "davor", "opto", "olgra", "mc"]
## Companion health, armor and speed as SkampWorld._sync_party sets them, and Opto's from OptoFighter.
const COMPANION_HEALTH := {"donat": 320, "davor": 260, "opto": OptoFighter.MAX_HEALTH_OPTO, "olgra": OlgraFighter.FULL_HEALTH}

## Where the "now" loadout came from, set by mc_loadout: "save" or "reference".
static var mc_source := "reference"
## Each loadout's GameState values: flags (Brine, drills, Glitching), max_health,
## armor, arrows and arrow_count. Set by mc_loadout.
static var _levels := {}

## Davor in Dvornik's Elite Armor (GameState.wear_elite_armor). Plain "davor"
## is Davor without it; Left/Right on his slot switches between the two.
const ELITE_DAVOR := "davor:elite"

## Dvornik in the Elite Armor, as the MC fought him on Smokva: his level-15 stats,
## the gold plate that turns blows outside his openings, cracking and wiping.
## Left/Right on his slot switches between this and the plain coat.
const ELITE_DVORNIK := "dvornik_plain:elite"

static func is_elite_dvornik(id: String) -> bool:
	return id == ELITE_DVORNIK

static func is_elite_davor(id: String) -> bool:
	return id == ELITE_DAVOR

## Opto without what he learns after the Skamp flight: no Ball Run, Ball Roll
## or Shield Link and no Gregorio training (+60 health, +20% damage, attacks
## 20% faster). He keeps the Skamp-flight powers (rings, shield, Golden Armor).
## Plain "opto" is Opto with everything he has by the storm, unless
## opto_new_powers is false (the --opto=skamp argument), which makes plain
## "opto" this version too. L on his slot in the picker switches the two.
const SKAMP_OPTO := "opto:skamp"
## The opto moves and the flag that make up the new powers.
const OPTO_NEW_MOVES := ["ball_run", "ball_roll", "shield_link"]
static var opto_new_powers := true

## Opto as he leaves Greblo's cruiser: the storm version, the power-up after
## Dvornik (+40 health, +20% damage, longer shields) and what he makes of his
## shield since the brig: Shield Armour, Hammer and Hand, 100 material in all
## (scripts/actors/opto_shapes.gd). ArenaOptoAi fights for him. Plain "opto" is this
## version while opto_cruiser is true (--opto=cruiser).
const CRUISER_OPTO := "opto:cruiser"
const CRUISER_OPTO_FLAGS := [OptoFighter.DVORNIK_FLAG, "phoenix_cruiser_cell_open", "phoenix_cruiser_hammer", "phoenix_cruiser_cage", "phoenix_cruiser_hand"]
static var opto_cruiser := false
## The versions in the order L cycles them.
const OPTO_VERSIONS := [CRUISER_OPTO, "opto:storm", SKAMP_OPTO]

## Donat after Ledomat: he has caught the captain, so +24 health, +3 strike
## damage (DonatFighter.apply_ledomat_reward) and Crosscut. Plain "donat" is
## Donat before Ledomat; L on his slot in the picker switches the two, as it
## switches the MC's loadout and Opto's version.
const LEDOMAT_DONAT := "donat:ledomat"
const LEDOMAT_DONAT_HEALTH := 24
const LEDOMAT_DONAT_DAMAGE := 3

static func is_ledomat_donat(id: String) -> bool:
	return id == LEDOMAT_DONAT

static func is_skamp_opto(id: String) -> bool:
	return id == SKAMP_OPTO or (id == "opto" and not opto_new_powers and not opto_cruiser)

static func is_cruiser_opto(id: String) -> bool:
	return id == CRUISER_OPTO or (id == "opto" and opto_cruiser)

## The full id of Opto's version: one of OPTO_VERSIONS.
static func opto_version(id: String) -> String:
	return SKAMP_OPTO if is_skamp_opto(id) else CRUISER_OPTO if is_cruiser_opto(id) else "opto:storm"

## Puts the powers of Opto's `version` (one of OPTO_VERSIONS, or "" for no
## Opto) into GameState and takes the others out. The moves and the
## training flag live in GameState, which the whole process shares, so this is
## called at the start of every fight (HackerArena.start_fight) and a fight
## never inherits the previous fight's version.
static func apply_opto_powers(version: String) -> void:
	var flags: Array = []
	for flag in GameState.defeated_persistent_enemies:
		if flag != GameState.PHOENIX_TRAINING_REWARD_FLAG and not CRUISER_OPTO_FLAGS.has(flag) and not OPTO_NEW_MOVES.has(String(flag).trim_prefix(GameState.OPTO_MOVE_PREFIX)):
			flags.append(flag)
	if version == CRUISER_OPTO:
		flags.append_array(CRUISER_OPTO_FLAGS)
	if version in [CRUISER_OPTO, "opto:storm"]:
		for move in OPTO_NEW_MOVES:
			flags.append(GameState.OPTO_MOVE_PREFIX + move)
		flags.append(GameState.PHOENIX_TRAINING_REWARD_FLAG)
	GameState.defeated_persistent_enemies.assign(flags)

## Which version the fight's Opto is. Both versions read the same GameState
## flags, so two Optos of different versions in one fight cannot both be
## right; can_fight already allows only one Opto, and if a fight has more
## anyway the first one on side A, then side B, decides for all. With no Opto
## the new powers are taken out, so nothing is left in GameState.
static func opto_powers_for(side_a: Array, side_b: Array) -> String:
	for side in [side_a, side_b]:
		for id in side:
			for member in members(String(id)):
				if base_id(String(member)) == "opto":
					return opto_version(String(member))
	return ""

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
	if is_elite_dvornik(id):
		return "Elite Dvornik"
	if is_ledomat_donat(id):
		return "Donat (Ledomat)"
	if base_id(id) == "opto":
		return "Opto (Skamp)" if is_skamp_opto(id) else "Opto (cruiser)" if is_cruiser_opto(id) else "Opto (storm)"
	if is_mc(id) and ":" in id:
		var weapon := String(GameData.item(mc_weapon(id)).get("name", mc_weapon(id)))
		return "MC (%s)" % weapon if mc_level(id) == "now" else "MC %s (%s)" % [mc_level(id).capitalize(), weapon]
	return String(NAMES.get(id, id))

static func short_name(id: String) -> String:
	return String(SHORT_NAMES.get(base_id(id), NAMES.get(base_id(id), id)))

## The level of fighter `key` in GameData (Roko's and the plain-coat
## Dvornik's from their arena stats); 0 when it has none.
static func level_of(key: String) -> int:
	match base_id(key):
		"roko":
			return int(ROKO_STATS["level"])
		"olgra":
			return OlgraFighter.LEVEL
		"dvornik_plain":
			if not is_elite_dvornik(key):
				return int(DVORNIK_PLAIN_STATS["level"])
	return int(GameData.enemy(_enemy_id(base_id(key))).get("level", 0))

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
		"olgra":
			return OlgraFighter.ART
		"zvonko", "mladen":
			return KizaruAdmin.ART % base_id(id)
		"dvornik_plain":
			return Dvornik.ART + "dvornik.png" if is_elite_dvornik(id) else KrpaFoes.KrpaDvornik.PLAIN
		"stipki":
			return KudStipki.ART + "stipki.png"
		"bojko":
			return KudBojko.ART + "bojko.png"
		"malko":
			return KudMalko.ART + "malko.png"
		"cena":
			return CenaBoss.ART
		"pjeskers":
			return PjeskersBoss.ART
		"flasta":
			return FlastaBoss.ART
		"bailiff", "two_tone", "sleeper":
			return LedomatHackers.ART + base_id(id) + ".png"
		"sevina":
			return SevinaBoss.ART
		"hank", "zeravica":
			return TouchWorld.CREW % base_id(id)
		"raja":
			return TouchWorld.CREW % "raja_tiger"
	return MC_PICKER_ART

## A short line for a picker slot: level, health and main powers.
static func stat_line(id: String) -> String:
	var key := base_id(id)
	if key == "mc":
		var level: Dictionary = _levels.get(mc_level(id), {})
		var flags: Array = level.get("flags", [])
		var parts := PackedStringArray(["HP %d" % int(level.get("max_health", GameState.max_health))])
		if mc_level(id) == "now":
			parts.insert(0, "Lv%d" % MC_LEVEL)
		if flags.has(GameState.BRINE_FLAG):
			parts.append("Brine")
		parts.append("glitch" if flags.any(func(flag: String) -> bool: return flag.begins_with("glitch_level_")) else "no glitch")
		parts.append(String(GameData.item(String(level.get("armor", ""))).get("name", "no armor")))
		return "  ".join(parts)
	if is_ledomat_donat(id):
		return "HP %d  %s" % [int(COMPANION_HEALTH["donat"]) + LEDOMAT_DONAT_HEALTH, POWERS["donat_ledomat"]]
	if is_elite_davor(id):
		var elite := GameData.item("elite_armor")
		return "HP %d  armor %d  %s" % [int(COMPANION_HEALTH[key]) + int(elite.get("health_bonus", 0)), int(elite.get("protection", 0)), POWERS.get(key, "")]
	if is_elite_dvornik(id):
		var boss := GameData.enemy(Dvornik.KIND)
		return "Lv%d HP %d  gold plate, %s" % [int(boss["level"]), int(boss["max_health"]), POWERS[key]]
	if key == "opto":
		if is_skamp_opto(id):
			return "HP %d  %s" % [OptoFighter.MAX_HEALTH_OPTO, POWERS["opto"]]
		if is_cruiser_opto(id):
			return "Lv%d  HP %d  %s" % [CRUISER_OPTO_LEVEL, OptoFighter.MAX_HEALTH_OPTO + OptoFighter.DVORNIK_HEALTH_BONUS + GameState.PHOENIX_OPTO_HEALTH_BONUS, POWERS["opto_cruiser"]]
		return "HP %d  %s" % [OptoFighter.MAX_HEALTH_OPTO + GameState.PHOENIX_OPTO_HEALTH_BONUS, POWERS["opto_storm"]]
	if COMPANION_HEALTH.has(key):
		return "HP %d  %s" % [int(COMPANION_HEALTH[key]), POWERS.get(key, "")]
	var enemy_id := _enemy_id(key)
	var data := GameData.enemy(enemy_id)
	var level := int(data.get("level", 0))
	var health := int(data.get("max_health", 0))
	if key == "roko":
		level = int(ROKO_STATS["level"])
		health = int(ROKO_STATS["max_health"])
	elif key == "dvornik_plain":
		level = int(DVORNIK_PLAIN_STATS["level"])
		health = int(DVORNIK_PLAIN_STATS["max_health"])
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
		"dvornik_plain":
			return Dvornik.KIND
		"stipki":
			return "storm_stipki"
		"bojko", "malko":
			return "kud_" + key
		"bailiff", "two_tone", "sleeper":
			return "ledomat_" + key
		"sevina":
			return "boss_sevina"
		"hank", "raja", "zeravica":
			return "touch_" + key
	return key

## Works out the MC's loadouts and sets up the "now" one in GameState, in
## memory only (the arena never saves).
## "now": with `use_save` and a save on disk, the save is read (never written)
## for his maximum health, Brine, Davor's drills, the Glitching he has learned,
## his armor and his arrows. Otherwise, and always in batch runs and tests, he
## is the reference MC: the MC as he arrives at Skamp in the story (the Skamp
## saves): 100 health (28 from graduating, 52 from Brine, 20 from Davor's
## drills), Brine, the drills, Glitching I (Evade and Combo), Iron Armor and
## plain arrows.
## "breecia": the MC after Gregorio's training in Phoenix: breecia_max_health()
## (150), Brine, the drills, Glitching I, II and III, Iron Armor and plain
## arrows. ArenaMcAi uses Glitching I and II; Glitching III's ground moves are
## there only when the user plays the MC.
## "cruiser": the same MC, as nothing has added to his health or moves since;
## ArenaMcGroundAi fights for him and uses the ground moves too.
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
	var trained := {"flags": [GameState.BRINE_FLAG, GameState.DAVOR_DRILLS_FLAG, "glitch_level_1", "glitch_level_2", "glitch_level_3"],
			"max_health": breecia_max_health(), "armor": "iron_armor", "arrows": GameState.BASIC_ARROW, "arrow_count": 0}
	_levels = {"now": now, "cruiser": trained, "breecia": trained,
		"early": {"flags": [], "max_health": EARLY_MAX_HEALTH, "armor": EARLY_ARMOR,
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
				turtle.refill_point = world.walkable(Vector2(at.x, world.centre.y))
			node = turtle
		"roko":
			# IskraInvestigationEncounters._spawn_enemy
			var roko: Enemy = load(ROKO_SCRIPT).new()
			roko.set("actor_id", "pelican_hacker")
			roko.set("encounter_id", "arena")
			roko.set("encounter_bounds", world.deck.grow(8.0))
			roko.set("mode", "attack")
			roko.relentless = true
			roko.guard_radius = world.deck.size.length()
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
			# SmokvaWorld on the Istrator's bridge: KizaruAdmin.create. Two Admins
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
				pjeskers.stove = world.walkable(Vector2(at.x, world.centre.y))
				sokol = pjeskers
			sokol.relentless = true
			sokol.escape_share = 0.0
			node = sokol
		"dvornik_plain" when is_elite_dvornik(id):
			# SmokvaWorld.start_dvornik_duel, without the story's free Phase Strike.
			node = Dvornik.create(at, sid)
		"dvornik_plain":
			# TransferStationWorld on Krpa: KrpaFoes.dvornik, in his plain coat
			# (no plate to turn blows, no wiping), at DVORNIK_PLAIN_STATS
			var dvornik := KrpaFoes.dvornik(world, at, sid)
			dvornik.definition.merge(DVORNIK_PLAIN_STATS, true)
			dvornik.aimed_throws = true  # as in the duel on Smokva
			dvornik.max_health = int(DVORNIK_PLAIN_STATS["max_health"])
			dvornik.health = dvornik.max_health
			node = dvornik
		"stipki":
			# PhoenixCrater._stipki_scene: Štipki on the crater bridge, at the
			# storm's stats. He is beaten at his floor health (ArenaTeams.is_beaten),
			# where in the story he gives up and leaps away.
			var stipki := KudStipki.create(at, "storm_stipki")
			stipki.persistent_id = sid
			stipki.relentless = true
			node = stipki
		"bojko":
			# KyCouncilRoom's fight and the Oath Terrace's 3 vs 3: kud_bojko. Beaten at
			# his floor health (ArenaTeams.is_beaten), where in the story he gives up.
			var bojko := KudBojko.create(at, "kud_bojko")
			bojko.persistent_id = sid
			node = bojko
		"malko":
			# The council-room fight and the Oath Terrace's 3 vs 3: kud_malko, beaten
			# at his floor health like Bojko.
			var malko := KudMalko.create(at)
			malko.persistent_id = sid
			node = malko
		"bailiff", "two_tone", "sleeper":
			# LedomatWorld: LedomatHackers.create (relentless, no running off)
			node = LedomatHackers.create(key, at, sid)
		"sevina":
			# FlagshipWorld._make_foe: the bridge duel, fought to the end (escape_share 0:
			# no pod). The deck has no screens, so her two cameras hang over its far corners.
			var sevina := SevinaBoss.new()
			sevina.configure("boss_sevina", SevinaBoss.ART, at, sid)
			sevina.escape_share = 0.0
			sevina.screens.append(world.deck.position + Vector2(28, 8))
			sevina.screens.append(Vector2(world.deck.end.x - 28, world.deck.position.y + 8))
			node = sevina
		"hank":
			# TouchWorld._start_hank: the hall round, where he can be beaten.
			var hank := HankBoss.new()
			hank.configure("touch_hank", TouchWorld.CREW % "hank", at, sid)
			node = hank
		"raja":
			# TouchWorld._start_raja: his Touch moves, fought to the end. The deck has no water.
			var raja := RajaTiger.new()
			raja.configure("touch_raja", TouchWorld.CREW % "raja_tiger", at, sid)
			raja.touch = true
			raja.escape_share = 0.0
			node = raja
		"zeravica":
			# TouchWorld._start_zeravica, Fire Girl at a quarter of her health.
			var zeravica := ZeravicaBoss.new()
			zeravica.configure("touch_zeravica", TouchWorld.CREW % "zeravica", at, sid)
			node = zeravica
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
			if is_ledomat_donat(id):
				donat.max_health += LEDOMAT_DONAT_HEALTH
				donat.health = donat.max_health
				donat.strike_damage += LEDOMAT_DONAT_DAMAGE
				donat.crosscut_enabled = true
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
			# SkampWorld: OptoFighter.create, with the powers from the Skamp flight
			# drills. The new powers (Ball Run, Ball Roll, Shield Link, Gregorio's
			# training) are in GameState or not, as apply_opto_powers left them at
			# the start of the fight (see SKAMP_OPTO).
			var opto := OptoFighter.create(world, at, 2)
			opto.practising = true
			if is_cruiser_opto(id):
				opto.brain = ArenaOptoAi.new()
			opto.hunt(Vector2.INF, at, "hunt")
			node = opto
		"olgra":
			# PhoenixWorld: OlgraFighter.create, her party body; her own AI uses
			# her powers as in the story. Full health, halved when the user plays
			# her, as in the storm. No party leader here to warn.
			var olgra := OlgraFighter.create(world, at)
			olgra.warns_leader = false
			olgra.hunt(Vector2.INF, at, "hunt")
			node = olgra
		"mc":
			apply_loadout(mc_level(id))
			GameState.equipment["weapon"] = mc_weapon(id)
			var mc := Player.new()
			mc.configure(MC_ART, at, Rect2(Vector2.ZERO, world.tiled_loader.map_size))
			mc.respawn_position = world.off_deck
			mc.respawn_location_name = "the arena"
			node = mc
		_:
			push_error("Unknown arena fighter: " + id)
			return null
	node.name = "%s_team%d" % [String(NAMES[key]).replace(" ", "").replace(".", "").replace("(", "_").replace(")", ""), team]
	world.teams.register(node, team, true, display_name(id) if key == "mc" or key == "opto" or is_elite_dvornik(id) else String(NAMES[key]), id)
	world.actors_root.add_child(node)
	if node is RaidSoldier:
		(node as RaidSoldier)._refresh_health_bar()
	if node is Player:
		_ready_mc(world, node as Player, mc_level(id))
	return node

static func _ready_mc(world: ArenaWorld, mc: Player, level: String) -> void:
	var camera := mc.get_node_or_null("Camera") as Camera2D
	if camera != null:
		camera.enabled = false
	mc.set_process_unhandled_input(false)
	GameState.potion_health = 0
	GameState.restore_health()
	mc.glitch_meter = mc.glitch_meter_max()
	world.teams.mc = mc
	world.teams.mc_beaten = false
	world.mc_ai = ArenaMcGroundAi.new() if level == "cruiser" else ArenaMcAi.new()
	world.use_mc(mc)
	# A knock-out sends the MC to his respawn point with full health; in the
	# arena that is the end of his fight.
	mc.respawned.connect(func() -> void:
		world.teams.mc_beaten = true
		mc.visible = false
		mc.collision_layer = 0
		mc.velocity = Vector2.ZERO
		mc.process_mode = Node.PROCESS_MODE_DISABLED)
