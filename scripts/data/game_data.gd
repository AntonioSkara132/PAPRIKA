class_name GameData
extends RefCounted

## Extra health one Life Potion gives.
const LIFE_POTION_HEALTH := 16
const STARTING_MAX_HEALTH := 20

## Davor's Cut (Player.davor_cut): a strip this long and this wide to each side, for `damage_share`
## of the weapon's own damage.
const DAVOR_CUT := {"reach": 64.0, "half_width": 12.0, "damage_share": 2.2, "cooldown": 4.0}

## Glitching (the Art of Glitching), the hacker way of slipping out of the moment.
## A glitcher has a meter that refills over time; each move costs part of it.
## Evade: a short phase in which no hit lands and other bodies pass through.
## Combo: several strikes in a row, quicker than ordinary attacks, each sword
## strike harder than the one before (combo_growth more per strike); with a bow,
## several arrows in a row. Dash is Donat's own: a fast burst in the direction
## he moves, unhurt while it lasts.
## Glitching II adds two moves. Repeat: just after an attack (within
## repeat_window seconds) a see-through cyan copy of the MC stays where the
## attack was made and makes the same attack again repeat_delay seconds later,
## while the MC is free to walk away; a bow copy fires the same arrow without
## taking one from the pack. Phase Strike: for phase_seconds the weapon
## flickers cyan, and the next blow passes through armor and shields and lands
## in full. GLITCH_LEVELS lists what each level of the skill gives; level 1 is
## what Donat teaches on the Lasta. Level 2 is reached once both of its moves
## are learned (Donat teaches Repeat on the flight from Skamp, the MC finds
## Phase Strike in the duel with Dvornik; see GameState.learn_glitch_move).
## Glitching III is ground glitching, the MC's own, in blue and yellow
## (GroundGlitch). Each move has a cooldown on top of its cost, because each
## does more than any Glitching II move: Ground Trap holds every enemy on a
## patch of ground (trap_radius) for trap_seconds. The player picks the patch:
## holding F shows a marker trap_aim_start ahead of the MC, the movement keys
## move it at trap_aim_speed up to trap_reach away while the MC stands still,
## and letting go springs the trap there;
## a boss breaks free after trap_boss_seconds. Ground Wave runs wave_length
## pixels in a straight line through the ground, under walls and props, and
## hits each enemy it passes for wave_damage plus wave_weapon_share times the
## weapon's damage (60 with an iron sword, more as a Brine), which beats a
## whole Combo on a single enemy and reaches enemies behind cover. Ground Wall
## (a tap of Y sends it the way the MC faces). With Y held past
## wall_aim_delay it is a snake instead: the crack starts out the way the MC
## faces at wave_snake_speed and the player steers its head with the movement
## keys, turning at most wave_snake_turn radians a second, so its trail winds
## through the ground; it ends when Y is let go or after wave_snake_length
## pixels, and the MC stands still while steering.
## Escape while aiming the trap, the wave or the wall cancels it, with nothing
## spent. Ground Wall
## raises a wall wall_cells tiles long a short way in front of the MC (a tap of
## B), or, with B held past wall_aim_delay, where the player moves its outline
## with the movement keys, up to wall_reach away; it is the floor lifted
## wall_rise pixels out of the ground; it stops
## enemies, their arrows and bolts for wall_seconds, and enemy paths go round
## it. A hacker who knows Glitching III outclasses ordinary fighters, so these
## are the MC's strongest moves, but each costs about half the meter and the
## cooldowns stop him from holding an enemy in one trap after another.
## The KUD council members (Malko, Bojko, Stipki, Olgra) use their own glitching
## moves in the council-room fight; see scripts/actors/kud_*.gd and
## scripts/world/phoenix_confrontation.gd. Malko's Glitch Wall reuses the Ground
## Wall rendering (GroundGlitch.wall); there is no separate sprite for it.
const GLITCH := {
	"meter_max": 100.0,
	"refill_per_second": 16.0,
	"evade_cost": 30.0,
	"evade_seconds": 0.45,
	"evade_speed_share": 1.35,
	"combo_cost": 50.0,
	"combo_hits": 3,
	"combo_step_seconds": 0.12,
	"combo_growth": 0.25,
	"dash_cost": 25.0,
	"dash_distance": 72.0,
	"dash_speed": 330.0,
	"repeat_cost": 35.0,
	"repeat_window": 0.6,
	"repeat_delay": 0.5,
	"phase_strike_cost": 40.0,
	"phase_seconds": 1.5,
	"trap_cost": 45.0,
	"trap_cooldown": 7.0,
	"trap_seconds": 3.0,
	"trap_boss_seconds": 1.2,
	"trap_radius": 22.0,
	"trap_reach": 130.0,
	"trap_aim_start": 40.0,
	"trap_aim_speed": 200.0,
	"wave_cost": 50.0,
	"wave_cooldown": 6.0,
	"wave_length": 170.0,
	"wave_half_width": 12.0,
	"wave_speed": 320.0,
	"wave_snake_speed": 150.0,
	"wave_snake_length": 300.0,
	"wave_snake_turn": 4.5,
	"wave_damage": 30,
	"wave_weapon_share": 2.0,
	"wall_cost": 40.0,
	"wall_cooldown": 9.0,
	"wall_seconds": 4.0,
	"wall_cells": 3,
	"wall_distance": 26.0,
	"wall_aim_delay": 0.2,
	"wall_reach": 110.0,
	"wall_rise": 14.0,
}
## True only while a Phase Strike blow is being dealt (Player.land_blow, and a
## phased Projectile when it hits). armored_damage lets such a blow through in
## full, and so does Dvornik's plate.
static var phased_blow := false
const GLITCH_LEVELS := [
	{},
	{"name": "Glitching I", "moves": ["evade", "combo"]},
	{"name": "Glitching II", "moves": ["repeat", "phase_strike"]},
	{"name": "Glitching III", "moves": ["ground_trap", "ground_wave", "ground_wall"]},
]
## +20 max health once, when Opto joins the party on Skamp (Dalibor's thanks).
const SKAMP_THANKS_HEALTH := 20
## Davor's drills on the Lasta: more health, faster feet, quicker attacks.
const DAVOR_DRILL_HEALTH := 20
const DAVOR_DRILL_SPEED_SCALE := 1.2
const DAVOR_DRILL_ATTACK_SPEED_SCALE := 1.2
const FIELD_REGROWTH_SECONDS := 120.0
const TRAVEL_FARE := 1000

const ITEMS := {
	"potato": {"name": "Potato", "kind": "produce", "buy": 0, "sell": 2},
	"carrot": {"name": "Carrot", "kind": "produce", "buy": 0, "sell": 2},
	"tomato": {"name": "Tomato", "kind": "produce", "buy": 0, "sell": 3},
	"grape": {"name": "Grapes", "kind": "produce", "buy": 0, "sell": 3},
	"rabbit_meat": {"name": "Rabbit Meat", "kind": "produce", "buy": 0, "sell": 7},
	"bread": {"name": "Bread", "kind": "food", "buy": 5, "sell": 2, "heal": 6},
	"stew": {"name": "Vegetable Stew", "kind": "food", "buy": 12, "sell": 5, "heal": 14},
	"rye_bread": {"name": "Rye Bread", "kind": "food", "buy": 7, "sell": 3, "heal": 8},
	"berry_pie": {"name": "Berry Pie", "kind": "food", "buy": 16, "sell": 7, "heal": 18},
	"smoked_fish": {"name": "Smoked Fish", "kind": "food", "buy": 10, "sell": 4, "heal": 12},
	"purple_cloth": {"name": "Purple Cloth", "kind": "trade", "buy": 14, "sell": 6},
	"river_fish": {"name": "River Fish", "kind": "produce", "buy": 0, "sell": 9},
	"fish_stew": {"name": "Fish Stew", "kind": "food", "buy": 20, "sell": 8, "heal": 20},
	"olive_bread": {"name": "Olive Bread", "kind": "food", "buy": 9, "sell": 4, "heal": 9},
	"citrus": {"name": "Citrus Fruit", "kind": "food", "buy": 6, "sell": 2, "heal": 5},
	"tomato_soup": {"name": "Tomato Soup", "kind": "food", "buy": 14, "sell": 6, "heal": 15},
	"stuffed_peppers": {"name": "Stuffed Peppers", "kind": "food", "buy": 22, "sell": 9, "heal": 24},
	"ale": {"name": "Mug of Ale", "kind": "food", "buy": 6, "sell": 2, "heal": 4},
	"orange_cloth": {"name": "Orange Cloth", "kind": "trade", "buy": 16, "sell": 7},
	"kelp_broth": {"name": "Kelp Broth", "kind": "food", "buy": 12, "sell": 5, "heal": 13},
	"shellfish_stew": {"name": "Shellfish Stew", "kind": "food", "buy": 22, "sell": 9, "heal": 23},
	"greenhouse_salad": {"name": "Greenhouse Salad", "kind": "food", "buy": 8, "sell": 3, "heal": 9},
	"dock_dumplings": {"name": "Dock Crew Dumplings", "kind": "food", "buy": 15, "sell": 6, "heal": 16},
	"copper_pot_roast": {"name": "Copper-Pot Roast", "kind": "food", "buy": 24, "sell": 10, "heal": 26},
	"grilled_langoustines": {"name": "Grilled Langoustines", "kind": "food", "buy": 13, "sell": 5, "heal": 15},
	"dried_figs": {"name": "Dried Figs", "kind": "food", "buy": 4, "sell": 1, "heal": 4},
	"black_risotto": {"name": "Black Risotto", "kind": "food", "buy": 26, "sell": 10, "heal": 29},
	"gregada": {"name": "Gregada", "kind": "food", "buy": 20, "sell": 8, "heal": 22},
	"fritule": {"name": "Fritule", "kind": "food", "buy": 7, "sell": 2, "heal": 8},
	"sardines": {"name": "Sardines", "kind": "food", "buy": 0, "sell": 2, "heal": 5},
	"sea_bream": {"name": "Sea Bream", "kind": "food", "buy": 0, "sell": 6, "heal": 12},
	"octopus": {"name": "Octopus", "kind": "food", "buy": 0, "sell": 10, "heal": 18},
	"toast": {"name": "Toast", "kind": "food", "buy": 10, "sell": 4, "heal": 12},
	"burek": {"name": "Burek", "kind": "food", "buy": 16, "sell": 6, "heal": 20},
	"cevapi": {"name": "Ćevapi", "kind": "food", "buy": 28, "sell": 11, "heal": 32},
	"dijkhaven_cheese": {"name": "Dijkhaven Cheese", "kind": "food", "buy": 14, "sell": 6, "heal": 16},
	"pickled_herring": {"name": "Pickled Herring", "kind": "food", "buy": 9, "sell": 4, "heal": 11},
	"syrup_waffle": {"name": "Syrup Waffle", "kind": "food", "buy": 6, "sell": 2, "heal": 7},
	"pea_soup": {"name": "Thick Pea Soup", "kind": "food", "buy": 20, "sell": 8, "heal": 22},
	"life_potion": {"name": "Life Potion", "kind": "potion", "buy": 120, "sell": 40},
	"sea_glass_cloth": {"name": "Sea-Glass Cloth", "kind": "trade", "buy": 17, "sell": 7},
	"fishing_rod": {"name": "Fishing Rod", "kind": "tool", "buy": 65, "sell": 30},
	# Iva Most's letters to the Engineeria government, taken from the wreck. No shop lists key items.
	"banishing_arrow": {"name": "Banishing Arrow", "kind": "key", "buy": 0, "sell": 0},
	"martin_letter": {"name": "Martin's Letter", "kind": "key", "buy": 0, "sell": 0},
	# Julius's account book from his office on Ambar. "picture" and "read" make it readable
	# from the inventory (InventoryView's Read button).
	"julius_ledger": {"name": "Julius's Ledger", "kind": "key", "buy": 0, "sell": 0,
		"picture": "res://assets/art/ambar/ledger_pages.png",
		"read": "Julius's account book, in wine-red leather. Pages 14 and 15: dates, counts and sums under the heading BREECIA / KinderYouth."},
	# From the records room of the old KinderYouth school on Skrapa. The children's letters
	# home were stamped HELD and never posted; the closing order says where the children went.
	"ky_letters": {"name": "Unsent Letters", "kind": "key", "buy": 0, "sell": 0,
		"read": "A bundle of the children's letters home, each folded, stamped HELD in red and never posted. Dear Mama, I am well. We march in the mornings. I have not got your letters; please write again. One is from LUKA, to the ghetto on Phoenix: Dear Mama, I am learning the spear. They say I must not write in our words so I am writing in theirs. Is it still raining at home? Tell my brother I am not crying."},
	"ky_transfer_list": {"name": "Closing Order", "kind": "key", "buy": 0, "sell": 0,
		"read": "A sheet under the president's red seal, dated a month ago. SCHOOL AT SKRAPA CLOSED. The pupils taken from it by raiders have been returned to Phoenix. They are not to come back here. They go to the new KinderYouth school under the volcano. Twenty-three names follow; the ninth is LUKA, 9, LENOVIJAN."},
	"board_credentials": {"name": "Engineering Board Credentials", "kind": "key", "buy": 0, "sell": 0},
	"embassy_letters": {"name": "Sealed Embassy Letters", "kind": "key", "buy": 0, "sell": 0},
	# The spare gear for the Rudnik mine lift's winch, carried from the maintenance shed.
	"winch_gear": {"name": "Winch Gear", "kind": "key", "buy": 0, "sell": 0},
	"skoljka_company_part": {"name": "Stamped Company Part", "kind": "key", "buy": 0, "sell": 0},
	"skoljka_forged_work_order": {"name": "Forged Maintenance Work Order", "kind": "key", "buy": 0, "sell": 0},
	"skoljka_repair_orders": {"name": "Company Repair Orders", "kind": "key", "buy": 0, "sell": 0},
	"stick": {"name": "Sturdy Stick", "kind": "weapon", "buy": 0, "power": 1, "reach": 24.0, "cooldown": 0.52},
	"militia_club": {"name": "Militia Club", "kind": "weapon", "buy": 0, "power": 1, "reach": 24.0, "cooldown": 0.55},
	"training_club": {"name": "Practice Club", "kind": "weapon", "buy": 0, "sell": 0, "station_only": true, "power": 1, "reach": 24.0, "cooldown": 0.55},
	"training_bow": {"name": "Practice Bow", "kind": "weapon", "buy": 0, "sell": 0, "station_only": true, "power": 1, "reach": 150.0, "cooldown": 0.72, "ranged": true},
	"wood_sword": {"name": "Wooden Sword", "kind": "weapon", "buy": 20, "power": 1, "reach": 27.0, "cooldown": 0.40},
	"bronze_sword": {"name": "Bronze Sword", "kind": "weapon", "buy": 85, "power": 2, "reach": 29.0, "cooldown": 0.36},
	"iron_sword": {"name": "Iron Sword", "kind": "weapon", "buy": 250, "power": 3, "damage": 15, "reach": 31.0, "cooldown": 0.32},
	"tvrdium_sword": {"name": "Tvrdium Sword", "kind": "weapon", "buy": 0, "sell": 240, "power": 4, "damage": 20, "reach": 34.0, "cooldown": 0.32},
	"wood_spear": {"name": "Wooden Spear", "kind": "weapon", "buy": 32, "power": 1, "reach": 42.0, "cooldown": 0.65},
	"bronze_spear": {"name": "Bronze Spear", "kind": "weapon", "buy": 110, "power": 2, "reach": 46.0, "cooldown": 0.60},
	"iron_spear": {"name": "Iron Spear", "kind": "weapon", "buy": 300, "power": 3, "damage": 15, "reach": 50.0, "cooldown": 0.54},
	"wood_bow": {"name": "Wooden Bow", "kind": "weapon", "buy": 45, "power": 1, "reach": 150.0, "cooldown": 0.72, "ranged": true},
	"bronze_bow": {"name": "Bronze Bow", "kind": "weapon", "buy": 135, "power": 2, "reach": 170.0, "cooldown": 0.66, "ranged": true},
	"iron_bow": {"name": "Iron Bow", "kind": "weapon", "buy": 340, "power": 3, "reach": 190.0, "cooldown": 0.58, "ranged": true},
	"bronze_arrow": {"name": "Bronze Arrows", "kind": "ammo", "buy": 0, "damage": 10, "bundle_count": 10, "bundle_price": 45},
	"iron_arrow": {"name": "Iron Arrows", "kind": "ammo", "buy": 0, "damage": 15, "bundle_count": 10, "bundle_price": 90},
	# Fire Bolts, sold only by Fivecap on Smokva: they burst where they hit (a wall or a body)
	# and hurt everyone else within blast_radius for blast_damage.
	"fire_arrow": {"name": "Fire Bolts", "kind": "ammo", "buy": 0, "damage": 15, "blast_damage": 12, "blast_radius": 30.0, "bundle_count": 10, "bundle_price": 200},
	"wood_armor": {"name": "Wooden Armor", "kind": "armor", "buy": 30, "protection": 1},
	"bronze_armor": {"name": "Bronze Armor", "kind": "armor", "buy": 120, "protection": 2},
	"iron_armor": {"name": "Iron Armor", "kind": "armor", "buy": 360, "protection": 3},
	"tvrdium_armor": {"name": "Tvrdium Armor", "kind": "armor", "buy": 0, "sell": 300, "protection": 5},
	# Dvornik's gold parade armor, taken from him on Smokva.
	# Only three in the game, worn by the Istrators; never sold in shops. On Davor
	# (GameState.dress_davor) it adds 200 health and 15 attack.
	"elite_armor": {"name": "Elite Armor", "kind": "armor", "buy": 0, "sell": 400, "protection": 6, "health_bonus": 200, "damage_bonus": 15},
	"red_tunic": {"name": "Red Villager Tunic", "kind": "clothing", "buy": 18, "color": "red"},
	"blue_tunic": {"name": "Blue Villager Tunic", "kind": "clothing", "buy": 18, "color": "blue"},
	"green_tunic": {"name": "Green Villager Tunic", "kind": "clothing", "buy": 18, "color": "green"},
	"purple_tunic": {"name": "Purple Villager Tunic", "kind": "clothing", "buy": 24, "color": "purple"},
	"orange_tunic": {"name": "Orange Pomidor Tunic", "kind": "clothing", "buy": 30, "color": "orange"},
	"beige_tunic": {"name": "Beige Desert Tunic", "kind": "clothing", "buy": 30, "color": "beige"},
	"sea_glass_tunic": {"name": "Sea-Glass Tunic", "kind": "clothing", "buy": 34, "color": "sea_glass"},
	"coral_tunic": {"name": "Coral Tunic", "kind": "clothing", "buy": 30, "color": "coral"},
	"russet_tunic": {"name": "Russet Skamp Tunic", "kind": "clothing", "buy": 32, "color": "russet"},
	"pine_tunic": {"name": "Pine Skamp Tunic", "kind": "clothing", "buy": 32, "color": "pine"},
	"navy_gold_tunic": {"name": "Republic Navy-and-Gold Tunic", "kind": "clothing", "buy": 45, "color": "navy_gold"},
	"tulip_tunic": {"name": "Tulip-Yellow Dijkhaven Tunic", "kind": "clothing", "buy": 34, "color": "tulip"},
	"republic_uniform": {"name": "Republic Soldier Uniform", "kind": "clothing", "buy": 0, "sell": 20, "color": "republic_uniform"},
	"military_uniform": {"name": "Military Training Uniform", "kind": "clothing", "buy": 0, "sell": 0, "color": "green"},
	"practice_mine": {"name": "Practice Mine", "kind": "training", "buy": 0, "sell": 0, "station_only": true},
	"service_bow": {"name": "Service Bow", "kind": "weapon", "buy": 0, "sell": 0, "power": 2, "reach": 170.0, "cooldown": 0.66, "ranged": true},
	"field_mine": {"name": "Field Mine", "kind": "front", "buy": 0, "sell": 0},
	# Issued at the Artichoke Arms building; H uses it like food once the food is gone.
	"bandage": {"name": "Bandage", "kind": "food", "buy": 0, "sell": 0, "heal": 20},
}

const JOBS := {
	"field_work": {
		"name": "Help in the Common Fields",
		"description": "Harvest five ready crops in the common fields.",
		"event": "common_crop_harvested",
		"target": 5,
		"reward": 10,
		"issuer": "work_office",
		"repeatable": true,
	},
	"rabbit_catch": {
		"name": "Catch Five Rabbits",
		"description": "Catch five rabbits in the forest without harming them.",
		"event": "rabbit_caught",
		"target": 5,
		"reward": 25,
		"issuer": "work_office",
		"repeatable": true,
	},
	"forest_patrol": {
		"name": "Clear Forest Monsters",
		"description": "Defeat three monsters threatening the forest road.",
		"location_hint": "In the forest beside the road between villages.",
		"event": "monster_defeated",
		"target": 3,
		"reward": 65,
		"issuer": "mercenary",
		"repeatable": true,
	},
	"bandit_bounty": {
		"name": "Bandit Bounty",
		"description": "Defeat a bandit on the forest path near the first village.",
		"location_hint": "Northwest of the southern village, in the forest.",
		"event": "bandit_defeated",
		"target": 1,
		"reward": 110,
		"issuer": "mercenary",
		"repeatable": true,
	},
	"hacker_bounty": {
		"name": "The Hacker",
		"description": "Defeat the level-five hacker after clearing the northern bandit camp. Iron equipment is advised.",
		"location_hint": "Southeast of the southern village, in the forest.",
		"event": "hacker_defeated",
		"target": 1,
		"reward": 500,
		"issuer": "mercenary",
		"repeatable": false,
	},
	"road_cleanup": {
		"name": "Clear the Forest Road",
		"description": "Recruit two southern villagers and defeat the three marked road zombies.",
		"location_hint": "Between the villages; recruit in the south.",
		"event": "team_target_defeated",
		"target": 3,
		"reward": 150,
		"issuer": "mercenary",
		"repeatable": true,
		"team": true,
	},
	"bandit_camp": {
		"name": "Clear the Bandit Camp",
		"description": "Recruit two northern villagers and defeat three bandits at their camp west of the middle forest road.",
		"location_hint": "West of the middle road; recruit in the north.",
		"event": "camp_bandit_defeated",
		"target": 3,
		"reward": 350,
		"issuer": "north_mercenary",
		"repeatable": false,
		"team": true,
	},
	"river_patrol": {
		"name": "Clear River Monsters",
		"description": "Defeat three fishlike monsters near Brudet's waterways.",
		"location_hint": "East of Brudet village, along the waterways.",
		"event": "river_monster_defeated",
		"target": 3,
		"reward": 85,
		"issuer": "river_town_hall",
		"repeatable": true,
	},
	"brudet_monster_team": {
		"name": "River Monster Cleanup Squad",
		"description": "Recruit two Brudet residents and clear three marked river monsters in the wetlands outside town.",
		"location_hint": "Southeast of Brudet village, in the wetlands.",
		"event": "team_target_defeated",
		"target": 3,
		"reward": 200,
		"issuer": "river_town_hall",
		"repeatable": true,
		"team": true,
	},
	"brudet_bandit_team": {
		"name": "Bandit Cleanup Squad",
		"description": "Recruit two Brudet residents and clear the marked bandit camp outside town.",
		"location_hint": "Southeast of Brudet village, at the forest camp.",
		"event": "team_target_defeated",
		"target": 3,
		"reward": 300,
		"issuer": "river_town_hall",
		"repeatable": true,
		"team": true,
	},
	"brudet_hacker_team": {
		"name": "Teleporting Hacker Squad",
		"description": "Legacy squad mission: recruit two Brudet residents and defeat the marked teleporting hacker.",
		"location_hint": "Northeast of Brudet village, in the woodland.",
		"event": "team_target_defeated",
		"target": 1,
		"reward": 600,
		"issuer": "river_town_hall",
		"repeatable": true,
		"team": true,
	},
	"brudet_hacker_solo": {
		"name": "Teleporting Hacker Bounty",
		"description": "Defeat the marked teleporting hacker without a squad.",
		"location_hint": "Northeast of Brudet village, in the woodland.",
		"event": "hacker_defeated",
		"target_id": "brudet_solo_hacker_0",
		"target": 1,
		"reward": 600,
		"issuer": "river_town_hall",
		"repeatable": true,
	},
	"fishing_work": {
		"name": "Bring in Three Fish",
		"description": "Catch three river fish with a fishing rod at Brudet's ponds.",
		"event": "river_fish_caught",
		"target": 3,
		"reward": 30,
		"issuer": "river_market",
		"repeatable": true,
	},
	# Otpornik's scrap sorting: low pay on purpose, for a player short of the
	# Lasta's 2000 gold (OtpornikWorld). One crate is a walk across the bay.
	"otpornik_scrap_sorting": {
		"name": "Sort Scrap Crates",
		"description": "Carry five scrap crates from the heap to the sorting racks in Otpornik's construction bay.",
		"location_hint": "The construction bay, by the Yard Foreman.",
		"event": "otpornik_crate_sorted",
		"target": 5,
		"reward": 50,
		"issuer": "otpornik_foreman",
		"repeatable": true,
	},
}

const ENEMIES := {
	"wolf": {"name": "Great Wolf", "level": 2, "max_health": 15, "damage": 4, "speed": 48.0, "event": "monster_defeated", "reward": 4},
	"zombie": {"name": "Zombie", "level": 2, "max_health": 20, "damage": 5, "speed": 31.0, "event": "monster_defeated", "reward": 5},
	"zombie_bear": {"name": "Zombified Bear", "level": 2, "max_health": 32, "damage": 7, "speed": 35.0, "event": "monster_defeated", "reward": 10},
	"bandit": {"name": "Bandit", "level": 3, "max_health": 38, "damage": 9, "speed": 52.0, "event": "bandit_defeated", "reward": 20},
	"camp_bandit": {"name": "Camp Bandit", "level": 3, "max_health": 32, "damage": 7, "speed": 45.0, "event": "bandit_defeated", "reward": 12},
	"bandit_spear": {"name": "Red Spear Bandit", "level": 3, "max_health": 32, "damage": 7, "speed": 46.0, "reach": 42.0, "armor": 1, "attack_cooldown": 1.1, "event": "bandit_defeated", "reward": 12},
	"bandit_bow": {"name": "Blue Bow Bandit", "level": 3, "max_health": 28, "damage": 6, "speed": 43.0, "reach": 145.0, "ranged": true, "armor": 1, "attack_cooldown": 1.5, "event": "bandit_defeated", "reward": 12},
	"bandit_sword": {"name": "Purple Sword Bandit", "level": 3, "max_health": 35, "damage": 8, "speed": 49.0, "reach": 26.0, "armor": 1, "attack_cooldown": 0.95, "event": "bandit_defeated", "reward": 12},
	"armed_zombie": {"name": "Armed Zombie", "level": 2, "max_health": 24, "damage": 7, "speed": 32.0, "reach": 31.0, "event": "monster_defeated", "reward": 7},
	"armored_zombie": {"name": "Armored Zombie", "level": 3, "max_health": 30, "damage": 6, "speed": 28.0, "armor": 1, "event": "monster_defeated", "reward": 9},
	"hacker": {"name": "Hacker", "level": 5, "max_health": 110, "damage": 18, "speed": 58.0, "event": "hacker_defeated", "reward": 100},
	# The hackers who come back to R-7 with Veki. Later hackers are stronger than the Paprika and Brudet ones.
	"void_hacker": {"name": "Pyjama Hacker", "level": 8, "max_health": 260, "damage": 22, "speed": 60.0, "reach": 26.0, "armor": 3, "attack_cooldown": 0.9, "event": "rock_hacker_defeated", "reward": 150},
	"hacker_trooper": {"name": "Jumpsuit Hacker", "level": 8, "max_health": 200, "damage": 18, "speed": 56.0, "reach": 28.0, "armor": 4, "attack_cooldown": 1.0, "event": "rock_hacker_defeated", "reward": 100},
	# The Purple Parrots at Smokva and Donat (scripts/actors/smokva_brawler.gd). Levels rank the hackers against each other.
	"parrot_ruff": {"name": "Ruff", "level": 9, "max_health": 300, "damage": 22, "speed": 58.0, "reach": 26.0, "armor": 3, "attack_cooldown": 0.95, "event": "smokva_parrot_defeated", "reward": 90},
	"parrot_ruff_decoy": {"name": "Ruff", "level": 9, "max_health": 1, "damage": 22, "speed": 58.0, "reach": 26.0, "armor": 0, "attack_cooldown": 0.95, "event": "", "reward": 0},
	"parrot_puffa": {"name": "Puffa", "level": 10, "max_health": 360, "damage": 24, "dash_damage": 30, "speed": 54.0, "reach": 26.0, "armor": 4, "attack_cooldown": 1.0, "event": "smokva_parrot_defeated", "reward": 110},
	"parrot_luster": {"name": "Luster", "level": 11, "max_health": 420, "damage": 26, "bolt_damage": 14, "speed": 56.0, "reach": 26.0, "armor": 3, "attack_cooldown": 0.9, "event": "smokva_parrot_defeated", "reward": 140},
	"firering_hacker": {"name": "Fire Ring Hacker", "level": 12, "max_health": 520, "damage": 24, "burn_damage": 12, "speed": 56.0, "reach": 26.0, "armor": 3, "attack_cooldown": 1.0, "event": "hacker_defeated", "reward": 300},
	# Julius's palace on Ambar: the guards, and two of the Sokoli.
	"palace_guard": {"name": "Palace Guard", "level": 11, "max_health": 280, "damage": 22, "speed": 52.0, "reach": 30.0, "armor": 5, "attack_cooldown": 1.1, "event": "monster_defeated", "reward": 80},
	"palace_crossbow": {"name": "Palace Crossbowman", "level": 11, "max_health": 200, "damage": 20, "speed": 50.0, "reach": 150.0, "ranged": true, "armor": 3, "attack_cooldown": 1.6, "event": "monster_defeated", "reward": 80},
	"pjeskers": {"name": "Colonel Pjeskers", "level": 13, "max_health": 700, "damage": 24, "dish_heal": 40, "speed": 50.0, "reach": 26.0, "armor": 5, "attack_cooldown": 1.1, "event": "hacker_defeated", "reward": 0},
	"flasta": {"name": "Flasta", "level": 15, "max_health": 760, "damage": 30, "speed": 62.0, "reach": 26.0, "armor": 3, "attack_cooldown": 1.2, "event": "hacker_defeated", "reward": 0},
	"nikola": {"name": "Nikola", "level": 16, "max_health": 1500, "damage": 30, "speed": 70.0, "reach": 20.0, "armor": 6, "attack_cooldown": 1.5, "event": "hacker_defeated", "reward": 0},
	"cena": {"name": "Cena", "level": 13, "max_health": 380, "damage": 50, "speed": 66.0, "reach": 24.0, "armor": 2, "attack_cooldown": 2.0, "event": "hacker_defeated", "reward": 0},
	"ledomat_bailiff": {"name": "The Bailiff", "level": 11, "max_health": 520, "damage": 22, "speed": 58.0, "reach": 24.0, "armor": 4, "attack_cooldown": 1.2, "event": "hacker_defeated", "reward": 0},
	"ledomat_two_tone": {"name": "Two-Tone", "level": 10, "max_health": 420, "damage": 18, "speed": 64.0, "reach": 22.0, "armor": 2, "attack_cooldown": 1.0, "event": "hacker_defeated", "reward": 0},
	"ledomat_two_tone_copy": {"name": "Two-Tone", "level": 10, "max_health": 420, "damage": 8, "speed": 64.0, "reach": 22.0, "armor": 0, "attack_cooldown": 1.0, "event": "", "reward": 0},
	"ledomat_sleeper": {"name": "The Sleeper", "level": 12, "max_health": 600, "damage": 30, "speed": 42.0, "reach": 26.0, "armor": 5, "attack_cooldown": 1.7, "event": "hacker_defeated", "reward": 0},
	"donat_duel": {"name": "Donat", "level": 15, "max_health": 600, "damage": 28, "speed": 62.0, "reach": 34.0, "armor": 5, "attack_cooldown": 1.1, "event": "", "reward": 0},
	# The Bordeu Kiwis in the raid on Skamp (scripts/actors/skamp_kiwi.gd). Levels rank the hackers
	# against each other. They never die: at 0 health a Kiwi is beaten, pays its reward and runs to the
	# ship, so there is no event. Power numbers: Snoot's peck is peck_damage a strike; Burrow's burst
	# is burst_damage; Flaps' eggs are egg_damage plus a yolk slow, his combo eggs go from
	# combo_damage to combo_damage_last, and glide_speed is his speed in the air.
	"kiwi_scoot": {"name": "Scoot", "level": 10, "max_health": 340, "damage": 22, "speed": 64.0, "reach": 22.0, "armor": 3, "attack_cooldown": 0.8, "event": "", "reward": 110},
	"kiwi_snoot": {"name": "Snoot", "level": 11, "max_health": 420, "damage": 26, "peck_damage": 9, "speed": 56.0, "reach": 34.0, "armor": 3, "attack_cooldown": 0.95, "event": "", "reward": 140},
	"kiwi_burrow": {"name": "Burrow", "level": 12, "max_health": 460, "damage": 30, "burst_damage": 34, "speed": 50.0, "reach": 24.0, "armor": 5, "attack_cooldown": 1.25, "event": "", "reward": 160},
	"kiwi_flaps": {"name": "Flaps", "level": 13, "max_health": 640, "damage": 28, "egg_damage": 18, "combo_damage": 14, "combo_damage_last": 22, "speed": 58.0, "glide_speed": 84.0, "reach": 26.0, "armor": 4, "attack_cooldown": 1.0, "event": "", "reward": 200},
	# The Snow Turtles, who board the Lasta on the flight from Skamp (scripts/actors/snow_turtle.gd).
	"turtle_shelly": {"name": "Shelly", "level": 10, "max_health": 380, "damage": 22, "run_damage": 30, "speed": 72.0, "reach": 22.0, "armor": 3, "attack_cooldown": 0.8, "event": "", "reward": 0},
	"turtle_carrotnose": {"name": "Mr. CarrotNose", "level": 11, "max_health": 440, "damage": 24, "snowman_cost": 30, "speed": 52.0, "reach": 24.0, "armor": 3, "attack_cooldown": 1.0, "event": "", "reward": 0},
	"turtle_fidger": {"name": "Fidger", "level": 12, "max_health": 480, "damage": 26, "spin_damage": 10, "speed": 64.0, "reach": 22.0, "armor": 4, "attack_cooldown": 0.85, "event": "", "reward": 0},
	"turtle_sandro": {"name": "Sandro", "level": 12, "max_health": 480, "damage": 26, "speed": 60.0, "reach": 26.0, "armor": 4, "attack_cooldown": 1.0, "event": "", "reward": 0},
	"turtle_pumpoo": {"name": "Pumpoo", "level": 14, "max_health": 760, "damage": 32, "jet_damage": 20, "speed": 54.0, "reach": 28.0, "armor": 5, "attack_cooldown": 1.1, "event": "", "reward": 0},
	"turtle_snowman": {"name": "Snowman", "level": 1, "max_health": 60, "damage": 0, "speed": 0.0, "reach": 0.0, "armor": 0, "attack_cooldown": 9.0, "event": "", "reward": 0},
	"phase_hacker": {"name": "Phase Hacker", "level": 5, "max_health": 95, "damage": 13, "speed": 54.0, "event": "hacker_defeated", "reward": 80},
	"finling": {"name": "Finling", "level": 2, "max_health": 14, "damage": 4, "speed": 50.0, "event": "river_monster_defeated", "reward": 6},
	"lake_maw": {"name": "Lake Maw", "level": 3, "max_health": 42, "damage": 8, "speed": 36.0, "event": "river_monster_defeated", "reward": 16},
	"river_serpent": {"name": "River Serpent", "level": 3, "max_health": 30, "damage": 7, "speed": 60.0, "reach": 135.0, "ranged": true, "attack_cooldown": 1.8, "event": "river_monster_defeated", "reward": 12},
	"sea_creature": {"name": "Sea Creature", "level": 4, "max_health": 48, "damage": 8, "speed": 40.0, "reach": 25.0, "armor": 1, "attack_cooldown": 1.2, "event": "skoljka_creature_defeated", "reward": 12},
	"company_crew": {"name": "Company Crew", "level": 5, "max_health": 56, "damage": 9, "speed": 48.0, "reach": 30.0, "armor": 1, "attack_cooldown": 1.0, "event": "skoljka_crew_defeated", "reward": 15},
	"company_assassin": {"name": "Hired Assassin", "level": 6, "max_health": 110, "damage": 7, "speed": 64.0, "reach": 30.0, "armor": 1, "attack_cooldown": 0.85, "event": "skoljka_crew_defeated", "reward": 25},
	"republic_archer": {"name": "Republic Archer", "level": 4, "max_health": 30, "damage": 5, "speed": 40.0, "reach": 140.0, "ranged": true, "armor": 1, "attack_cooldown": 1.7, "event": "republic_soldier_defeated", "reward": 8},
	"republic_spearman": {"name": "Republic Spearman", "level": 4, "max_health": 36, "damage": 7, "speed": 44.0, "reach": 40.0, "armor": 1, "attack_cooldown": 1.2, "event": "republic_soldier_defeated", "reward": 8},
	"republic_swordsman": {"name": "Republic Swordsman", "level": 4, "max_health": 38, "damage": 8, "speed": 48.0, "reach": 26.0, "armor": 2, "attack_cooldown": 1.0, "event": "republic_soldier_defeated", "reward": 8},
	# The crew of Sevina's flagship, boarded after the fleet battle (FlagshipWorld). They fight a party
	# with the KUD and the Breecians beside it, so they are far above the level-4 soldiers of earlier.
	"flagship_marine": {"name": "Flagship Marine", "level": 11, "max_health": 220, "damage": 18, "speed": 50.0, "reach": 28.0, "armor": 4, "attack_cooldown": 1.0, "event": "republic_soldier_defeated", "reward": 20},
	"flagship_lancer": {"name": "Flagship Lancer", "level": 11, "max_health": 200, "damage": 20, "speed": 46.0, "reach": 42.0, "armor": 3, "attack_cooldown": 1.2, "event": "republic_soldier_defeated", "reward": 20},
	"flagship_rifleman": {"name": "Flagship Rifleman", "level": 10, "max_health": 160, "damage": 14, "speed": 42.0, "reach": 150.0, "ranged": true, "armor": 2, "attack_cooldown": 1.6, "event": "republic_soldier_defeated", "reward": 18},
	"flagship_sergeant": {"name": "Flagship Sergeant", "level": 12, "max_health": 380, "damage": 22, "speed": 46.0, "reach": 30.0, "armor": 6, "attack_cooldown": 1.05, "event": "republic_soldier_defeated", "reward": 40},
	"flagship_deckhand": {"name": "Hangar Deckhand", "level": 8, "max_health": 120, "damage": 10, "speed": 52.0, "reach": 24.0, "armor": 1, "attack_cooldown": 1.0, "event": "republic_soldier_defeated", "reward": 10},
	# Sevina's new Admins on the flagship (scripts/actors/flagship_admin.gd), at Zvonko's and Mladen's level.
	# They leave the fight at a third of their health; "power" is their own special.
	# The Dust Coyotes on the Lasta's deck (CoyoteRaidWorld, DustCoyote): their powers in DustCoyote.
	"coyote_sundown": {"name": "Sundown", "level": 14, "max_health": 1200, "damage": 24, "bolt_damage": 12, "power": "wands", "speed": 56.0, "reach": 28.0, "armor": 4, "attack_cooldown": 1.0, "event": "", "reward": 0},
	"coyote_lasso": {"name": "Lasso", "level": 13, "max_health": 900, "damage": 22, "lasso_damage": 10, "power": "lasso", "speed": 54.0, "reach": 28.0, "armor": 3, "attack_cooldown": 1.0, "event": "", "reward": 0},
	"coyote_dolly": {"name": "Dolly", "level": 12, "max_health": 760, "damage": 20, "dynamite_damage": 32, "power": "dynamite", "speed": 56.0, "reach": 26.0, "armor": 3, "attack_cooldown": 1.0, "event": "", "reward": 0},
	"coyote_deadeye": {"name": "Deadeye", "level": 13, "max_health": 700, "damage": 18, "arrow_damage": 38, "power": "longbow", "speed": 52.0, "reach": 26.0, "armor": 2, "attack_cooldown": 1.1, "event": "", "reward": 0},
	"coyote_rider": {"name": "Coyote Rider", "level": 11, "max_health": 300, "damage": 18, "speed": 54.0, "reach": 28.0, "armor": 3, "attack_cooldown": 1.0, "event": "", "reward": 15},
	# Dijkhaven's jobs (DijkhavenJobs): BugBeard's locusts, and his men passing for sailors in the harbour.
	"dijk_locust": {"name": "Locust", "level": 6, "max_health": 60, "damage": 7, "speed": 76.0, "reach": 18.0, "armor": 0, "attack_cooldown": 0.8, "event": "", "reward": 3},
	# The Republic's garrison at the west gate of Touch (TouchWorld): what BugBeard left of it.
	"touch_sergeant": {"name": "Republic Sergeant", "level": 12, "max_health": 420, "damage": 24, "speed": 48.0, "reach": 30.0, "armor": 5, "attack_cooldown": 1.0, "event": "", "reward": 40},
	"touch_soldier": {"name": "Garrison Soldier", "level": 11, "max_health": 220, "damage": 18, "speed": 50.0, "reach": 28.0, "armor": 4, "attack_cooldown": 1.0, "event": "", "reward": 18},
	"touch_spearman": {"name": "Garrison Spearman", "level": 11, "max_health": 200, "damage": 20, "speed": 46.0, "reach": 42.0, "armor": 3, "attack_cooldown": 1.2, "event": "", "reward": 18},
	# Raja of BugBeard's crew as a tiger man in the galley of Greblo's cruiser (RajaTiger).
	"touch_hank": {"name": "Hank", "level": 16, "max_health": 900, "damage": 24, "rocket_damage": 22, "speed": 58.0, "reach": 26.0, "armor": 3, "attack_cooldown": 1.2, "event": "", "reward": 0},
	"touch_zeravica": {"name": "Žeravica", "level": 15, "max_health": 950, "damage": 22, "fireball_damage": 20, "whip_damage": 24, "spin_damage": 26, "scorch_damage": 14, "fire_damage": 8, "hot_air_damage": 4, "speed": 56.0, "reach": 40.0, "armor": 3, "attack_cooldown": 1.2, "event": "", "reward": 0},
	"touch_raja": {"name": "Raja", "level": 15, "max_health": 1000, "damage": 30, "pounce_damage": 34, "claw_damage": 14, "roar_damage": 18, "tail_damage": 20, "speed": 64.0, "reach": 28.0, "armor": 4, "attack_cooldown": 1.1, "event": "", "reward": 0},
	"raja_tiger": {"name": "Raja", "level": 15, "max_health": 1000, "damage": 30, "pounce_damage": 34, "claw_damage": 14, "roar_damage": 18, "speed": 64.0, "reach": 28.0, "armor": 4, "attack_cooldown": 1.1, "event": "", "reward": 0},
	# BugBeard on the great silo of Touch: Donat's duel (BugbeardBoss) takes the first quarter of his health, the
	# last battle (BugbeardLast) the rest. "plague_damage" is one bite, and it goes through armor.
	"touch_bugbeard": {"name": "BugBeard", "level": 20, "max_health": 4400, "damage": 19, "swarm_damage": 11, "grown_damage": 18, "thing_damage": 34, "net_damage": 14, "plague_damage": 12, "speed": 58.0, "reach": 40.0, "armor": 3, "attack_cooldown": 1.0, "event": "", "reward": 0},
	# A locust he has just enlarged; it brings no gold, as he can go on making them.
	"silo_locust": {"name": "Locust", "level": 6, "max_health": 60, "damage": 7, "speed": 76.0, "reach": 18.0, "armor": 0, "attack_cooldown": 0.8, "event": "", "reward": 0},
	# BugBeard's ship on the quay (LocustShip) is not an Enemy; these are its numbers.
	"touch_ship": {"name": "BugBeard's ship", "level": 20, "max_health": 3, "damage": 40, "bite_damage": 40, "landing_damage": 50, "speed": 0.0, "reach": 0.0, "armor": 0, "attack_cooldown": 1.2, "event": "", "reward": 0},
	"touch_jumper": {"name": "Big jumper", "level": 9, "max_health": 60, "damage": 22, "speed": 40.0, "reach": 18.0, "armor": 0, "attack_cooldown": 1.0, "event": "", "reward": 0},
	"touch_shellback": {"name": "Shellback", "level": 11, "max_health": 90, "damage": 20, "speed": 40.0, "reach": 22.0, "armor": 0, "attack_cooldown": 1.3, "event": "", "reward": 0},
	"touch_spitter": {"name": "Spitter", "level": 10, "max_health": 60, "damage": 14, "puddle_damage": 5, "speed": 46.0, "reach": 170.0, "armor": 0, "attack_cooldown": 2.6, "event": "", "reward": 0},
	"bugbeard_blade": {"name": "BugBeard's Sailor", "level": 10, "max_health": 250, "damage": 18, "speed": 54.0, "reach": 28.0, "armor": 3, "attack_cooldown": 1.0, "event": "", "reward": 14},
	"bugbeard_harpoon": {"name": "BugBeard's Harpooner", "level": 10, "max_health": 240, "damage": 20, "speed": 50.0, "reach": 40.0, "armor": 2, "attack_cooldown": 1.2, "event": "", "reward": 14},
	"bugbeard_hook": {"name": "BugBeard's Hook", "level": 10, "max_health": 260, "damage": 16, "speed": 56.0, "reach": 26.0, "armor": 3, "attack_cooldown": 0.9, "event": "", "reward": 14},
	# Mašnica's packing room (MasnicaGame): the presents that bite, and Mašnica herself (MasnicaBoss).
	"gift_snapper": {"name": "Biting Present", "level": 9, "max_health": 130, "damage": 16, "speed": 84.0, "reach": 20.0, "armor": 1, "attack_cooldown": 0.9, "event": "", "reward": 4},
	# HeemobBoss: "damage" is her spin, "hat_damage" the thrown hat (out and back), "tug_damage" the
	# glove on somebody with nothing made of metal.
	"heemob_boss": {"name": "HeeMob", "level": 15, "max_health": 2100, "damage": 28, "hat_damage": 24, "tug_damage": 10, "speed": 62.0, "reach": 34.0, "armor": 5, "attack_cooldown": 1.0, "event": "", "reward": 0},
	"masnica_boss": {"name": "Mašnica", "level": 15, "max_health": 1080, "damage": 30, "lash_damage": 28, "sheet_damage": 22, "parcel_damage": 24, "speed": 150.0, "reach": 34.0, "armor": 3, "attack_cooldown": 1.0, "event": "", "reward": 0},
	# The Krizmani, the Republic's assassins, on the rock (KrizmaniRockWorld, scripts/actors/krizman.gd):
	# Banishing weapons, Tvrdium armour (a quarter of a melee blow goes back), invisibility potions.
	"krizman_blade": {"name": "Krizman", "level": 11, "max_health": 270, "damage": 14, "sabre_damage": 14, "knife_damage": 14, "speed": 60.0, "reach": 30.0, "armor": 3, "tvrdium": true, "power": "sabres", "attack_cooldown": 1.1, "event": "", "reward": 20},
	"krizman_crossbow": {"name": "Krizman Crossbowman", "level": 11, "max_health": 220, "damage": 11, "knife_damage": 18, "speed": 56.0, "reach": 30.0, "armor": 2, "tvrdium": true, "power": "crossbow", "attack_cooldown": 1.2, "event": "", "reward": 20},
	"krizman_knives": {"name": "Krizman Knifeman", "level": 11, "max_health": 235, "damage": 12, "knife_damage": 9, "speed": 62.0, "reach": 30.0, "armor": 2, "tvrdium": true, "power": "knives", "attack_cooldown": 1.1, "event": "", "reward": 20},
	"greblo_double": {"name": "Greblo", "level": 12, "max_health": 1, "damage": 0, "speed": 0.0, "armor": 0, "reward": 0, "event": ""},
	"greblo": {"name": "Greblo", "level": 12, "max_health": 900, "damage": 22, "sabre_damage": 20, "knife_damage": 27, "explode_damage": 32, "bolt_damage": 15, "curve_damage": 22, "speed": 62.0, "reach": 32.0, "armor": 6, "tvrdium": true, "power": "lunge", "attack_cooldown": 1.0, "event": "", "reward": 60},
	"admin_gunner": {"name": "Gunner", "level": 12, "max_health": 700, "damage": 22, "ball_damage": 30, "bounce_damage": 18, "power": "ball", "speed": 44.0, "reach": 28.0, "armor": 5, "attack_cooldown": 1.2, "event": "", "reward": 0},
	"admin_bosun": {"name": "Bosun", "level": 12, "max_health": 650, "damage": 22, "knife_damage": 14, "power": "knives", "banishing": true, "speed": 54.0, "reach": 28.0, "armor": 4, "attack_cooldown": 1.0, "event": "", "reward": 0},
	"admin_shieldmaiden": {"name": "Shieldmaiden", "level": 12, "max_health": 750, "damage": 22, "bash_damage": 30, "power": "shield", "speed": 46.0, "reach": 30.0, "armor": 6, "attack_cooldown": 1.1, "event": "", "reward": 0},
	"admin_warden": {"name": "Warden", "level": 12, "max_health": 680, "damage": 20, "trident_damage": 34, "power": "net", "speed": 50.0, "reach": 40.0, "armor": 4, "attack_cooldown": 1.2, "event": "", "reward": 0},
	"admin_fencer": {"name": "Fencing Master", "level": 12, "max_health": 620, "damage": 20, "sabre_damage": 18, "power": "sabres", "banishing": true, "speed": 60.0, "reach": 30.0, "armor": 3, "attack_cooldown": 0.8, "event": "", "reward": 0},
	"admin_misko": {"name": "Miško", "level": 10, "max_health": 520, "damage": 18, "power": "heal", "speed": 50.0, "reach": 26.0, "armor": 3, "attack_cooldown": 1.1, "event": "", "reward": 0},
	"boss_sevina": {"name": "Sevina", "level": 17, "max_health": 1600, "damage": 54, "thrust_damage": 32, "throw_damage": 27, "vault_damage": 66, "ring_damage": 59, "phalanx_damage": 62, "field_damage": 63, "camera_damage": 72, "speed": 76.0, "armor": 6, "event": "", "reward": 0},
	"admin_samurai": {"name": "Samurai", "level": 12, "max_health": 650, "damage": 24, "star_damage": 12, "power": "stars", "speed": 58.0, "reach": 30.0, "armor": 4, "attack_cooldown": 0.9, "event": "", "reward": 0},
	# The Breecians who board with the party, on its side: soldiers of Bojko's warship, and Dvornik, who
	# left the Republic after Sevina abandoned him on Krpa (in his plain coat, without his Elite Armor).
	"flagship_breecian": {"name": "Breecian Soldier", "level": 10, "max_health": 220, "damage": 16, "speed": 50.0, "reach": 28.0, "armor": 3, "attack_cooldown": 1.0, "event": "", "reward": 0},
	"flagship_dvornik": {"name": "Dvornik", "level": 12, "max_health": 600, "damage": 26, "speed": 52.0, "reach": 30.0, "armor": 4, "attack_cooldown": 1.0, "event": "", "reward": 0},
	"collector": {"name": "Debt Collector", "level": 3, "max_health": 40, "damage": 7, "speed": 50.0, "reach": 24.0, "armor": 1, "attack_cooldown": 1.0, "event": "bandit_defeated", "reward": 10},
	"republic_guardsman": {"name": "Republic Guardsman", "level": 6, "max_health": 60, "damage": 8, "speed": 42.0, "reach": 28.0, "armor": 4, "attack_cooldown": 1.1, "event": "republic_soldier_defeated", "reward": 15},
	# The KinderYouth school's guard in the drill yard inside Phoenix's volcano (PhoenixStorm).
	"ky_guard": {"name": "KinderYouth Guard", "level": 4, "max_health": 40, "damage": 7, "speed": 46.0, "reach": 40.0, "armor": 1, "attack_cooldown": 1.15, "event": "breecian_soldier_defeated", "reward": 9},
	"breecian_swordsman": {"name": "Breecian Swordsman", "level": 4, "max_health": 42, "damage": 8, "speed": 50.0, "reach": 26.0, "armor": 2, "attack_cooldown": 1.0, "event": "breecian_soldier_defeated", "reward": 9},
	"breecian_archer": {"name": "Breecian Archer", "level": 3, "max_health": 30, "damage": 5, "speed": 42.0, "reach": 140.0, "ranged": true, "armor": 1, "attack_cooldown": 1.6, "event": "breecian_soldier_defeated", "reward": 8},
	"ky_sergeant": {"name": "KinderYouth Sergeant", "level": 5, "max_health": 75, "damage": 10, "speed": 46.0, "reach": 30.0, "armor": 2, "attack_cooldown": 1.05, "event": "breecian_soldier_defeated", "reward": 20},
	# Martin's men at Bavarin in Tvrdium armor, and Martin himself (scripts/actors/martin_boss.gd).
	# "tvrdium": true marks a wearer of Tvrdium armor, which sends a quarter of
	# every melee hit back to the attacker (Enemy.take_damage).
	"republic_tvrdium_guard": {"name": "Tvrdium Guard", "level": 7, "max_health": 70, "damage": 14, "speed": 46.0, "reach": 34.0, "armor": 5, "tvrdium": true, "attack_cooldown": 1.1, "event": "republic_soldier_defeated", "reward": 30},
	"martin_admin": {"name": "Martin", "level": 11, "max_health": 700, "damage": 24, "sword_damage": 22, "arrow_damage": 18, "jump_damage": 24, "speed": 52.0, "reach": 30.0, "armor": 5, "attack_cooldown": 1.0, "event": "", "reward": 0},
	# The KUD in the council room (scripts/actors/kud_fighter.gd and its four subclasses), the fight after
	# the MC refuses Gregorio. Malko, Bojko and Štipki are Admins with no hacker powers; Olgra is not an
	# Admin. "weapon" and "weapon_damage" are the weapon's own stat as in the encyclopedia (Broadsword 52,
	# Lance 46, Sword 48, Bow 34); "damage" is what an ordinary blow of theirs does, on the scale of the
	# other fighters of their level (level 14 about 30, level 15 about 30, level 16 a step above). The
	# named damages (tree_damage, ...) are each special's hit. They are not killed: KudFighter keeps health at floor_share of
	# max_health, and they go on fighting from there (the story ends the fight with the MC's knockout).
	"kud_malko": {"name": "Malko", "level": 15, "max_health": 902, "damage": 52, "tree_damage": 67, "fake_jump": 1, "jump_damage": 43, "weapon": "Broadsword", "weapon_damage": 52, "speed": 56.0, "reach": 34.0, "armor": 5, "attack_cooldown": 1.0, "floor_share": 0.1, "event": "", "reward": 0},
	"kud_bojko": {"name": "Bojko", "level": 15, "max_health": 780, "damage": 46, "evade": 1, "melee_arc": 90.0, "melee_warn": 0.4, "charge_damage": 55, "echo_damage": 55, "close_wings": 1, "weapon": "Lance", "weapon_damage": 46, "speed": 54.0, "reach": 42.0, "armor": 7, "attack_cooldown": 0.85, "floor_share": 0.1, "event": "", "reward": 0},
	# Bojko in his duel with Olgra on the dormitory floor (KyDormsNight): kud_bojko's stats; floor_share is
	# how far down she drives him before he escapes on the Hussar Wings (the duel's only balance knob).
	"storm_bojko": {"name": "Bojko", "level": 15, "max_health": 946, "damage": 32, "charge_damage": 40, "weapon": "Lance", "weapon_damage": 46, "speed": 54.0, "reach": 42.0, "armor": 7, "attack_cooldown": 1.0, "floor_share": 0.5, "event": "", "reward": 0},
	"kud_stipki": {"name": "Štipki", "level": 14, "max_health": 616, "damage": 28, "burst_every": 1, "weapon": "Bow", "weapon_damage": 34, "speed": 58.0, "reach": 150.0, "armor": 3, "attack_cooldown": 1.0, "floor_share": 0.1, "event": "", "reward": 0},
	"storm_stipki": {"name": "Štipki", "level": 14, "max_health": 616, "damage": 28, "burst_every": 1, "arrow_every": 1.3, "arrow_min": 0.0, "weapon": "Bow", "weapon_damage": 34, "speed": 58.0, "reach": 150.0, "armor": 3, "attack_cooldown": 1.0, "floor_share": 0.1, "event": "", "reward": 0},
	"ky_hutsul": {"name": "Hutsul", "level": 10, "max_health": 700, "damage": 14, "speed": 56.0, "reach": 24.0, "armor": 3, "attack_cooldown": 1.2, "event": "hacker_defeated", "reward": 0},
	"ky_kapa": {"name": "Kapa", "level": 9, "max_health": 600, "damage": 12, "speed": 60.0, "reach": 22.0, "armor": 2, "attack_cooldown": 1.0, "event": "hacker_defeated", "reward": 0},
	"ky_ie": {"name": "Ie", "level": 11, "max_health": 750, "damage": 13, "speed": 54.0, "reach": 26.0, "armor": 3, "attack_cooldown": 1.2, "event": "hacker_defeated", "reward": 0},
	"ky_csikos": {"name": "Csikós", "level": 8, "max_health": 550, "damage": 11, "speed": 62.0, "reach": 22.0, "armor": 2, "attack_cooldown": 1.0, "event": "hacker_defeated", "reward": 0},
	"ky_valach": {"name": "Valach", "level": 12, "max_health": 850, "damage": 20, "speed": 60.0, "reach": 26.0, "armor": 4, "attack_cooldown": 1.3, "event": "hacker_defeated", "reward": 0},
	"ky_sukman": {"name": "Sukman", "level": 10, "max_health": 650, "damage": 9, "speed": 50.0, "reach": 22.0, "armor": 2, "attack_cooldown": 1.1, "event": "hacker_defeated", "reward": 0},
	# The senior asleep in the seniors' corridor of the great hall floor (KyGreatHallNight).
	"ky_cucha": {"name": "Cucha", "level": 11, "max_health": 560, "damage": 14, "speed": 50.0, "reach": 24.0, "armor": 2, "attack_cooldown": 1.3, "event": "hacker_defeated", "reward": 0},
	# The teachers' floor at night (KyTeachersNight): Ječerma, the hacker who plays the junior handwriting
	# teacher (blot_damage is his ink blot), and Opanak, who waits inside the map room's wall
	# (ambush_damage is his first stab from behind). The drill instructor and the sergeant of the squad at the
	# far stairs are not hackers and fight like the yard's sergeant.
	"ky_jecerma": {"name": "Ječerma", "level": 11, "max_health": 900, "damage": 13, "blot_damage": 18, "speed": 54.0, "reach": 24.0, "armor": 2, "attack_cooldown": 1.1, "event": "hacker_defeated", "reward": 0},
	"ky_opanak": {"name": "Opanak", "level": 10, "max_health": 560, "damage": 14, "ambush_damage": 40, "speed": 64.0, "reach": 22.0, "armor": 2, "attack_cooldown": 0.9, "event": "hacker_defeated", "reward": 0},
	"ky_drill": {"name": "Drill Instructor", "level": 6, "max_health": 110, "damage": 11, "speed": 48.0, "reach": 30.0, "armor": 3, "attack_cooldown": 1.0, "event": "breecian_soldier_defeated", "reward": 30},
	"ky_stairs_sergeant": {"name": "Stairs Sergeant", "level": 6, "max_health": 150, "damage": 11, "speed": 46.0, "reach": 32.0, "armor": 2, "attack_cooldown": 1.05, "event": "breecian_soldier_defeated", "reward": 24},
	"kud_olgra": {"name": "Olgra", "level": 16, "max_health": 720, "damage": 30, "weapon": "Sword", "weapon_damage": 48, "speed": 70.0, "reach": 30.0, "armor": 6, "attack_cooldown": 0.9, "floor_share": 0.1, "event": "", "reward": 0},
	# Dvornik's two Admins on the bridge of his Istrator ship (scripts/actors/kizaru_admin.gd),
	# each at Martin's level. club_damage is one of Zvonko's thrown clubs.
	"admin_zvonko": {"name": "Zvonko", "level": 11, "max_health": 700, "damage": 24, "club_damage": 20, "speed": 52.0, "reach": 30.0, "armor": 5, "attack_cooldown": 1.0, "event": "", "reward": 0},
	"admin_mladen": {"name": "Mladen", "level": 11, "max_health": 700, "damage": 24, "speed": 52.0, "reach": 30.0, "armor": 5, "attack_cooldown": 1.0, "event": "", "reward": 0},
	# Dvornik, Istrator of the Republic, in his duel with the MC in the yard on Smokva
	# (scripts/actors/dvornik.gd). The strongest enemy so far. damage is his backhand;
	# throw_damage a thrown barrel or table, dash_damage the gold dash, explode_damage the
	# exploding bolt, bolt_damage each of the five Banishing bolts (ordinary damage on a
	# Brine), curve_damage the turning bolt.
	"dvornik": {"name": "Dvornik", "level": 15, "max_health": 900, "damage": 30, "throw_damage": 30, "dash_damage": 26, "explode_damage": 32, "bolt_damage": 15, "curve_damage": 22, "speed": 56.0, "reach": 28.0, "armor": 5, "attack_cooldown": 1.0, "event": "", "reward": 0},
	"yard_scavenger_sword": {"name": "Yard Scavenger", "level": 5, "max_health": 60, "damage": 9, "speed": 50.0, "reach": 26.0, "armor": 2, "attack_cooldown": 1.0, "event": "bandit_defeated", "reward": 15},
	"yard_scavenger_spear": {"name": "Scavenger Spearman", "level": 5, "max_health": 55, "damage": 8, "speed": 46.0, "reach": 40.0, "armor": 2, "attack_cooldown": 1.2, "event": "bandit_defeated", "reward": 15},
	"yard_scavenger_bow": {"name": "Scavenger Archer", "level": 5, "max_health": 45, "damage": 7, "speed": 44.0, "reach": 140.0, "ranged": true, "armor": 1, "attack_cooldown": 1.6, "event": "bandit_defeated", "reward": 15},
	"forest_beast": {"name": "Forest Beast", "level": 6, "max_health": 90, "damage": 9, "speed": 82.0, "reach": 22.0, "attack_cooldown": 1.3, "event": "monster_defeated", "reward": 6},
}

## Ships in ship battles (scripts/ship_battle/). Speeds are in battle pixels a
## second, turn rates in radians a second, reloads in seconds.
## - "launchers": TNT launchers on each side.
## - "tactic": "standoff" keeps "keep_distance" off the Lasta's nose or tail;
##   "close_in" comes straight at her.
## - Weapons, each present only when its damage is: aimed light bolts
##   ("bolt_*"), Luster's spiralling ring ("ring_*"), sprays of scrap
##   ("scrap_*") and a claw that replaces the ram damage ("claw_damage").
## - "flee_share": the share of hull at which the ship runs along the dust
##   current and gets away. Without it the ship is disabled at 0 hull.
## - "colour" is the HUD colour; "beaten_text" the banner when the player wins.
## - The player's ships ("lasta", "diplomatic_ship") have "lost_text", the
##   banner when their hull reaches 0.
## - A harpoon ("harpoon_*"): a slow barbed shot on a cable, fired from the
##   nose, the first one after "harpoon_first" seconds. When it hits, or when
##   the ships touch, the enemy is fastened to the player's ship and the
##   battle ends "harpooned".
## - "board_share": the share of hull at which the enemy's ship is wrecked and
##   its crew jumps across to the player's ship anyway; the battle ends
##   "boarded" and the banner is "beaten_text".
## - "close_in_after": seconds after which a "standoff" ship comes straight in.
## - "bolt_colour": the colour of its bolts, when not the Parrots' yellow.
## - "escort_ship" and "escort_waves": escorts of that kind come in waves of
##   those sizes before the ship itself fights. An escort fires a chain shot
##   ("chain_damage", "chain_cooldown").
## - "hook_warn": seconds a red strip shows before its hook flies;
##   "harpoon_result": how a hook hit ends the battle ("harpooned" unless set);
##   "fasten_on_touch": false when touching does not fasten the ships.
## - "board_on_hook": a catch with the Lasta's hook boards it, at any hull.
const SHIPS := {
	"sevina_ship": {"name": "Sevina", "art": "res://assets/art/ship_battle/kizaru_ship.png", "hull": 220, "max_speed": 72.0, "accel": 46.0, "turn_rate": 1.2, "radius": 26.0, "colour": "e8c35a", "board_on_hook": true, "beaten_text": "HOOK CAUGHT — BOARDING"},
	"lasta": {"name": "Lasta", "art": "res://assets/art/ship_battle/lasta.png", "hull": 100, "max_speed": 70.0, "accel": 40.0, "turn_rate": 1.5, "radius": 17.0,
		"launchers": 3, "tnt_damage": 9, "reload": 3.6, "lost_text": "THE LASTA CAN'T TAKE MORE"},
	# Veki's Needle, in the escape from Skrapa (scripts/ship_battle/needle_escape.gd): faster and
	# quicker to turn than the Lasta, with a lighter hull. It has no side launchers. Its
	# "nose_cannons" fire straight ahead ("cannon_damage" a shell, every "cannon_reload" seconds,
	# out to "cannon_range"), and it can sidestep every "dodge_cooldown" seconds.
	"needle": {"name": "Needle", "art": "res://assets/art/ship_battle/needle.png", "hull": 90, "max_speed": 86.0, "accel": 52.0, "turn_rate": 2.0, "radius": 11.0,
		"nose_cannons": 2, "cannon_damage": 6, "cannon_reload": 1.4, "cannon_range": 240.0, "dodge_cooldown": 1.8,
		"lost_text": "THE NEEDLE CAN'T TAKE MORE"},
	"diplomatic_ship": {"name": "Council Ship", "art": "res://assets/art/ship_battle/diplomatic_ship.png", "hull": 90, "max_speed": 62.0, "accel": 34.0, "turn_rate": 1.3, "radius": 18.0,
		"launchers": 2, "tnt_damage": 8, "reload": 4.0, "lost_text": "THEY'RE COMING ALONGSIDE"},
	"parrot_ship": {"name": "Purple Parrots", "art": "res://assets/art/ship_battle/parrot_ship.png", "hull": 120, "max_speed": 76.0, "accel": 50.0, "turn_rate": 2.1, "radius": 15.0,
		"tactic": "standoff", "keep_distance": 150.0, "bolt_damage": 5, "bolt_cooldown": 2.6, "ring_damage": 5, "ring_cooldown": 7.0, "flee_share": 0.3,
		"colour": "b49be8", "beaten_text": "THEY GOT AWAY"},
	"scrap_ship": {"name": "Scrap Thieves", "art": "res://assets/art/ship_battle/scrap_ship.png", "hull": 70, "max_speed": 50.0, "accel": 30.0, "turn_rate": 1.0, "radius": 18.0,
		"tactic": "close_in", "scrap_damage": 2, "scrap_pieces": 6, "scrap_cooldown": 2.2, "scrap_range": 140.0, "claw_damage": 8,
		"colour": "c4784a", "beaten_text": "THEIR ENGINE IS DEAD"},
	# The Bordeu Kiwis over Skamp: they stand off, fire green bolts and lob Flaps' eggs, which land
	# in a red circle and break into small eggs. At 0 hull their engine dies and they go down onto Skamp.
	"kiwi_ship": {"name": "Bordeu Kiwis", "art": "res://assets/art/ship_battle/kiwi_ship.png", "hull": 140, "max_speed": 72.0, "accel": 46.0, "turn_rate": 1.9, "radius": 16.0,
		"tactic": "standoff", "keep_distance": 140.0, "bolt_damage": 5, "bolt_cooldown": 2.4, "bolt_colour": "aaf05a",
		"egg_damage": 8, "egg_cooldown": 5.0, "egg_range": 230.0, "egg_pieces": 6, "egg_piece_damage": 3,
		"colour": "8cbf3c", "beaten_text": "THEIR ENGINE IS DEAD"},
	# The Snow Turtles on the flight from Skamp: they fly beside the Lasta, throw snowballs, and hook
	# her from their left side after a red warning strip. They can't lose and won't let her be
	# lost: at their board share, or when her hull is low, the hook catches from point blank.
	"turtle_ship": {"name": "Snow Turtles", "art": "res://assets/art/ship_battle/turtle_ship.png", "hull": 130, "max_speed": 76.0, "accel": 48.0, "turn_rate": 1.9, "radius": 18.0,
		"tactic": "alongside", "keep_distance": 90.0, "bolt_damage": 3, "bolt_cooldown": 2.2, "bolt_colour": "eaf6fc",
		"harpoon_first": 14.0, "harpoon_cooldown": 6.0, "harpoon_range": 140.0, "harpoon_speed": 150.0, "hook_side": true, "hook_warn": 1.0,
		"board_share": 0.25, "board_result": "harpooned", "hook_player_share": 0.3,
		"colour": "68b4d8", "beaten_text": "HOOKED", "harpoon_text": "HOOKED"},
	# Dvornik's Istrator ship over Smokva, crewed by his two Admins: faster and tougher than anything
	# before it. It sends one escort, then two more, and waits off the Lasta until all three are
	# down. Then it stands off and fires a fan of five bolts, an exploding bolt to a red circle, and a
	# bolt that turns once. It has no hook of its own. It can't be sunk: the battle is won by catching it
	# with the Lasta's hook, and then the Squad boards it.
	"kizaru_ship": {"name": "Istrator Dvornik", "art": "res://assets/art/ship_battle/kizaru_ship.png", "hull": 220, "max_speed": 86.0, "accel": 56.0, "turn_rate": 2.0, "radius": 26.0,
		"tactic": "standoff", "keep_distance": 165.0, "bolt_colour": "f5c34c",
		"volley_damage": 4, "volley_cooldown": 3.4, "boom_damage": 12, "boom_cooldown": 6.5, "boom_range": 260.0, "turn_damage": 7, "turn_cooldown": 5.5,
		"escort_ship": "kizaru_escort", "escort_waves": [1, 2],
		"board_on_hook": true, "colour": "e8c35a", "beaten_text": "BOARDING"},
	# The Istrator ship's escorts: small Republic ships that keep off the Lasta's nose or tail and
	# fire a chain shot down a red lane. Sprite: the cutter, tools/create_kizaru_escort_concept.py.
	"kizaru_escort": {"name": "Republic Escort", "art": "res://assets/art/ship_battle/kizaru_escort.png", "hull": 40, "max_speed": 80.0, "accel": 50.0, "turn_rate": 2.3, "radius": 12.0,
		"keep_distance": 120.0, "chain_damage": 5, "chain_cooldown": 3.5, "colour": "8fa8e0"},
	# HeeMob's chapter (scripts/ship_battle/heemob_battle.gd): the escort the Lastans stole, and her
	# ship. Her only weapon, the spotlight with the shells, is in HeemobBattle.
	"stolen_escort": {"name": "Escort", "art": "res://assets/art/ship_battle/kizaru_escort.png", "hull": 100, "max_speed": 80.0, "accel": 50.0, "turn_rate": 2.1, "radius": 12.0,
		"launchers": 1, "tnt_damage": 12, "reload": 2.2, "lost_text": "THE ESCORT CAN'T TAKE MORE"},
	"heemob_ship": {"name": "HeeMob", "art": "res://assets/art/ship_battle/heemob_ship.png", "hull": 150, "max_speed": 70.0, "accel": 44.0, "turn_rate": 1.8, "radius": 18.0,
		"tactic": "standoff", "keep_distance": 125.0, "colour": "6fe0f0", "beaten_text": "HOOKED. GO ACROSS!"},
	"hacker_ship": {"name": "Hackers", "art": "res://assets/art/ship_battle/hacker_ship.png", "hull": 160, "max_speed": 84.0, "accel": 52.0, "turn_rate": 1.9, "radius": 17.0,
		"tactic": "standoff", "keep_distance": 170.0, "close_in_after": 75.0, "bolt_damage": 4, "bolt_cooldown": 3.0, "bolt_colour": "5fd6d3",
		"harpoon_first": 22.0, "harpoon_cooldown": 8.0, "harpoon_range": 160.0, "harpoon_speed": 130.0, "board_share": 0.35,
		"colour": "5fd6d3", "beaten_text": "THEY'RE COMING ACROSS", "harpoon_text": "HARPOONED"},
	# The IceVanillas on the flight from Phoenix to Kalafat (scripts/ship_battle/icevanillas_battle.gd):
	# the Bailiff, Two-Tone and the Sleeper in one ship. It stands off the Lasta and fires pale
	# bolts; its three crew powers (the cuff, the split, the bubble) are in IceVanillasBattle.
	# At 0 hull its engine dies and the battle is won.
	# The Dust Coyotes (CoyotesBattle): outlaw riders on one-man skiffs who ride the Lasta down
	# like a train, on the way home through the Republic. Sundown's skiff is the battle's main
	# ship; the others ride beside it. Every power is in CoyotesBattle; their bolts are Sundown's.
	"coyote_skiff_sundown": {"name": "Sundown", "art": "res://assets/art/ship_battle/coyote_skiff_sundown.png", "hull": 45, "max_speed": 84.0, "accel": 56.0, "turn_rate": 2.4, "radius": 9.0,
		"tactic": "standoff", "keep_distance": 130.0, "bolt_colour": "c8f0ff", "colour": "e0b070", "beaten_text": "THE COYOTES ARE ON THE DECK"},
	"coyote_skiff_lasso": {"name": "Lasso", "art": "res://assets/art/ship_battle/coyote_skiff_lasso.png", "hull": 45, "max_speed": 86.0, "accel": 58.0, "turn_rate": 2.4, "radius": 9.0, "colour": "d6ba78"},
	"coyote_skiff_dolly": {"name": "Dolly", "art": "res://assets/art/ship_battle/coyote_skiff_dolly.png", "hull": 40, "max_speed": 92.0, "accel": 60.0, "turn_rate": 2.4, "radius": 9.0, "colour": "e06a5a"},
	"coyote_skiff_deadeye": {"name": "Deadeye", "art": "res://assets/art/ship_battle/coyote_skiff_deadeye.png", "hull": 40, "max_speed": 80.0, "accel": 50.0, "turn_rate": 2.2, "radius": 9.0, "colour": "a8b0bc"},
	"coyote_skiff_rider": {"name": "Coyote rider", "art": "res://assets/art/ship_battle/coyote_skiff_rider.png", "hull": 16, "max_speed": 88.0, "accel": 60.0, "turn_rate": 2.5, "radius": 9.0, "colour": "b8a888"},
	"icevanilla_ship": {"name": "IceVanillas", "art": "res://assets/art/ship_battle/icevanilla_ship.png", "hull": 175, "max_speed": 74.0, "accel": 46.0, "turn_rate": 1.8, "radius": 16.0,
		"tactic": "standoff", "keep_distance": 130.0, "bolt_damage": 3, "bolt_cooldown": 3.2, "bolt_colour": "d8ecff",
		"colour": "a4c6e8", "beaten_text": "THEIR ENGINE IS DEAD"},
	# The fleet battle (scripts/ship_battle/fleet_battle.gd), Breecia against the Republic. Both
	# fleets have the same ships in their own colours. "fleet_class" picks how a ship fights:
	# - escort: "nose_launchers" throw dynamite straight ahead ("dynamite_damage", "reload");
	# - battleship, cruiser, flagship: "rows" rows of "launchers" TNT launchers on each side;
	#   a cruiser's "bow_gun" fires a shell ahead; a flagship's "turrets" (offsets from its
	#   middle, nose to the right) turn to aim anywhere within "turret_range", and its hangar
	#   holds "hangar" spare escorts and takes back damaged ones.
	# - every ship carries "soldiers", who fight when ships are hooked together.
	# The two flagships differ: Breecia's is slow and heavy with three rows of cannons and two
	# turrets; the Republic's is faster with two rows and four stronger, longer-reaching turrets.
	"breecia_flagship": {"name": "Breecian Flagship", "art": "res://assets/art/fleet_battle/breecia_flagship.png", "fleet_class": "flagship", "soldiers": 40,
		"hull": 1800, "max_speed": 26.0, "accel": 12.0, "turn_rate": 0.4, "rows": 3, "launchers": 6, "tnt_damage": 3, "reload": 6.0,
		"turrets": [[60, 0], [-2, 0]], "turret_art": "res://assets/art/fleet_battle/breecia_turret.png", "turret_damage": 5, "turret_reload": 3.2,
		"turret_range": 440.0, "hangar": 4, "colour": "e2783a"},
	"breecia_cruiser": {"name": "Breecian Cruiser", "art": "res://assets/art/fleet_battle/breecia_cruiser.png", "fleet_class": "cruiser", "soldiers": 24,
		"hull": 600, "max_speed": 40.0, "accel": 20.0, "turn_rate": 0.7, "rows": 2, "launchers": 5, "tnt_damage": 3, "reload": 5.0,
		"bow_gun": true, "bow_damage": 4, "bow_reload": 3.0, "colour": "e2783a"},
	"breecia_battleship": {"name": "Breecian Battleship", "art": "res://assets/art/fleet_battle/breecia_battleship.png", "fleet_class": "battleship", "soldiers": 14,
		"hull": 280, "max_speed": 55.0, "accel": 28.0, "turn_rate": 1.1, "rows": 1, "launchers": 4, "tnt_damage": 3, "reload": 4.2, "colour": "e2783a"},
	"breecia_escort": {"name": "Breecian Escort", "art": "res://assets/art/fleet_battle/breecia_escort.png", "fleet_class": "escort", "soldiers": 4,
		"hull": 40, "max_speed": 88.0, "accel": 60.0, "turn_rate": 2.3, "nose_launchers": 2, "dynamite_damage": 3, "reload": 3.2, "colour": "e2783a"},
	"breecia_escort_light": {"name": "Breecian Escort", "art": "res://assets/art/fleet_battle/breecia_escort_light.png", "fleet_class": "escort", "soldiers": 3,
		"hull": 34, "max_speed": 100.0, "accel": 70.0, "turn_rate": 2.6, "nose_launchers": 1, "dynamite_damage": 3, "reload": 2.6, "colour": "e2783a"},
	"republic_flagship": {"name": "Republic Flagship", "art": "res://assets/art/fleet_battle/republic_flagship.png", "fleet_class": "flagship", "soldiers": 40,
		"hull": 1300, "max_speed": 40.0, "accel": 20.0, "turn_rate": 0.6, "rows": 2, "launchers": 6, "tnt_damage": 3, "reload": 6.0,
		"turrets": [[54, 0], [-2, 0], [-42, -30], [-42, 30]], "turret_art": "res://assets/art/fleet_battle/republic_turret.png", "turret_damage": 6, "turret_reload": 3.0,
		"turret_range": 480.0, "hangar": 4, "colour": "e2ba46"},
	"republic_cruiser": {"name": "Republic Cruiser", "art": "res://assets/art/fleet_battle/republic_cruiser.png", "fleet_class": "cruiser", "soldiers": 24,
		"hull": 600, "max_speed": 40.0, "accel": 20.0, "turn_rate": 0.7, "rows": 2, "launchers": 5, "tnt_damage": 3, "reload": 5.0,
		"bow_gun": true, "bow_damage": 4, "bow_reload": 3.0, "colour": "e2ba46"},
	"republic_battleship": {"name": "Republic Battleship", "art": "res://assets/art/fleet_battle/republic_battleship.png", "fleet_class": "battleship", "soldiers": 14,
		"hull": 280, "max_speed": 55.0, "accel": 28.0, "turn_rate": 1.1, "rows": 1, "launchers": 4, "tnt_damage": 3, "reload": 4.2, "colour": "e2ba46"},
	"republic_escort": {"name": "Republic Escort", "art": "res://assets/art/fleet_battle/republic_escort.png", "fleet_class": "escort", "soldiers": 4,
		"hull": 40, "max_speed": 88.0, "accel": 60.0, "turn_rate": 2.3, "nose_launchers": 2, "dynamite_damage": 3, "reload": 3.2, "colour": "e2ba46"},
	"republic_escort_light": {"name": "Republic Escort", "art": "res://assets/art/fleet_battle/republic_escort_light.png", "fleet_class": "escort", "soldiers": 3,
		"hull": 34, "max_speed": 100.0, "accel": 70.0, "turn_rate": 2.6, "nose_launchers": 1, "dynamite_damage": 3, "reload": 2.6, "colour": "e2ba46"},
}

## Parts for the Lasta. Each is bought once (GameState.buy_lasta_part) and works in every battle
## she fights. "adds" is what it changes in GameState.lasta_stats: "hull", "tnt_damage" a barrel,
## "reload" and "hook_cooldown" in seconds. "needs" is a part that has to be on her first.
const LASTA_PARTS := {
	"plating_1": {"name": "Hull plating I", "price": 800, "adds": {"hull": 20}, "about": "A second skin of plates over the old ones."},
	"plating_2": {"name": "Hull plating II", "price": 1800, "adds": {"hull": 25}, "needs": "plating_1", "about": "Thicker plates, riveted onto the first set."},
	"loaders": {"name": "Faster loaders", "price": 1000, "adds": {"reload": -0.6}, "about": "Motors on the launchers, so the next barrels are in sooner."},
	"tnt": {"name": "Stronger TNT", "price": 1200, "adds": {"tnt_damage": 2}, "about": "The same barrels, packed better."},
	"winch": {"name": "Better hook winch", "price": 900, "adds": {"hook_cooldown": -4.0}, "about": "Winds the grappling hook back in faster."},
}
## Gold for one point of the Lasta's hull.
const LASTA_REPAIR_GOLD := 5
## Where the Lasta is repaired, and which parts are sold there (GameUI "shipyard_<id>").
const LASTA_YARDS := {
	"otpornik": {"title": "Otpornik Yard", "parts": ["plating_1"],
		"about": "The foreman walks along the Lasta's side, knocks on the hull every few steps and writes down the hollow ones."},
	"smokva_plug": {"title": "Plug and Ekran", "parts": ["loaders"],
		"about": "Plug clips two cables to the Lasta's hull and Ekran shows a welding spark. \"He does plates. He does motors. He does it all night, if nobody unplugs him.\""},
	"smokva_fivecap": {"title": "Fivecap's Other Pocket", "parts": ["tnt"], "repair": false,
		"about": "\"Project number three.\" Fivecap looks round, then shows you a very small barrel. \"The big ones are behind the fig tree. Don't smoke there.\""},
	"skamp": {"title": "Skamp Boat Store", "parts": ["winch"],
		"about": "Plates, tar and caulking iron lie on the bench by the boat. A slate says: TAKE WHAT YOUR SHIP NEEDS, PUT THE GOLD IN THE TAR TIN. WE COUNT ON SUNDAYS."},
	"phoenix": {"title": "Phoenix Spaceport", "parts": ["plating_1", "plating_2", "winch"],
		"about": "The engineers keep a stack of Breecian plates by the pad, painted red on one side. They promise to put the red side in."},
	"kalafat": {"title": "Kalafat Building Berths", "parts": [],
		"about": "Master Ante has plates left over from the flagship. He looks at the Lasta the way a doctor looks at a man who says he feels fine."},
	"dijkhaven": {"title": "Dijkhaven Engine Works", "parts": ["plating_1", "plating_2", "winch"],
		"about": "Coils are the Navy's. Plates and winches the works sells at the side door, to anyone with gold and a ship on the wrong side of a dike."},
	"touch": {"title": "Touch Smithy", "parts": [],
		"about": "The Lasta isn't here, but Veki knows every plate on her by heart. The smith cuts them to her numbers and marks each one, so they fit when you are back with her."},
}

const CROP_BY_TILE_ID := {
	8: "potato",
	9: "carrot",
	10: "tomato",
	11: "grape",
}

static func item(item_id: String) -> Dictionary:
	return ITEMS.get(item_id, {})

# Armor stops most of a weak hit and little of a strong one. It only works on
# the first ARMOR_REACH × armor points of a hit (at most ARMOR_REACH_MAX), so
# Wooden 5, Bronze 10, Iron 15, Tvrdium 20; the rest of a big hit passes
# through in full. Within that part: part × part ÷ (part + ARMOR_WEIGHT × armor).
const ARMOR_WEIGHT := 4.0
const ARMOR_REACH := 5
const ARMOR_REACH_MAX := 20

static func armored_damage(damage: int, armor: int) -> int:
	if damage <= 0:
		return 0
	if armor <= 0 or phased_blow:
		return damage
	var covered := mini(damage, mini(ARMOR_REACH * armor, ARMOR_REACH_MAX))
	var through := float(covered * covered) / (covered + ARMOR_WEIGHT * armor)
	return maxi(1, roundi(through) + damage - covered)

static func weapon_damage(definition: Dictionary) -> int:
	return int(definition.get("damage", {1: 4, 2: 10, 3: 24}.get(int(definition.get("power", 1)), 4)))

static func job(job_id: String) -> Dictionary:
	return JOBS.get(job_id, {})

static func enemy(enemy_id: String) -> Dictionary:
	return ENEMIES.get(enemy_id, {})

static func ship(ship_id: String) -> Dictionary:
	return SHIPS.get(ship_id, {})
