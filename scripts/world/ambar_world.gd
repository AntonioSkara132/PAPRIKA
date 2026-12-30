class_name AmbarWorld
extends GameWorld

## Pajser, the city on Ambar where Julius lives. Built by
## tools/build_ambar_world.py from the approved concept
## (tools/create_ambar_concept.py).
##
## Outside: the western meadow where the Lasta lands, the market, the cap walk
## over the roofs, the square with the fountain, the east gate and its watch
## post, the mushroom farms in the south, and Julius's walled palace garden in
## the north, up to the palace door. The separate areas lie below the outside,
## each in its own slot, and the camera stays inside the one the player is in
## (area()). Using one end of a link in LINKS puts the party at the marker named
## after it.
##
## The Lasta flies here from Smokva once Davor wears Dvornik's Elite Armor
## (GameState.AMBAR_UNLOCK_FLAG). The party is the Lastans: the MC, Donat, Davor
## and Opto (TravelParty, as on Smokva). Pumpoo's Snow Turtles came with them.
##
## The chapter has two parts, the fight in the city and then the palace. Each
## step is a flag with FLAG_PREFIX in GameState.defeated_persistent_enemies,
## so a save at any step loads there:
##  1. "julius_met": the Lasta lands in peace. Julius waits at the edge of the
##     meadow, asks whether the Lastans have decided to join him, hears no, says
##     they will pay for it and teleports out (julius_scene).
##  2. "market_won": the market, three waves of hackers (regular, Phase,
##     Pyjama and Jumpsuit), with the Turtles fighting beside the Lastans.
##     Then the squad splits: the Turtles go south to the farm, Donat and Opto
##     to the east gate (_sync_split), and the MC and Davor to Luster.
##  3. Optional: four Jumpsuit hackers on the cap walk over the roofs
##     ("capwalk_won"), and four small groups of hackers in the streets
##     ("street_1_won" to "street_4_won").
##  4. "eastgate_won": Puffa and Ruff with three Jumpsuit hackers. Ruff throws
##     a chain that holds whoever it catches (SmokvaBrawler.chain_hook) and
##     Puffa dashes at them; a pink afterimage runs each of Puffa's dashes
##     again (dash_echo); Ruff's decoy has RUFF_DECOY_HEALTH. Walking up to
##     Donat and Opto, Donat asks whether to start; all four fight it then.
##     Left alone, they win it on their own and come up the street when the
##     MC reaches the palace gate.
##  5. "farm_won": the Turtles against the four Kiwis at the southern farm.
##     Walking up to it joins the fight ("farm_helped"). Left alone, the
##     Turtles win it on their own: Pumpoo says so on the radio when the MC
##     reaches the palace gate.
##  6. "luster_won": Luster on top of the watch tower in the west, against
##     the MC and Davor (who gets a bow). He stays up there
##     (SmokvaBrawler.perched) and his bolts come down over the walls; each
##     ring is followed by four pink copies, five below half his health.
##     Arrows aimed up at him fly over the tower and hit him. The bouncy cap
##     at the foot throws the party onto the roof, where he fights close.
##     Hackers come running as his health drops (LUSTER_HELP).
##  7. "yard_won": the Fire Ring hacker (FireRingHacker) in the palace-gate
##     yard, against the MC alone while the others wait outside. This ends
##     the fight in the city.
##  8. "palace_entered" and "hall_won": at the palace door Davor stays outside
##     with Mr. CarrotNose and Shelly (_away), and the MC, Donat and Opto go in
##     with Pumpoo, Sandro and Fidger. Two waves of palace guards in the
##     entrance hall. Then they split: the Turtles take the gallery door, the
##     Lastans the stairs down to the kitchen.
##  9. "pjeskers_won": in the kitchen a cook stirs a pot at the stoves. He is
##     Colonel Pjeskers (PjeskersBoss); walking up to him gives him away.
##     He fights beside his kitchen hackers, among his traps (KitchenTrap),
##     and runs up the service stairs at a third of his health. Meanwhile
##     Cena has killed Sandro and Fidger in the gallery.
## 10. "cena_won": in the gallery Pumpoo kneels by them and warns that the
##     enemy cannot be seen. Cena (CenaBoss) against the Lastans and Pumpoo;
##     he too runs off at a third of his health.
## 11. "ballroom_met": up the side stairs from the gallery, the ballroom.
##     Julius waits on the stage with Flasta, Pjeskers and Cena, and Nikola
##     stands apart by the street wall (_ballroom_scene). After the talk Nikola
##     dashes at the MC and carries him out through the wall (_nikola_charge);
##     the hole stays. The MC is out of the palace from then on (mc_away):
##     the player is in Opto's body (OPTO_INDEX), with Donat and Pumpoo.
## 12. "ballroom_won": Flasta (FlastaBoss), Pjeskers and Cena against Donat,
##     Opto and Pumpoo, all three to the end. Pjeskers cooks at the buffet,
##     and Pumpoo sprays ice for Cena's prints (on his own,
##     and on B the way the player's body faces: order_ice). The fight is lost when Donat
##     and Opto are both down. The MC and Davor against Nikola in the market
##     after it are not built yet.
## 13. "nikola_thrown": the MC alone against Nikola (NikolaBoss) on the cap
##     walk. Nikola flies and can only be hit just after he lands. The MC
##     cannot win: at NIKOLA_THROW_SHARE of his health, or after
##     NIKOLA_THROW_SECONDS, Nikola throws him off the caps into the market.
## 14. "nikola_half": Davor comes running into the market ("Hey you, try to
##     fight someone your size") and the MC and Davor fight Nikola there. His
##     arrows reach Nikola in the air. At NIKOLA_HALF_SHARE of Nikola's health
##     Julius comes; that part is not built yet.
##
## Every fight uses the arena's two teams (AmbarTeams, from ArenaTeams):
## team 0 is the Lastans and the Turtles, team 1 the hackers, Parrots and
## Kiwis. Fighters are registered when a fight starts and the team settings
## are taken off again when it ends (_end_fight). A hit that would knock the
## player out ends the fight instead, and only that fight starts again, from
## its current wave.

const AMBAR_MAP := "res://maps/ambar.tmj"
const OUTSIDE_RECT := Rect2(0, 0, 1280, 1008)
const AREAS := {
	"capwalk": "THE CAP WALK",
	"inn_room": "THE INN",
	"inn_upper": "THE INN · THE UPPER ROOM",
	"farm_cellar": "THE FARM CELLAR",
	"mayor_office": "THE MAYOR'S OFFICE",
	"tower_top": "THE WATCH TOWER · THE ROOF",
	"palace_hall": "THE PALACE · ENTRANCE HALL",
	"palace_kitchen": "THE PALACE · BASEMENT KITCHEN",
	"palace_gallery": "THE PALACE · PORTRAIT GALLERY",
	"palace_ballroom": "THE PALACE · BALLROOM",
	"palace_office": "THE PALACE · THE OFFICE",
	"palace_cell": "THE PALACE · THE CELL",
}
const LINKS := {
	"capwalk_west": "capwalk_west_end_at", "capwalk_west_end": "capwalk_west_at",
	"capwalk_east": "capwalk_east_end_at", "capwalk_east_end": "capwalk_east_at",
	"inn_door": "inn_room_door_at", "inn_room_door": "inn_door_at",
	"inn_stairs": "inn_upper_stairs_at",
	"inn_room_stairs": "inn_upper_stairs_at", "inn_upper_stairs": "inn_room_stairs_at",
	"farm_hatch": "cellar_hatch_at", "cellar_hatch": "farm_hatch_at",
	"mayor_house_door": "mayor_office_door_at", "mayor_office_door": "mayor_house_door_at",
	"tower_top_down": "tower_down_at",
	"palace_door": "palace_hall_arrive_at", "palace_hall_door": "palace_door_at",
	"kitchen_stairs_top": "kitchen_arrive_at", "kitchen_stairs_up": "kitchen_stairs_top_at",
	"turtles_split_exit": "gallery_arrive_at", "gallery_door": "turtles_split_exit_at",
	"gallery_ballroom_door": "ballroom_arrive_at", "ballroom_stairs": "gallery_ballroom_door_at",
	"gallery_office_door": "office_door_at", "office_door": "gallery_office_door_at",
	"kitchen_cell_door": "cell_door_at", "cell_door": "kitchen_cell_door_at",
}
const SPOTS := {
	"capwalk_west": "Climb the stairs to the cap walk",
	"capwalk_west_end": "Go down the stairs to the market",
	"capwalk_east": "Climb the stairs to the cap walk",
	"capwalk_east_end": "Go down the stairs to the square",
	"inn_door": "Go into the inn",
	"inn_room_door": "Go out to the street",
	"inn_stairs": "Climb the outside stairs to the upper room",
	"inn_room_stairs": "Go up to the upper room",
	"inn_upper_stairs": "Go down to the inn",
	"farm_hatch": "Climb down into the farm cellar",
	"cellar_hatch": "Climb up to the farm",
	"mayor_house_door": "Go into the Mayor's house",
	"mayor_office_door": "Go out to the street",
	"tower_bounce": "Jump on the bouncy cap",
	"tower_top_down": "Climb down the ladder",
	"lasta_door": "Board the Lasta",
	"fountain": "Look at the fountain",
	"bakery": "Look at the bakery",
	"apothecary": "Look at the apothecary",
	"trinkets": "Look at the amber stall",
	"watch_post": "Look at the watch post",
	"palace_door": "Look at the palace door",
	"palace_hall_door": "Go out to the palace yard",
	"kitchen_stairs_top": "Go down to the kitchen",
	"kitchen_stairs_up": "Go up to the entrance hall",
	"turtles_split_exit": "Go into the portrait gallery",
	"gallery_door": "Go back to the entrance hall",
	"gallery_ballroom_door": "Go up to the ballroom",
	"ballroom_stairs": "Go down to the gallery",
	"service_stairs": "Look at the service stairs",
	"inn_bar": "Look at the bar",
	"cellar_shelves": "Look at the shelves",
	"mayor_seat": "Look at the Mayor's chair",
	"gallery_office_door": "Go through the green door",
	"office_door": "Go back to the gallery",
	"office_desk": "Look at the desk",
	"office_shelves": "Look at the shelves",
	"office_cabinet": "Look at the cabinet",
	"office_globe": "Look at the globe",
	"kitchen_cell_door": "Open the low door",
	"cell_door": "Go back up to the kitchen",
	"cell_blanket": "Look at the blanket",
	"cell_horse": "Look at the toy horse",
	"cell_drawings": "Look at the drawings on the wall",
	"cell_hopscotch": "Look at the chalk on the floor",
	"cell_bowls": "Look at the bowls",
	"cell_bucket": "Look at the bucket",
	"cell_vent": "Look at the vent",
}
const LOOKS := {
	"fountain": "A round fountain of yellow stone. Amber beads are set into its rim, and the water runs out of a carved mushroom.",
	"bakery": "Mushroom bread, mushroom pies and a sweet roll with amber-coloured honey. The shutters are down.",
	"apothecary": "Jars of dried caps and powders on every shelf. A sign in the window says the owner is out until the trouble is over.",
	"trinkets": "Amber beads, amber rings and a whole fly in a lump of amber the size of a fist. Nobody is selling today.",
	"watch_post": "A wooden lookout over the east gate. The ladder has been pulled up.",
	"palace_door": "Tall doors of green wood with silver handles. They are shut, and for now the fight is out here.",
	"service_stairs": "Narrow stairs up to the ballroom. Pjeskers barred them from the other side; something heavy is pushed against the planks.",
	"inn_bar": "Mushroom beer in clay mugs, and a barman who has seen everything and says none of it.",
	"cellar_shelves": "Spawn trays, sacks of straw and rows of jars. It smells of earth and wet wood.",
	"mayor_seat": "A high chair behind a wide desk. Over it hangs a portrait of the Mayor, and behind the portrait, smaller, a portrait of Julius.",
	"office_shelves": "Account books from floor to ceiling, in wine, green and grey bindings, a year on every spine. The oldest go back to before the Fall.",
	"office_cabinet": "A cabinet of drawers, every one locked. Somebody has scratched at the lock of the bottom one and given up.",
	"office_globe": "A globe of the planets Julius traded with. Little silver pins stick out of a dozen of them.",
	"cell_blanket": "A patchwork blanket on a heap of straw, folded small. Next to it a pillow no bigger than a loaf of bread.",
	"cell_horse": "A wooden horse on wheels, lying on its side. One wheel has been mended with string.",
	"cell_drawings": "Chalk on the wall: a sun, a house, two stick figures holding hands. Next to them, rows of tally marks. Somebody was counting days.",
	"cell_hopscotch": "A hopscotch chalked on the floorboards, the numbers in a child's hand.",
	"cell_bowls": "Tin bowls and a cup. One bowl still has a crust of barley in it.",
	"cell_bucket": "A water bucket, half full. A tin cup floats in it.",
	"cell_vent": "A barred vent high in the wall. The noise of the stoves comes through it, and the smell of onions.",
}
## Julius's ledger: the sprite on the office desk and the pages read from it.
const LEDGER_ON_DESK := "res://assets/art/ambar/office_ledger.png"
const LEDGER_PAGES := "res://assets/art/ambar/ledger_pages.png"
var ledger_sprite: Sprite2D
const FLAG_PREFIX := "ambar_"
## Asks the main scene for the Bjelko flashback (FlashbackWorld), which the
## MC dreams after Julius is erased.
signal dream_requested
## The fights in the city: the waves of team 1 (each a list of [enemy id,
## marker]), whether the Turtles fight in it and where they start, whether the
## MC fights alone, and the flag set when it is won.
const FIGHTS := {
	"market": {"flag": "market_won", "turtles": ["market_center", "market_center", "market_center", "market_center", "market_center"], "waves": [
		[["hacker", "market_wave_1"], ["hacker", "market_wave_1"], ["phase_hacker", "market_wave_1"], ["phase_hacker", "market_wave_2"]],
		[["void_hacker", "market_wave_2"], ["phase_hacker", "market_wave_2"], ["hacker", "market_wave_3"], ["hacker", "market_wave_3"]],
		[["void_hacker", "market_wave_3"], ["void_hacker", "market_wave_1"], ["hacker_trooper", "market_wave_2"], ["hacker_trooper", "market_wave_3"]],
	]},
	# Small groups in the streets between the fronts, after the market.
	"street_1": {"flag": "street_1_won", "street": true, "waves": [
		[["hacker", "street_hackers_1"], ["hacker", "street_hackers_1"], ["phase_hacker", "street_hackers_1"]],
	]},
	"street_2": {"flag": "street_2_won", "street": true, "waves": [
		[["void_hacker", "street_hackers_2"], ["hacker", "street_hackers_2"]],
	]},
	"street_3": {"flag": "street_3_won", "street": true, "waves": [
		[["hacker_trooper", "street_hackers_3"], ["phase_hacker", "street_hackers_3"], ["hacker", "street_hackers_3"]],
	]},
	"street_4": {"flag": "street_4_won", "street": true, "waves": [
		[["hacker", "street_hackers_4"], ["hacker", "street_hackers_4"], ["phase_hacker", "street_hackers_4"]],
	]},
	"capwalk": {"flag": "capwalk_won", "waves": [
		[["hacker_trooper", "capwalk_hacker_1"], ["hacker_trooper", "capwalk_hacker_2"], ["hacker_trooper", "capwalk_hacker_3"], ["hacker_trooper", "capwalk_hacker_4"]],
	]},
	"eastgate": {"flag": "eastgate_won", "waves": [
		[["parrot_puffa", "puffa_spot"], ["parrot_ruff", "ruff_spot"], ["hacker_trooper", "east_gate"], ["hacker_trooper", "east_gate"], ["hacker_trooper", "east_gate"]],
	]},
	"farm": {"flag": "farm_won", "turtles": ["turtle_1", "turtle_2", "turtle_3", "turtle_4", "turtle_5"], "waves": [
		[["kiwi_scoot", "kiwi_1"], ["kiwi_snoot", "kiwi_2"], ["kiwi_burrow", "kiwi_3"], ["kiwi_flaps", "kiwi_4"]],
	]},
	"luster": {"flag": "luster_won", "waves": [
		[["parrot_luster", "luster_tower_seen"]],
	]},
	"yard": {"flag": "yard_won", "alone": true, "waves": [
		[["firering_hacker", "luster_spot"]],
	]},
	# The palace. "turtle_kinds" names the Turtles in the fight, "help" the
	# hackers who come as the Sokol's health drops (as LUSTER_HELP), and
	# "escape" that the fight is won when the Sokol runs off.
	"hall": {"flag": "hall_won", "turtles": ["palace_hall_arrive_at", "palace_hall_arrive_at", "palace_hall_arrive_at"], "turtle_kinds": ["pumpoo", "sandro", "fidger"], "waves": [
		[["palace_guard", "guard_1"], ["palace_guard", "guard_2"], ["palace_guard", "guard_5"], ["palace_crossbow", "guard_3"], ["palace_crossbow", "guard_4"]],
		[["palace_guard", "guard_1"], ["palace_guard", "guard_2"], ["hacker", "guard_5"], ["phase_hacker", "guard_5"], ["palace_crossbow", "guard_3"], ["palace_crossbow", "guard_4"]],
	]},
	"kitchen": {"flag": "pjeskers_won", "escape": true, "waves": [
		[["pjeskers", "pjeskers_stove"], ["hacker", "kitchen_guard_1"], ["palace_guard", "kitchen_guard_2"], ["hacker_trooper", "kitchen_guard_2"],
			["palace_crossbow", "kitchen_guard_3"], ["palace_guard", "kitchen_guard_3"]],
	], "help": [
		[0.66, [["hacker", "service_stairs"], ["phase_hacker", "service_stairs"]]],
	]},
	"cena": {"flag": "cena_won", "escape": true, "turtles": ["pumpoo_gallery"], "turtle_kinds": ["pumpoo"], "waves": [
		[["cena", "cena_start"]],
	]},
	# The three Sokoli fight to the end here, against Donat, Opto and Pumpoo.
	"ballroom": {"flag": "ballroom_won", "turtles": ["ballroom_pumpoo"], "turtle_kinds": ["pumpoo"], "waves": [
		[["flasta", "flasta_ballroom"], ["pjeskers", "pjeskers_ballroom"], ["cena", "cena_ballroom"]],
	]},
	# The MC alone against Nikola on the cap walk. It cannot be won: it ends
	# with Nikola throwing the MC off the caps (_nikola_throw). "start" is
	# where the MC stands when it starts.
	"nikola_caps": {"flag": "nikola_thrown", "alone": true, "start": "capwalk_hacker_1", "waves": [
		[["nikola", "capwalk_bridge"]],
	]},
	# The MC and Davor against Nikola in the market, up to half his health
	# (NIKOLA_HALF_SHARE), when Julius comes.
	"nikola_market": {"flag": "nikola_half", "waves": [
		[["nikola", "market_wave_2"]],
	]},
	# After Davor's death: the MC, flying, alone against Nikola from half his
	# health; at NIKOLA_CAPS_SHARE he pulls back over the caps.
	"nikola_air": {"flag": "nikola_beaten", "alone": true, "stay": true, "waves": [
		[["nikola", "market_wave_2"]],
	]},
}
## On the cap walk Nikola throws the MC off once the MC's health is down to
## NIKOLA_THROW_SHARE, or after NIKOLA_THROW_SECONDS. The fall leaves the MC
## with NIKOLA_FALL_SHARE of his health.
const NIKOLA_THROW_SHARE := 0.3
const NIKOLA_THROW_SECONDS := 60.0
const NIKOLA_FALL_SHARE := 0.25
## Where the MC lands in the market.
const NIKOLA_FALL_MARKER := "market_center"
## The caps of the cap walk, as [centre x, centre y, half-width] in the
## pixels of the area drawing (tools/build_ambar_world.py capwalk_area); the
## map shows it at CAP_SCALE from capwalk_rect_origin + CAP_SHIFT. A cap's
## walkable top is an ellipse CAP_HALF_HEIGHT high.
const CAPS := [[50, 48, 24], [110, 58, 23], [165, 48, 23], [275, 58, 26], [340, 48, 25], [405, 58, 23]]
const CAP_SCALE := 2.0
const CAP_SHIFT := Vector2(0, 4)
const CAP_HALF_HEIGHT := 40.0
## Seconds into the cap-walk fight at which Nikola smashes a cap. The first
## breaks a piece off the edge of the MC's cap; each one after it knocks out
## a whole cap next to the MC, with its bridges, until the MC cannot get away.
const NIKOLA_SMASH_SECONDS := [12.0, 24.0, 34.0, 44.0]
const CAP_SMASH_ART := "res://assets/art/ambar/cap_smash/"
## In the market Nikola flies inside this rectangle round market_center.
const NIKOLA_MARKET_REACH := Vector2(230, 150)
## Julius comes when Nikola is down to this share of his health; the market
## fight stops there.
const NIKOLA_HALF_SHARE := 0.5
## In the market Nikola's armour is lower than on the caps, so the MC and
## Davor can bring him to half.
const NIKOLA_MARKET_ARMOR := 4
## A body Nikola throws into a wall or a house takes WALL_SLAM_DAMAGE.
const WALL_SLAM_DAMAGE := 24
## Davor's arrows hit Nikola in the air within this distance of him.
const NIKOLA_ARROW_REACH := 18.0
## What Nikola breaks in the market, by map sprite name: the stalls (his dives
## smash them flat, and he rips them up to throw) and the small mushroom houses
## (bodies thrown into them knock a hole in the wall; he lifts whole ones).
const MARKET_STALLS := ["sprite_183", "sprite_184", "sprite_192", "sprite_223", "sprite_224", "sprite_241"]
const MARKET_HOUSES := ["sprite_174", "sprite_178", "sprite_182", "sprite_188", "sprite_194", "sprite_199", "sprite_220", "sprite_222", "sprite_236", "sprite_243", "sprite_250"]
const MARKET_SMASH_ART := "res://assets/art/ambar/market_smash/"
## How far from Nikola a stall or house may be for him to fetch it.
const NIKOLA_PROP_REACH := 150.0
const NIKOLA_HOUSE_SHARE := 0.4
## Julius at Nikola's half: he glitches the ground under the MC, who sinks into
## it and is held there in gold (julius_gold sprites, anchors.json).
const GOLD_ART := "res://assets/art/ambar/julius_gold/"
const GOLD_SINK := 12.0
const GOLD_PHASE_SINK := 6.0
## The ending: Davor's body lies here in the market (offset from market_center),
## and the MC finds the Banishing arrow on him within DAVOR_BODY_REACH.
const DAVOR_BODY_OFFSET := Vector2(16, -4)
const DAVOR_BODY_REACH := 30.0
const DAVOR_ART := "res://assets/art/engineeria/davor_armored.png"
## Ground glitch colours: Julius's, and the MC's (version B of the ending concept).
const JULIUS_GLITCH := [Color("46f0f0"), Color("ff3cdc")]
const MC_GLITCH := [Color("4a8cff"), Color("ffd23c")]
const VOID_DARK := Color("1a0e26")
const VOID_EDGE := Color("9b5cff")
## Then the player is Davor against Nikola, until Davor is down to this share
## of his health or the time runs out; then Julius kills him.
const DAVOR_LAST_SHARE := 0.15
const DAVOR_LAST_SECONDS := 30.0
## How high the MC hangs over the crater after he breaks out (only drawn so far).
const MC_AIR_LIFT := 18.0
## In the air fight Nikola pulls back over the caps at this share of his health.
const NIKOLA_CAPS_SHARE := 0.25
## How close the controlled body must come to a fight's marker to start it.
const FIGHT_TRIGGERS := {"market": ["market_center", 120.0], "eastgate": ["eastgate_fight", 110.0],
	"farm": ["farm_south_fight", 110.0], "luster": ["tower_down_at", 70.0],
	"street_1": ["street_hackers_1", 80.0], "street_2": ["street_hackers_2", 80.0],
	"street_3": ["street_hackers_3", 80.0], "street_4": ["street_hackers_4", 80.0]}
## How close the controlled body must come to the palace gate for the yard.
const PALACE_GATE_REACH := 40.0
## The Luster fight: an arrow flying within LUSTER_AIM_DEGREES of the tower
## top flies over the tower walls, and hits him within LUSTER_HIT_RADIUS of it.
const LUSTER_AIM_DEGREES := 25.0
const LUSTER_HIT_RADIUS := 26.0
## Hackers who come running to the tower when Luster's health drops to each
## share, as [enemy id, marker] pairs.
const LUSTER_HELP := [
	[0.66, [["hacker", "tower_street_2"], ["hacker", "tower_street_3"]]],
	[0.33, [["hacker", "tower_street_1"], ["phase_hacker", "tower_street_4"]]],
]
## Davor's bow while Luster is up on the tower.
const TOWER_BOW := 150.0
const TURTLE_KINDS := ["pumpoo", "sandro", "fidger", "carrotnose", "shelly"]
## The Turtles who go into the palace, and those who stay outside with Davor.
## Cena kills Sandro and Fidger in the gallery.
const INSIDE_TURTLES := ["pumpoo", "sandro", "fidger"]
const OUTSIDE_TURTLES := ["carrotnose", "shelly"]
const DEAD_TURTLES := ["sandro", "fidger"]
## Where Davor stands, from palace_door_at, while he keeps the door.
const DAVOR_DOOR := Vector2(-24, 10)
## How close the controlled body must come to the cook to give him away.
const COOK_REACH := 36.0
## In the gallery Pumpoo sprays ice on the floor this often (SnowTurtle).
const CENA_SPRAY_SECONDS := 5.0
## See _keep_paths_off_walls.
const WALL_STEP_COST := 4.0
## The kitchen traps: a stove flare reaches this far over the floor below its
## marker, and the pot rack swings across this much round its table.
const STOVE_FLAME := Rect2(-10, -12, 20, 64)
const RACK_SWING := Rect2(-80, -36, 160, 72)
const GUARD_ART := "res://assets/art/ambar/%s.png"
const TURTLE_NAMES := {"pumpoo": "Pumpoo", "sandro": "Sandro", "fidger": "Fidger", "carrotnose": "Mr. CarrotNose", "shelly": "Shelly"}
const HACKER_ART := "res://assets/art/hacker.png"
const ROCK_ART := "res://assets/art/rock/%s.png"
const PARROT_ART := "res://assets/art/smokva/hackers/%s.png"
const LASTA_TEXTURE := "res://assets/art/otpornik/lasta.png"
const LASTA_SCALE := 0.75
const JULIUS_ART := "res://assets/art/julius/julius.png"
const JULIUS_TELEPORT_ART := "res://assets/art/julius/julius_teleport.png"
## The Sokoli in the ballroom, as [art, marker] by name.
const BALLROOM_CAST := {
	"Flasta": ["res://assets/art/ambar/flasta.png", "flasta_ballroom"],
	"Pjeskers": ["res://assets/art/ambar/pjeskers.png", "pjeskers_ballroom"],
	"Cena": ["res://assets/art/ambar/cena.png", "cena_ballroom"],
	"Nikola": ["res://assets/art/ambar/nikola.png", "nikola_ballroom"],
}
## The ballroom wall Nikola breaks (tools/create_ballroom_sprites.py), each
## centred on the ballroom_wall_break marker.
const WALL_CRACKS_ART := "res://assets/art/ambar/ballroom_wall_cracks.png"
const WALL_HOLE_ART := "res://assets/art/ambar/ballroom_wall_hole.png"
const BRICK_ART := "res://assets/art/ambar/ballroom_brick.png"
## Nikola's charge: the dash to the MC, the run with him to the wall, the
## moment the wall holds, and the way out into the street.
const CHARGE_DASH_SECONDS := 0.3
const CHARGE_CARRY_SECONDS := 0.35
const CHARGE_CRACK_SECONDS := 0.2
const CHARGE_OUT_SECONDS := 0.5
const BRICKS := 16
## Where the MC is while he is out of the palace (mc_away).
## The party key index of Opto's body (Donat 1, Davor 2, Opto 3): the ballroom
## is played as Opto.
const OPTO_INDEX := 3
const MC_AWAY_MARKER := "market_center"
const TELEPORT_FRAME_SECONDS := 0.14
## Copies of each of Luster's bolt rings in front of the palace, fired one
## after another (one more below half his health).
const LUSTER_GLITCH_RINGS := 4
## Ruff's decoy at the east gate has this much health (on Smokva it pops
## after one hit).
const RUFF_DECOY_HEALTH := 90
## Where Donat and Opto wait at the east gate, from the eastgate_fight marker.
const EASTGATE_WAIT := [Vector2(-64, -14), Vector2(-64, 16)]
## Flaps' yolk, as SkampWorld.YOLK_SLOW.
const YOLK_SLOW := 0.45
const ICE_GRIP := 1.4
const ICE_SLIDE := 0.9
## Warm late-afternoon light over the mushrooms.
const DAY_LIGHT := Color(1.0, 0.95, 0.84)

var markers: Dictionary = {}
var area_rects: Dictionary = {}
var teams: AmbarTeams
var party: TravelParty
var party_donat: DonatFighter
var party_davor: RaidSoldier
var party_opto: OptoFighter
var veki: StationStaff
var lasta_sprite: Sprite2D
var light: CanvasModulate
## The Turtles while no fight is on: they stand and talk (StationStaff).
var turtle_staff: Dictionary = {}
var julius: Node2D
var julius_body: Sprite2D
var julius_fx: Sprite2D
var _julius_tween: Tween
## The fight going on (a key of FIGHTS), "" between fights, and its wave.
var fight := ""
var wave := 0
## Everyone of team 1 in the current wave, and the Turtles fighting.
var foes: Array[Enemy] = []
var turtles: Array[SnowTurtle] = []
var director: ArenaTurtleDirector
var _fight_held := false
var _fight_ending := false
var _benched: Array[Node2D] = []
## Donat and Opto while they hold the east gate on their own, away from the
## party (_sync_split).
var _away: Array[RaidSoldier] = []
## Set when the player walks on past Donat and Opto at the east gate; cleared
## once they are well away from it.
var _gate_passed := false
## How many groups of the fight's helpers (LUSTER_HELP, or the fight's "help")
## have come.
var _help_done := 0
## The cook at the stoves in the kitchen until he gives himself away, and
## whether the party has had its first look at him.
var cook: StationStaff
var _cook_seen := false
var _gallery_seen := false
## Sandro and Fidger lying in the gallery, by kind.
var _dead_turtles: Dictionary = {}
## The Sokoli standing in the ballroom by name (BALLROOM_CAST), and the hole.
var _ballroom_cast: Dictionary = {}
var _wall_hole: Sprite2D
## True from Nikola's dash until the lines after it: no fight starts meanwhile.
var _charging := false
## Seconds since the cap-walk fight with Nikola started.
var _nikola_seconds := 0.0
## How many of NIKOLA_SMASH_SECONDS have been asked for, which caps are gone,
## and which have lost a piece of their edge, by index into CAPS.
var _smashes_done := 0
var _caps_gone: Array[int] = []
## The market scenery Nikola broke (hidden), and the blocking rubble groups.
var _market_broken: Array[Node2D] = []
var _market_rubble: Array[String] = []
var _market_rubble_count := 0
## The gold trap's sprites round the MC, and Julius standing in the market.
var _gold: Array[Sprite2D] = []
## Davor's body in the market after Nikola falls, until Julius is erased.
var _davor_body: Sprite2D
## Everything drawn for the ending scene (glitch ring, streak, arrow, marks).
var _end_bits: Array[Node2D] = []
## True from the moment the MC kneels by Davor; the trigger must not start the
## ending again in the pauses between its scenes.
var _ending_started := false
var _gold_anchors: Dictionary = {}
var _julius_figure: Sprite2D
## Seconds of Davor's last fight, or below 0 when it is not on.
var _davor_last := -1.0
var _caps_bitten: Array[int] = []
var _smash_cap := -1
var _smash_kind := ""
var _cap_smash_info: Dictionary = {}
## Davor's own bow range, given back after the Luster fight.
var _davor_bow := 0.0
## Collision layers, masks and physics priorities of the party's bodies before
## they were put on team 0, put back when the fight ends.
var _saved_bodies: Dictionary = {}
var _spawned := 0
var _ice_drift: Dictionary = {}
var _spots: Dictionary = {}
var _talks: Dictionary = {}
var _camera_area := ""

func _ready() -> void:
	add_to_group("game_world")
	actors_root = Node2D.new()
	actors_root.name = "Actors"
	add_child(actors_root)
	tiled_loader = TiledLoader.new()
	tiled_loader.name = "TiledWorld"
	add_child(tiled_loader)
	if not tiled_loader.load_map(AMBAR_MAP):
		push_error("Ambar map could not be loaded.")
		return
	move_child(tiled_loader, 0)
	var dark := ColorRect.new()
	dark.name = "Dark"
	dark.color = Color.BLACK
	dark.position = Vector2(-640, -360)
	dark.size = tiled_loader.map_size + Vector2(1280, 720)
	dark.z_index = -20
	add_child(dark)
	move_child(dark, 0)
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(AMBAR_MAP))
	for layer: Dictionary in data["layers"]:
		if layer["name"] == "Markers":
			for point: Dictionary in layer["objects"]:
				markers[point["name"]] = Vector2(point["x"], point["y"])
	for id: String in AREAS:
		area_rects[id] = Rect2(marker(id + "_rect_origin"), marker(id + "_rect_end") - marker(id + "_rect_origin"))
	teams = AmbarTeams.new(self)
	add_child(teams)
	process_physics_priority = ArenaTeams.SLOT_START - 50
	_spawn_player(GameState.AMBAR_ARRIVAL, "res://art/concepts/source/player.png")
	player.respawn_position = marker("respawn")
	player.respawn_location_name = "Pajser"
	teams.mc = player
	light = CanvasModulate.new()
	light.name = "Light"
	light.color = DAY_LIGHT
	add_child(light)
	var lasta_at := marker("lasta_at")
	lasta_sprite = _sprite_at(LASTA_TEXTURE, lasta_at, LASTA_SCALE, lasta_at.y + 112.0 * LASTA_SCALE)
	lasta_sprite.name = "Lasta"
	veki = StationStaff.new()
	veki.name = "Veki"
	veki.configure("ambar:veki", "Veki", "res://assets/art/iskra/npcs/veki.png", _walkable(marker("lasta_door") + Vector2(16, 6)))
	actors_root.add_child(veki)
	veki.service_requested.connect(func(_id: String, _title: String) -> void: talk_to_veki())
	_spawn_spots()
	_keep_paths_off_walls()
	_spawn_turtle_staff()
	_spawn_cook()
	_spawn_julius()
	GameState.health_changed.connect(_on_health_changed)
	apply_loaded_state()

func marker(id: String) -> Vector2:
	return Vector2(markers.get(id, GameState.AMBAR_ARRIVAL))

## Which area `at` is in (the controlled body by default): "city" outside, a
## key of AREAS, or "" for the empty space between the areas.
func area(at: Vector2 = Vector2.INF) -> String:
	var spot := controlled_actor().global_position if at == Vector2.INF and player != null else at
	if OUTSIDE_RECT.has_point(spot):
		return "city"
	for id: String in area_rects:
		if (area_rects[id] as Rect2).grow(32.0).has_point(spot):
			return id
	return ""

func _area_rect() -> Rect2:
	var id := area()
	return area_rects[id] if area_rects.has(id) else OUTSIDE_RECT

## TravelParty calls this when the player switches bodies (1-4), so the
## camera follows whoever is being played.
func _camera_on(body: Node2D) -> void:
	if _camera == null or not is_instance_valid(body) or _camera.get_parent() == body:
		return
	_camera.reparent(body)
	_camera.position = Vector2(0, -24)
	_camera.make_current()
	refresh_camera()

func refresh_camera() -> void:
	if _camera == null:
		return
	var rect := _area_rect()
	var view := get_viewport_rect().size / _camera.zoom
	var grow := Vector2(maxf(0.0, view.x - rect.size.x), maxf(0.0, view.y - rect.size.y)) / 2.0
	_camera.limit_left = int(rect.position.x - grow.x)
	_camera.limit_right = int(rect.end.x + grow.x)
	_camera.limit_top = int(rect.position.y - grow.y)
	_camera.limit_bottom = int(rect.end.y + grow.y)
	_camera.reset_smoothing()

func location_title() -> String:
	var id := area()
	return "PAJSER · " + String(AREAS[id]) if AREAS.has(id) else "PAJSER · THE CITY"

func story_status_text() -> String:
	var body := party.controlled_name() if party != null else "your own body"
	match fight:
		"market":
			return "The market, wave %d of %d. The Turtles fight with you. You are in %s." % [wave + 1, (FIGHTS["market"]["waves"] as Array).size(), body]
		"capwalk":
			return "Jumpsuit hackers on the cap walk. You are in %s." % body
		"street_1", "street_2", "street_3", "street_4":
			return "Julius's hackers in the street. You are in %s." % body
		"eastgate":
			return "Puffa and Ruff at the east gate, with Donat and Opto. You are in %s." % body
		"farm":
			return "The Turtles and the Lastans against the Kiwis on the mushroom farm. You are in %s." % body
		"yard":
			return "The Fire Ring hacker in the palace yard, you alone. Step through the gaps; back off when the ground glows red."
		"hall":
			return "Palace guards in the entrance hall, wave %d of %d. Pumpoo, Sandro and Fidger fight with you. You are in %s." % [wave + 1, (FIGHTS["hall"]["waves"] as Array).size(), body]
		"kitchen":
			return "Colonel Pjeskers in the kitchen. Hit him at the stove; keep off traps that glow or rattle. You are in %s." % body
		"cena":
			return "Cena in the gallery. Watch his footprints, and stay close to the others. B: Pumpoo sprays ice the way you face. You are in %s." % body
		"ballroom":
			return "Flasta, Pjeskers and Cena in the ballroom. Step back after Flasta's blow, the pink echo follows it. B: Pumpoo sprays ice the way you face. You are in %s." % body
		"nikola_market":
			return "Nikola in the market, against you and Davor. Davor's arrows reach him in the air; hit him yourself when he lands. You are in %s." % body
		"nikola_air":
			return "Nikola in the air, you flying. Your blows reach him up here: get off the red line, out of the red ring, and hit him." 
		"nikola_caps":
			return "Nikola on the cap walk, you alone. He can't be reached in the air: get off the red line, step out of the red ring, and hit him when he lands."
		"luster":
			var where := "on the roof with him" if area() == "tower_top" else "below the tower: shoot up at him, or jump on the bouncy cap at its foot"
			return "Luster on the watch tower, against you and Davor. You are %s. In %s." % [where, body]
	if not has_flag("julius_met"):
		return "Pajser, on Ambar. Julius's city. You are in %s." % body
	if not has_flag("market_won"):
		return "Julius's hackers are coming out into the market. Go and meet them, with the Turtles. You are in %s." % body
	if not has_flag("luster_won"):
		var east := " Donat and Opto hold the east gate against the Parrots." if not has_flag("eastgate_won") else ""
		var farm := " The Turtles are at the mushroom farm in the south." if not has_flag("farm_won") else ""
		return "Luster is up on the watch tower in the west.%s%s The cap walk over the market has hackers on it. You are in %s." % [east, farm, body]
	if not has_flag("yard_won"):
		return "Luster is down. The palace gate is in the north. You are in %s." % body
	if not has_flag("palace_entered"):
		return "The city is yours. The palace door is open. You are in %s." % body
	if not has_flag("hall_won"):
		return "Palace guards in the entrance hall. Davor keeps the door outside. You are in %s." % body
	if not has_flag("pjeskers_won"):
		return "The Turtles took the gallery. The kitchen is down the stairs in the east corner of the hall. You are in %s." % body
	if not has_flag("cena_won"):
		return "Pjeskers ran upstairs. Follow the Turtles through the gallery door in the hall. You are in %s." % body
	if not has_flag("ballroom_met"):
		return "Pjeskers and Cena got away upstairs. The ballroom is up the side stairs at the end of the gallery. You are in %s." % body
	if not has_flag("ballroom_won"):
		return "Nikola carried the MC out through the wall. Flasta, Pjeskers and Cena are waiting. You are in %s." % body
	if not has_flag("nikola_thrown"):
		return "Nikola has the MC on the cap walk over the market."
	if not has_flag("nikola_half"):
		return "Nikola threw you off the caps into the market. Davor is coming."
	if not has_flag("nikola_beaten"):
		return "Davor is dead. Nikola is in the air over the market. Fly after him."
	if not has_flag("julius_erased"):
		return "Nikola is down. Davor lies in the market. Go to him."
	return "Julius is gone. The Ambar chapter is over; what comes next is not in the game yet."

func has_flag(id: String) -> bool:
	return GameState.defeated_persistent_enemies.has(FLAG_PREFIX + id)

func set_flag(id: String) -> void:
	if not has_flag(id):
		GameState.defeated_persistent_enemies.append(FLAG_PREFIX + id)
		GameState.military_changed.emit()

func _safe_loaded_position(saved: Vector2) -> Vector2:
	if saved.is_finite() and area(saved) != "" and tiled_loader.is_walkable_position(saved):
		return saved
	return marker("player_start")

func capture_player_position() -> void:
	GameState.remember_player_position(player.global_position)

func apply_loaded_state() -> void:
	_end_fight()
	player.global_position = _safe_loaded_position(GameState.player_position)
	player.velocity = Vector2.ZERO
	GameState.player_position = player.global_position
	_sync_party()
	for pair: Array in [["donat", party_donat], ["davor", party_davor], ["opto", party_opto]]:
		if is_instance_valid(pair[1]):
			GameState.apply_companion_health(pair[0], pair[1])
	_hide_julius()
	_sync_story()
	refresh_camera()
	if not has_flag("julius_met"):
		julius_scene.call_deferred()
	elif has_flag("julius_erased") and not has_flag("dream_done"):
		# A load after Julius, before the dream ended, starts the dream again.
		_pass_out.call_deferred()

func _on_player_respawned() -> void:
	super._on_player_respawned()
	_sync_party()
	refresh_camera()

func _sprite_at(texture: String, top_left: Vector2, scale_by: float, bottom_y: float) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = load(texture) as Texture2D
	sprite.centered = false
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.scale = Vector2(scale_by, scale_by)
	sprite.position = top_left
	sprite.z_index = 100 + int(bottom_y)
	add_child(sprite)
	return sprite

func _walkable(at: Vector2) -> Vector2:
	var spot := tiled_loader.nearest_walkable_position(at)
	return spot if spot.is_finite() else at

func walkable(at: Vector2) -> Vector2:
	return _walkable(at)

# ---------- places ----------

## In the palace rooms, a step onto an open cell beside a blocked one costs
## WALL_STEP_COST normal steps. A 12-pixel body walking the 8-pixel column next
## to a table overlaps the table by 2 pixels and catches on its corner, so
## paths keep one cell off furniture wherever a lane is wide enough.
func _keep_paths_off_walls() -> void:
	var cell := float(tiled_loader.tile_size.x)
	for area: String in ["palace_hall", "palace_kitchen", "palace_gallery", "palace_ballroom", "palace_office", "palace_cell"]:
		var from := marker(area + "_rect_origin")
		var to := marker(area + "_rect_end")
		if not from.is_finite() or not to.is_finite() or from == to:
			continue
		var y := from.y + cell * 0.5
		while y < to.y:
			var x := from.x + cell * 0.5
			while x < to.x:
				var at := Vector2(x, y)
				if tiled_loader.is_walkable_position(at):
					for side: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
						if not tiled_loader.is_walkable_position(at + side * cell):
							tiled_loader.set_walk_cost(at, WALL_STEP_COST)
							break
				x += cell
			y += cell

func _spawn_spots() -> void:
	for id: String in SPOTS:
		var spot := SkampWorld.SkampSpot.new()
		spot.name = "Spot_" + id
		spot.spot_id = id
		spot.text = SPOTS[id]
		spot.global_position = marker(id)
		actors_root.add_child(spot)
		spot.used.connect(_on_spot)
		_spots[id] = spot

func move_player(to: Vector2) -> void:
	if party != null:
		party.move_all(to)
		_sync_split()
	else:
		player.global_position = to
	player.velocity = Vector2.ZERO
	GameState.remember_player_position(to)
	refresh_camera()
	var ui := _ui()
	if ui != null:
		ui.refresh_location()

func _on_spot(id: String) -> void:
	if id == "tower_bounce":
		_bounce_up()
		return
	if id == "tower_top_down" and fight == "luster":
		move_player(marker(LINKS[id]))
		return
	if id == "palace_door":
		if not has_flag("yard_won"):
			_tell("", LOOKS[id])
		elif fight != "":
			GameState.notify("Not now: finish this fight first.")
		else:
			_enter_palace()
		return
	var shut := _palace_way_shut(id)
	if shut != "":
		_tell("Donat", shut)
		return
	if LINKS.has(id):
		if fight != "":
			GameState.notify("Not now: finish this fight first.")
			return
		move_player(marker(LINKS[id]))
		_check_capwalk()
		return
	if id == "lasta_door":
		talk_to_veki()
	elif id == "office_desk":
		_office_desk()
	elif LOOKS.has(id):
		_tell("", LOOKS[id])

## The desk in Julius's office. The first time, the ledger lies open on it and
## the MC takes it (the story item julius_ledger, readable from the pack).
## Nothing here says what the KY in it are: that only becomes clear in Breecia.
func _office_desk() -> void:
	if has_flag("ledger_taken"):
		_tell("", "The green lamp still burns over the desk. Papers, an inkwell, and a clean square in the dust where the ledger lay.")
		return
	var lines := [
		_line("", "On the desk lies an account book in wine-red leather, open at pages 14 and 15. Dates, counts and sums, in a neat hand."),
		_line("Opto", "That's a lot of money. Who's Phoenix?"),
		_line("Donat", "Somebody who pays on time. Most of it, anyway."),
	]
	for line: Dictionary in lines:
		line["picture"] = LEDGER_PAGES
	lines.append(_line("", "You close the ledger and take it. Whatever Julius was selling, somebody will want to know."))
	_scene(lines, func() -> void:
		set_flag("ledger_taken")
		GameState.add_item("julius_ledger")
		_sync_clues()
		GameState.notify("Julius's Ledger is in your pack. Open the pack to read it again."))

## The ledger lies on the office desk until the MC takes it.
func _sync_clues() -> void:
	if ledger_sprite == null and markers.has("office_ledger_top_left"):
		var at := marker("office_ledger_top_left")
		ledger_sprite = _sprite_at(LEDGER_ON_DESK, at, 2.0, at.y + 24.0)
		ledger_sprite.name = "Ledger"
	if ledger_sprite != null:
		ledger_sprite.visible = not has_flag("ledger_taken")

## The bouncy cap at the foot of the watch tower throws the party up onto its roof.
func _bounce_up() -> void:
	if fight != "" and fight != "luster":
		GameState.notify("Not now: finish this fight first.")
		return
	move_player(marker("tower_top_arrive_at"))
	GameState.notify("Boing. You land on the roof of the watch tower.")

# ---------- people ----------

func _ui() -> GameUI:
	return get_tree().get_first_node_in_group("game_ui") as GameUI

func _line(speaker: String, text: String) -> Dictionary:
	var focus: Node2D = null
	match speaker:
		"Veki": focus = veki
		"Donat": focus = party_donat if is_instance_valid(party_donat) else null
		"Davor": focus = party_davor if is_instance_valid(party_davor) else null
		"Opto": focus = party_opto if is_instance_valid(party_opto) else null
		"Julius": focus = julius if julius.visible else null
	for kind: String in TURTLE_NAMES:
		if TURTLE_NAMES[kind] == speaker:
			for turtle in turtles:
				if is_instance_valid(turtle) and turtle.kind() == kind:
					focus = turtle
			if focus == null and turtle_staff.has(kind) and (turtle_staff[kind] as Node2D).visible:
				focus = turtle_staff[kind]
	for foe in foes:
		if is_instance_valid(foe) and String(foe.definition.get("name", "")) == speaker:
			focus = foe
	if _ballroom_cast.has(speaker) and (_ballroom_cast[speaker] as Node2D).visible:
		focus = _ballroom_cast[speaker]
	return {"speaker": speaker, "text": text, "focus": focus}

func _scene(lines: Array, finished: Callable = Callable(), choices: Array = []) -> void:
	var ui := _ui()
	if ui != null:
		ui.play_scene(lines, finished, choices)
	else:
		for line: Dictionary in lines:
			GameState.notify(String(line["text"]))
		if finished.is_valid():
			finished.call()

func _tell(speaker: String, text: String, choices: Array = []) -> void:
	_scene([_line(speaker, text)], Callable(), choices)

func _choice(label: String, action: Callable) -> Dictionary:
	return {"label": label, "action": action}

func next_line(who: String, lines: Array) -> String:
	var count: int = _talks.get(who, 0)
	_talks[who] = count + 1
	return String(lines[count % lines.size()])

func _scene_playing() -> bool:
	var ui := _ui()
	return ui != null and ui.scene_playing()

## Veki stays with the Lasta. She flies back to Smokva only between fights.
func talk_to_veki() -> void:
	if fight != "":
		_tell("Veki", "I'm not taking off with hackers in the streets. Go!")
		return
	_tell("Veki", next_line("veki", [
		"I'll keep the engine warm. If it goes badly, run back here and we're gone.",
		"Julius's palace has more windows than Smokva has people. I counted from the air.",
	]), [
		_choice("Fly to Smokva", func() -> void: story_travel_requested.emit("smokva")),
		_choice("Not yet", Callable()),
	])

func talk_to_donat() -> void:
	_tell("Donat", next_line("donat", [
		"Mushrooms the size of houses. I keep waiting for one to fall on me.",
		"Every hacker Julius ever paid is in this town today. Good. Saves us looking for them.",
		"The Turtles fight dirty. I like them more every day.",
	]))

func talk_to_davor() -> void:
	_tell("Davor", next_line("davor", [
		"The gold is heavy, but it stops a club. I'll take heavy.",
		"Watch the Turtles' ice. It doesn't care whose side you're on.",
		"Julius wants us tired before we reach his door. Don't give him that.",
	]))

func talk_to_opto() -> void:
	_tell("Opto", next_line("opto", [
		"I can keep the shield up longer now. Stand close to me when they shoot.",
		"The whole town hides behind its shutters. They're scared of him, not of us.",
	]))

func talk_to_turtle(kind: String) -> void:
	var lines: Dictionary = {
		"pumpoo": ["Two things win a fight: water and timing. We've got the water.", "Stay out of my ice unless you like skating."],
		"sandro": ["I painted half of Julius's posters once. He paid well. He still owes me for the frames.", "If you see two of me, the uglier one is fake."],
		"fidger": ["When I spin, don't follow me. Nobody can see in the snow, me included.", "Ready when Pumpoo is. Pumpoo is always ready."],
		"carrotnose": ["My snowmen don't melt here. The mushrooms keep it cool.", "If one of my snowballs knocks you over, it was meant for someone else."],
		"shelly": ["I'm the fast one. Yes, really. Stop laughing.", "Give me a Kiwi to chase. Any Kiwi."],
	}
	if kind == "pumpoo" and has_flag("pjeskers_won"):
		lines["pumpoo"] = ["Sandro, Fidger... Nobody saw who. Watch the floor.", "We finish this, then we take them home."]
	_tell(String(TURTLE_NAMES[kind]), next_line("turtle_" + kind, lines[kind]))

## The Turtles while no fight is on: by the Lasta until the market, at the
## southern farm while the Kiwis are there, and in the square after that.
func _spawn_turtle_staff() -> void:
	for kind: String in TURTLE_KINDS:
		var staff := StationStaff.new()
		staff.name = "Turtle_" + kind
		staff.configure("ambar:turtle_" + kind, String(TURTLE_NAMES[kind]), SnowTurtle.ART % kind, marker("player_start"))
		actors_root.add_child(staff)
		staff.service_requested.connect(func(_id: String, _title: String) -> void: talk_to_turtle(kind))
		turtle_staff[kind] = staff

func _place_staff(staff: StationStaff, at: Variant) -> void:
	var on := at is Vector2
	staff.visible = on
	if on:
		staff.global_position = _walkable(at)
		staff.z_index = 100 + int(staff.global_position.y)
		if not staff.is_in_group("interactable"):
			staff.add_to_group("interactable")
	elif staff.is_in_group("interactable"):
		staff.remove_from_group("interactable")

func _sync_story() -> void:
	_sync_split()
	_sync_clues()
	var i := 0
	for kind: String in TURTLE_KINDS:
		var at: Variant = null
		if fight in ["market", "farm"]:
			at = null
		elif has_flag("palace_entered"):
			if kind in OUTSIDE_TURTLES:
				at = marker("palace_door_at") + Vector2(24 + 20 * OUTSIDE_TURTLES.find(kind), 6)
			elif kind == "pumpoo" and has_flag("ballroom_met"):
				# In the ballroom fight the fighting Pumpoo takes his place.
				at = null if fight == "ballroom" else marker("ballroom_pumpoo")
			elif kind == "pumpoo" and has_flag("pjeskers_won") and fight != "cena":
				at = marker("pumpoo_gallery")
		elif not has_flag("market_won"):
			at = marker("lasta_landing") + Vector2(40 + 18 * i, -30 + 8 * (i % 2))
		elif not has_flag("farm_won"):
			at = marker("turtle_%d" % (i + 1))
		else:
			at = marker("square_center") + Vector2(-40 + 20 * i, 30)
		_place_staff(turtle_staff[kind], at)
		i += 1
	_sync_palace()
	_sync_davor_body()
	var ui := _ui()
	if ui != null:
		ui.refresh_location()

# ---------- Julius ----------

func _spawn_julius() -> void:
	julius = Node2D.new()
	julius.name = "Julius"
	julius.visible = false
	julius_fx = Sprite2D.new()
	julius_fx.texture = load(JULIUS_TELEPORT_ART) as Texture2D
	julius_fx.hframes = 4
	julius_fx.centered = false
	julius_fx.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	julius_fx.position = Vector2(-12, -22)
	julius.add_child(julius_fx)
	julius_body = Sprite2D.new()
	julius_body.texture = load(JULIUS_ART) as Texture2D
	julius_body.centered = false
	julius_body.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	julius_body.position = Vector2(-8, -22)
	julius.add_child(julius_body)
	actors_root.add_child(julius)

## Julius's teleport, as on Skamp: frames 3, 2, 1, 0 arriving, 0, 1, 2, 3 leaving.
func _teleport_julius(arrive: bool) -> void:
	if _julius_tween != null:
		_julius_tween.kill()
	julius.visible = true
	julius_body.visible = false
	julius_fx.visible = true
	var frames := [3, 2, 1, 0] if arrive else [0, 1, 2, 3]
	julius_fx.frame = frames[0]
	_julius_tween = julius.create_tween()
	for frame: int in frames.slice(1):
		_julius_tween.tween_interval(TELEPORT_FRAME_SECONDS)
		_julius_tween.tween_callback(func() -> void: julius_fx.frame = frame)
	_julius_tween.tween_interval(TELEPORT_FRAME_SECONDS)
	if arrive:
		_julius_tween.tween_callback(func() -> void:
			julius_body.visible = true
			julius_fx.frame = 3)
	else:
		_julius_tween.tween_callback(func() -> void: julius.visible = false)

func _hide_julius() -> void:
	if _julius_tween != null:
		_julius_tween.kill()
	julius.visible = false

## The Lasta has landed in peace. Julius waits at the edge of the meadow and
## asks for an answer; the Lastans give it.
func julius_scene() -> void:
	if has_flag("julius_met") or _scene_playing():
		return
	move_player(marker("lasta_landing"))
	julius.position = _walkable(marker("julius_meet"))
	julius.z_index = 100 + int(julius.position.y)
	_teleport_julius(true)
	_scene([
		_line("", "The Lasta settles on the yellow-green grass at the edge of Pajser. Beyond the meadow, mushrooms as tall as towers, and amber glinting in the walls."),
		_line("", "Nobody comes out to meet the ship. Then the air at the edge of the meadow flickers: cyan and magenta bands stack up, and a man in a cream suit steps out of them."),
		_line("Julius", "Welcome to Pajser. Lovely, isn't it? I paid for most of it."),
		_line("Julius", "And you brought turtles. How festive."),
		_line("Pumpoo", "Hello, Julius. You still owe us for Chvarak."),
		_line("Julius", "I owe a great many people. Most of them stopped asking."),
		_line("Julius", "So. On Skamp I made you an offer, and I said it would stay open. Here we are. Have the Lastans decided to join me?"),
		_line("Donat", "The what?"),
		_line("Julius", "The Lastans. After your little ship. My people have been calling you that for weeks. You should be flattered."),
		_line("Davor", "We've decided. No."),
		_line("Opto", "No."),
		_line("Donat", "No, with some words I'll keep to myself."),
		_line("You", "No."),
		_line("", "Julius looks from one face to the next, and for a moment he stops smiling."),
		_line("Julius", "Pity. Then you will pay for it. All of you, and the turtles too."),
		_line("Julius", "My people are in every street between here and my door. Do come up, if you get that far."),
	], _julius_leaves)

func _julius_leaves() -> void:
	set_flag("julius_met")
	_teleport_julius(false)
	_scene([
		_line("", "The bands stack up round him again, and he is gone. A few dots fizz on the grass, then nothing."),
		_line("", "From the market comes the sound of shutters banging down, and boots on the paving."),
		_line("Pumpoo", "That's the welcome. Turtles, with me. Lastans, try to keep up."),
		_line("Davor", "To the market."),
	], func() -> void: _sync_story())

# ---------- the palace ----------

func _spawn_cook() -> void:
	cook = StationStaff.new()
	cook.name = "Cook"
	cook.configure("ambar:cook", "Cook", PjeskersBoss.COOK_ART, _walkable(marker("pjeskers_stove")))
	actors_root.add_child(cook)
	cook.service_requested.connect(func(_id: String, _title: String) -> void: _cook_talk())

## The cook while he pretends, and Sandro and Fidger lying in the gallery
## once Cena has been there.
func _sync_palace() -> void:
	if cook != null:
		_place_staff(cook, _walkable(marker("pjeskers_stove")) if has_flag("hall_won") and not has_flag("pjeskers_won") and fight != "kitchen" else null)
	for kind: String in DEAD_TURTLES:
		var lying := has_flag("pjeskers_won")
		if lying and not _dead_turtles.has(kind):
			var body := Sprite2D.new()
			body.name = "Fallen_" + kind
			body.texture = load(SnowTurtle.ART % kind) as Texture2D
			body.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			body.rotation = PI / 2.0 if kind == "sandro" else -PI / 2.0
			body.modulate = Color(0.75, 0.75, 0.82)
			body.position = marker("dead_turtle_%d" % (DEAD_TURTLES.find(kind) + 1))
			body.z_index = 60
			actors_root.add_child(body)
			_dead_turtles[kind] = body
		if _dead_turtles.has(kind):
			(_dead_turtles[kind] as Node2D).visible = lying
	_sync_ballroom()

## The palace door, once the yard is won. The first time, Davor stays outside
## with Mr. CarrotNose and Shelly, and the others go in.
func _enter_palace() -> void:
	if has_flag("palace_entered"):
		move_player(_walkable(marker(LINKS["palace_door"])))
		return
	party.select(0)
	_scene([
		_line("", "The palace door is not locked. Through the gap, marble and a red carpet, and the sound of boots on stairs."),
		_line("Davor", "Someone keeps this door. If Julius has more people in the city, they come through here, and they don't come in behind you."),
		_line("Davor", "That's me. Go on."),
		_line("Pumpoo", "CarrotNose, Shelly, stay with Davor. Sandro, Fidger, with me."),
		_line("Shelly", "We get the door? Fine. I'll be fast at standing still."),
	], func() -> void:
		set_flag("palace_entered")
		move_player(_walkable(marker(LINKS["palace_door"])))
		_sync_story())

## Why the party cannot use way `id` in the palace yet, or "".
func _palace_way_shut(id: String) -> String:
	if id == "kitchen_stairs_top" and not has_flag("hall_won"):
		return "Guards first. Then the kitchen."
	if id == "turtles_split_exit" and not has_flag("hall_won"):
		return "Guards first."
	if id == "turtles_split_exit" and not has_flag("pjeskers_won"):
		return "The Turtles took the gallery. We take the kitchen; the stairs are in the corner."
	if id == "gallery_ballroom_door" and not has_flag("cena_won"):
		return "Not with Cena still in here."
	if id in ["gallery_office_door", "kitchen_cell_door"] and has_flag("ballroom_met"):
		return "No time for that now."
	if id == "gallery_office_door" and not has_flag("cena_won"):
		return "Not with Cena still in here."
	if id == "kitchen_cell_door" and not has_flag("pjeskers_won"):
		return "The cook first. Then we look round."
	return ""

## Inside the palace: the guards in the hall, the cook in the kitchen, and
## Pumpoo in the gallery.
func _check_palace() -> void:
	match area():
		"palace_hall":
			if not has_flag("hall_won"):
				start_fight("hall")
		"palace_kitchen":
			if not has_flag("hall_won") or has_flag("pjeskers_won"):
				return
			if not _cook_seen:
				_cook_seen = true
				_scene([
					_line("", "The kitchen is warm and smells of onions. A cook in a stained apron stands at the stoves, stirring a big pot. He doesn't look round."),
					_line("Cook", "Kitchen's closed. If you're the new boys, the potatoes are in the sacks."),
					_line("Donat", "(Quietly.) Since when do cooks wear boots like that?"),
				])
			elif controlled_actor().global_position.distance_to(cook.global_position) <= COOK_REACH:
				_cook_talk()
		"palace_gallery":
			if has_flag("pjeskers_won") and not has_flag("cena_won"):
				_gallery_scene()
		"palace_office":
			if not has_flag("office_seen"):
				set_flag("office_seen")
				_scene([
					_line("", "A quiet study. A desk with a green lamp, shelves of old account books, and Julius's portrait over the chair. Nobody is here."),
					_line("Donat", "His counting room. Everything Julius ever sold, he wrote down somewhere."),
				])
		"palace_cell":
			if not has_flag("cell_seen"):
				set_flag("cell_seen")
				_scene([
					_line("", "A low room under the kitchen, with no window. The padlock on the door hangs open. Nobody is here."),
					_line("Opto", "Somebody small slept here. More than one somebody."),
					_line("Donat", "(He crouches by the bowls.) Days ago, not weeks. They were moved."),
				])
		"palace_ballroom":
			if has_flag("cena_won") and not has_flag("ballroom_met"):
				_ballroom_scene()
			elif has_flag("ballroom_met") and not has_flag("ballroom_won"):
				start_fight("ballroom")

## Up close the cook keeps pretending, but not for long.
func _cook_talk() -> void:
	if fight != "" or has_flag("pjeskers_won") or not has_flag("hall_won") or _scene_playing():
		return
	_cook_seen = true
	controlled_actor().velocity = Vector2.ZERO
	_tell("Cook", "Soup? It's barley. It's always barley. Sit down, have a bowl, rest your feet.", [
		_choice("Take a bowl", func() -> void:
			_scene([
				_line("", "He fills a bowl and holds it out. Donat sniffs it and knocks it out of his hand."),
				_line("Donat", "That's not barley. That's sleeping draught. I've smelled it in every inn on Smokva."),
				_line("Cook", "(Sighs.) Nobody ever just eats the soup."),
			], func() -> void: start_fight("kitchen"))),
		_choice("Ask about the moustache", func() -> void:
			_scene([
				_line("Opto", "That's a colonel's moustache. And there's a medal ribbon under your apron."),
				_line("Cook", "(Looks down at it.) Ah. I always forget the ribbon."),
			], func() -> void: start_fight("kitchen"))),
	])

## Sandro and Fidger dead on the gallery floor, and Pumpoo's warning. Then Cena.
func _gallery_scene() -> void:
	if _gallery_seen:
		start_fight("cena")
		return
	_gallery_seen = true
	controlled_actor().velocity = Vector2.ZERO
	_scene([
		_line("", "Halfway down the gallery a bust lies broken on the floor, and next to it Sandro and Fidger. Neither of them moves."),
		_line("", "Pumpoo kneels between them."),
		_line("Pumpoo", "Sandro. Fidger. We were three steps in, and then they were down."),
		_line("Pumpoo", "Nobody saw him. Nobody. There were footprints, that's all."),
		_line("Opto", "Cena. Julius's invisible one."),
		_line("Pumpoo", "Then get ready. He's still in here. Watch the floor, not the air."),
	], func() -> void: start_fight("cena"))

## Whether the MC is out of the palace: from Nikola's charge in the ballroom.
func mc_away() -> bool:
	return has_flag("ballroom_met") and not has_flag("ballroom_won")

## The Sokoli and Julius waiting in the ballroom once Cena has got away, and
## after the meeting the hole in the wall, with Flasta, Pjeskers and Cena
## still there and Nikola gone.
func _sync_ballroom() -> void:
	if not markers.has("ballroom_wall_break"):
		return
	var waiting := has_flag("cena_won") and not has_flag("ballroom_met")
	for speaker: String in BALLROOM_CAST:
		var on := waiting or (has_flag("ballroom_met") and not has_flag("ballroom_won") and fight != "ballroom" and speaker != "Nikola")
		if on and not _ballroom_cast.has(speaker):
			_ballroom_cast[speaker] = _figure(String(BALLROOM_CAST[speaker][0]), _walkable(marker(String(BALLROOM_CAST[speaker][1]))))
		if _ballroom_cast.has(speaker):
			(_ballroom_cast[speaker] as Node2D).visible = on
	if waiting:
		julius.position = _walkable(marker("julius_ballroom"))
		julius.z_index = 100 + int(julius.position.y)
		julius.visible = true
		julius_body.visible = true
		julius_fx.visible = false
	if has_flag("ballroom_met"):
		_show_hole()

## A standing figure with its feet at `at`.
func _figure(art: String, at: Vector2) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = load(art) as Texture2D
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.centered = false
	actors_root.add_child(sprite)
	_set_feet(sprite, at)
	return sprite

func _set_feet(sprite: Sprite2D, at: Vector2) -> void:
	sprite.position = at + Vector2(-sprite.texture.get_width() * 0.5, -sprite.texture.get_height() + 2)
	sprite.z_index = 100 + int(at.y)

func _wall_sprite(art: String) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = load(art) as Texture2D
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.position = marker("ballroom_wall_break")
	sprite.z_index = 40
	actors_root.add_child(sprite)
	return sprite

func _show_hole() -> void:
	if _wall_hole == null:
		_wall_hole = _wall_sprite(WALL_HOLE_ART)
		_wall_hole.name = "BallroomWallHole"
	_wall_hole.visible = true

## The ballroom: Julius and the Sokoli, and the party's answer. Then Nikola.
func _ballroom_scene() -> void:
	if _scene_playing():
		return
	party.select(0)
	controlled_actor().velocity = Vector2.ZERO
	move_player(_walkable(marker("ballroom_mc")))
	for pair: Array in [[party_donat, "ballroom_donat"], [party_opto, "ballroom_opto"]]:
		if is_instance_valid(pair[0]):
			(pair[0] as RaidSoldier).place(_walkable(marker(String(pair[1]))))
			(pair[0] as RaidSoldier).hold_at((pair[0] as RaidSoldier).global_position, "hold")
	_place_staff(turtle_staff["pumpoo"], marker("ballroom_pumpoo"))
	_sync_ballroom()
	_scene([
		_line("", "At the top of the stairs the doors open onto a ballroom: green and cream diamonds on the floor, three chandeliers, and music stands with nobody at them."),
		_line("", "Julius stands on the stage in front of his chair. Flasta, Pjeskers and Cena wait at the foot of the steps. A little apart, by the street windows, stands a man in a long black coat."),
		_line("Julius", "You have come far. Further than anyone I sent after you."),
		_line("Julius", "You could have been a valuable asset to me. A shame I have to kill you."),
		_line("Flasta", "I heard you killed Nikola's brother Roko back on Iskra. He is pissed off now. I would not want to be in your place."),
		_line("", "The man in the black coat takes off his shades. He looks at nobody but you."),
		_line("Pumpoo", "Julius, give up. This is the end of your schemes."),
		_line("Julius", "Did you really think you could replace me?"),
	], _nikola_charge)

## Nikola dashes at the MC, grabs him and carries him through the street
## wall; the wall cracks, bursts, and the hole stays. Both are gone down the
## street, and the player is put in Opto's body (_apply_mc_away).
func _nikola_charge() -> void:
	set_flag("ballroom_met")
	_charging = true
	var nikola := _ballroom_cast.get("Nikola") as Sprite2D
	if nikola == null:
		_after_charge()
		return
	player.set_physics_process(false)
	player.velocity = Vector2.ZERO
	var from := nikola.position - Vector2(-nikola.texture.get_width() * 0.5, -nikola.texture.get_height() + 2)
	var mc_at := player.global_position
	var wall := marker("ballroom_wall_break")
	var out := marker("ballroom_street_out")
	var warning := Line2D.new()
	warning.points = PackedVector2Array([from, mc_at, wall])
	warning.width = 3.0
	warning.default_color = Color(1.0, 0.25, 0.25, 0.55)
	warning.z_index = 30
	actors_root.add_child(warning)
	var cracks := _wall_sprite(WALL_CRACKS_ART)
	cracks.visible = false
	var tween := create_tween()
	tween.tween_interval(0.4)
	tween.tween_callback(warning.queue_free)
	tween.tween_method(func(at: Vector2) -> void: _set_feet(nikola, at), from, mc_at + Vector2(-8, 0), CHARGE_DASH_SECONDS)
	tween.tween_callback(func() -> void: player.modulate = Color(3.0, 3.0, 3.0))
	tween.tween_method(func(at: Vector2) -> void:
		_set_feet(nikola, at + Vector2(-8, 0))
		player.global_position = at, mc_at, wall + Vector2(-2, 0), CHARGE_CARRY_SECONDS)
	tween.tween_callback(func() -> void:
		player.modulate = Color.WHITE
		cracks.visible = true)
	tween.tween_interval(CHARGE_CRACK_SECONDS)
	tween.tween_callback(func() -> void:
		cracks.queue_free()
		_show_hole()
		_burst_bricks(wall))
	tween.tween_method(func(at: Vector2) -> void:
		_set_feet(nikola, at + Vector2(-8, 0))
		player.global_position = at, wall + Vector2(-2, 0), out, CHARGE_OUT_SECONDS)
	tween.tween_callback(func() -> void:
		nikola.visible = false
		_after_charge())

## After the ballroom: the MC is on the cap walk over the market, where
## Nikola carried him, and the player is back in his own body.
func _nikola_caps_scene() -> void:
	_apply_mc_away()
	party.select(0)
	move_player(_walkable(marker(String(FIGHTS["nikola_caps"]["start"]))))
	_scene([
		_line("", "High over the market, Nikola drops the MC on a mushroom cap. He lands on the rope bridge to the next one and takes off his coat. Under it are only bandaged fists."),
		_line("Nikola", "Roko."),
		_line("", "Nothing more. He waits."),
	], func() -> void: start_fight("nikola_caps"))

## In the market, after the fall: Davor comes running from the palace and
## stands beside the MC.
func _nikola_market_scene() -> void:
	_sync_split()
	if party.controlled != 0:
		party.select(0)
	if player.global_position.distance_to(marker(NIKOLA_FALL_MARKER)) > 160.0:
		move_player(_walkable(marker(NIKOLA_FALL_MARKER)))
	var nikola_at := _walkable(marker("market_wave_2"))
	var nikola_figure := _figure(String(BALLROOM_CAST["Nikola"][0]), nikola_at)
	nikola_figure.add_to_group("cap_smash")
	if is_instance_valid(party_davor):
		party_davor.place(_walkable(marker("market_wave_3") + Vector2(0, 20)))
		party_davor.set_order("follow")
	_scene([
		_line("", "Nikola walks towards you between the stalls. He is in no hurry."),
		_line("", "An arrow hisses past his ear and thuds into a melon."),
		_line("Davor", "Hey you, try to fight someone your size."),
		_line("", "Nikola stops and turns his head. For the first time, he looks at somebody else."),
		_line("Davor", "(Coming up beside you, another arrow on the string.) Took me a while. I had a door to keep. Can you stand?"),
	], func() -> void:
		nikola_figure.queue_free()
		start_fight("nikola_market"))

## Each physics frame of the market fight: Davor's arrows reach Nikola in the
## air, and at half his health the fight stops for Julius.
func _step_nikola_market() -> void:
	if _fight_held or _fight_ending:
		return
	var nikola := _nikola()
	if nikola == null:
		return
	_nikola_air_arrows(nikola)
	if nikola.health <= nikola.floor_health:
		_nikola_half()

## Arrows of the MC's side that reach Nikola in the air hurt him.
func _nikola_air_arrows(nikola: NikolaBoss) -> void:
	if nikola.airborne():
		var aim := nikola.global_position + Vector2(0, -nikola.lift() * 0.5)
		for node in actors_root.get_children():
			if not node is Projectile or node.is_queued_for_deletion() or teams.team_of(node) != 0:
				continue
			var shot := node as Projectile
			if shot.global_position.distance_to(aim) <= NIKOLA_ARROW_REACH or shot.global_position.distance_to(nikola.global_position) <= NIKOLA_ARROW_REACH * 0.6:
				nikola.take_air_hit(shot.damage)
				shot.queue_free()

## Nikola is down to half: Julius steps out of the air, glitches the ground
## under the MC so he sinks into it and is held in gold, and has Nikola beat
## Davor down (the player is Davor); then Julius kills Davor himself.
func _nikola_half() -> void:
	_fight_ending = true
	_hold_fight(true)
	var nikola := _nikola()
	if nikola != null:
		nikola.grab()
	if party.controlled != 0:
		party.select(0)
	var at := player.global_position
	var side := -1.0 if at.x > marker("market_center").x else 1.0
	var julius_at := _walkable(at + Vector2(side * 80.0, -12.0))
	_scene([
		_line("", "Nikola drops to one knee on the cobbles. He wipes his mouth with the back of a bandaged hand and looks at the blood."),
		_line("Davor", "Not so quiet now, are you?"),
		_line("", "The air over the market goes thin and bright. Julius steps out of it, straightening his cuffs."),
	], func() -> void:
		_julius_figure = _figure(JULIUS_ART, julius_at)
		_julius_figure.add_to_group("cap_smash")
		_scene([
			_line("Julius", "Nikola. On your knees, in a vegetable market. I'll pretend I didn't see."),
			_line("", "He lifts one heel and brings it down on the cobbles."),
		], func() -> void:
			_gold_trap(julius_at, func() -> void:
				_scene([
					_line("", "The street gives way under you like water. You drop to your chest, and the ground sets around you, hard and gold."),
					_line("Julius", "Stay. You'll want to watch this."),
					_line("Julius", "Nikola, the archer."),
				], _davor_last_stand))))

## The glitch crawls through the ground from Julius's feet to the MC; the
## ground under him phases, he sinks, and it sets into gold. Then `done`.
func _gold_trap(from: Vector2, done: Callable) -> void:
	_clear_gold()
	player.set_physics_process(false)
	player.velocity = Vector2.ZERO
	player.add_to_group("trapped")
	var foot := player.global_position
	_gold_piece("stamp_ring", from, 100 + int(from.y) - 1)
	var to := foot
	var bits := 16
	for k in bits:
		var t := float(k + 1) / float(bits + 1)
		var bit := Sprite2D.new()
		bit.texture = load(GOLD_ART + "glitch_bit_%d.png" % (k % 4 + 1)) as Texture2D
		bit.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		bit.global_position = from.lerp(to, t) + Vector2(randf_range(-3, 3), randf_range(-3, 3))
		bit.z_index = 60
		bit.modulate.a = 0.0
		bit.add_to_group("cap_smash")
		add_child(bit)
		var tween := bit.create_tween()
		tween.tween_interval(t * 0.9)
		tween.tween_property(bit, "modulate:a", 1.0, 0.05)
		tween.tween_interval(0.35)
		tween.tween_property(bit, "modulate:a", 0.0, 0.3)
		tween.tween_callback(bit.queue_free)
	var steps := create_tween()
	steps.tween_interval(1.0)
	steps.tween_callback(func() -> void:
		_gold_layers("phase_back", "phase_front", foot))
	steps.tween_property(player, "global_position", foot + Vector2(0, GOLD_PHASE_SINK), 0.35)
	steps.tween_interval(0.25)
	steps.tween_property(player, "global_position", foot + Vector2(0, GOLD_SINK), 0.3)
	steps.tween_callback(func() -> void:
		_gold_layers("gold_back", "gold_front", foot)
		player.set_meta("gold_foot", foot))
	steps.tween_interval(0.4)
	steps.tween_callback(done)

func _gold_info() -> Dictionary:
	if _gold_anchors.is_empty() and FileAccess.file_exists(GOLD_ART + "anchors.json"):
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(GOLD_ART + "anchors.json"))
		if data is Dictionary:
			_gold_anchors = data
	return _gold_anchors

## A gold-trap sprite with its anchor pixel (anchors.json) on `foot`.
func _gold_piece(art: String, foot: Vector2, z: int) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = load(GOLD_ART + art + ".png") as Texture2D
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.centered = false
	var anchor: Variant = _gold_info().get(art, null)
	var offset := Vector2(anchor[0], anchor[1]) if anchor is Array else Vector2(sprite.texture.get_width() * 0.5, sprite.texture.get_height())
	sprite.position = foot - offset
	sprite.z_index = z
	sprite.add_to_group("cap_smash")
	add_child(sprite)
	_gold.append(sprite)
	return sprite

## The back layer behind the sunk MC and the front layer over him.
func _gold_layers(back: String, front: String, foot: Vector2) -> void:
	_clear_gold()
	var z := 100 + int(foot.y + GOLD_SINK)
	_gold_piece(back, foot, z - 1)
	_gold_piece(front, foot, z + 1)
	# The trapped MC does not move, so Player does not update his depth: put
	# him between the layers, so his upper body shows over the back one.
	player.z_index = z

func _clear_gold() -> void:
	for sprite in _gold:
		if is_instance_valid(sprite):
			sprite.queue_free()
	_gold.clear()

## The player is Davor against Nikola, who goes for nobody else; the MC can
## only watch from the gold.
func _davor_last_stand() -> void:
	var nikola := _nikola()
	if nikola == null or not is_instance_valid(party_davor):
		_davor_killed()
		return
	nikola.let_go()
	party.set_playable(party_davor, true)
	party.player_playable = false
	party.select(party.companions.find(party_davor) + 1)
	player.set_physics_process(false)
	_davor_last = 0.0
	_fight_ending = false
	_hold_fight(false)
	_refresh_status()
	GameState.notify("You are Davor. Hold on as long as you can.")

func _step_davor_last(delta: float) -> void:
	if _fight_held or _fight_ending:
		return
	_davor_last += delta
	var nikola := _nikola()
	if nikola != null:
		_nikola_air_arrows(nikola)
	var share := float(party_davor.health) / float(maxi(1, party_davor.max_health))
	if _davor_last >= DAVOR_LAST_SECONDS or share <= DAVOR_LAST_SHARE or party_davor.down:
		_davor_falls()

## Davor goes down; Julius knows him, and kills him.
func _davor_falls() -> void:
	_fight_ending = true
	_hold_fight(true)
	_davor_last = -1.0
	var nikola := _nikola()
	if nikola != null:
		nikola.grab()
	var davor_at := party_davor.global_position
	_scene([
		_line("", "Nikola's fist catches Davor under the ribs. He folds, and goes down on the cobbles. His bow skids away under a stall."),
		_line("", "Julius walks over, careful of the melons, and looks down at him for a long moment."),
		_line("Julius", "I know that face. Older, and in better armour than he could ever afford... Davor."),
		_line("Julius", "You burned our depots back when I ran with the Velvet Pups. Three ships, and a year of work. I had people looking for you for a long time. They said you were dead."),
		_line("Davor", "(Spitting blood.) They were nearly right."),
		_line("Julius", "Nearly. Let's finish their work."),
		_line("", "He lays his hand flat on Davor's chest. For a moment Davor flickers and doubles, like a bad picture. Then he lies still."),
		_line("", "Inside the gold, you scream."),
	], func() -> void:
		if is_instance_valid(_julius_figure):
			_set_feet(_julius_figure, _walkable(davor_at + Vector2(14, -4)))
		_gold_break_out())

## The gold cracks, and the MC bursts up out of it into the air.
func _gold_break_out() -> void:
	var foot: Vector2 = player.get_meta("gold_foot", player.global_position)
	_gold_layers("gold_back", "gold_cracked_front", foot)
	var steps := create_tween()
	steps.tween_interval(0.8)
	steps.tween_callback(func() -> void:
		_clear_gold()
		_gold_piece("crater", foot, 60)
		_gold.clear()
		_burst_gold(foot)
		player.global_position = foot
		_set_mc_flying(true))
	steps.tween_interval(0.6)
	steps.tween_callback(func() -> void:
		_scene([
			_line("", "The gold splits with a sound like a bell. You come up out of the street in a spray of shards, and you don't come down."),
			_line("", "You hang in the air over the crater. You don't know how. You only know you are not going to stand on the ground while Nikola is still in the sky."),
			_line("Julius", "(Brushing a gold chip off his sleeve.) You don't know how to give up, do you?"),
			_line("Julius", "Pity. You'd have been worth something to me. Nikola, take him up. Bring him back down in pieces."),
			_line("", "Nikola gets to his feet, and rises to meet you."),
		], _davor_killed))

## The MC flies: walls and gaps no longer stop him, and he is drawn over a
## shadow. Off again when he lands.
func _set_mc_flying(on: bool) -> void:
	if on == player.has_meta("flying_mask"):
		return
	var lift := -MC_AIR_LIFT if on else MC_AIR_LIFT
	if on:
		player.set_meta("flying_mask", player.collision_mask)
		player.collision_mask = 0
		var shadow := Polygon2D.new()
		shadow.name = "AirShadow"
		var ring := PackedVector2Array()
		for k in 14:
			ring.append(Vector2.from_angle(k * TAU / 14.0) * Vector2(7, 3))
		shadow.polygon = ring
		shadow.color = NikolaBoss.SHADOW_COLOR
		shadow.show_behind_parent = true
		player.add_child(shadow)
	else:
		player.collision_mask = int(player.get_meta("flying_mask"))
		player.remove_meta("flying_mask")
		var shadow := player.get_node_or_null("AirShadow")
		if shadow != null:
			shadow.free()
	player._sprite.position.y += lift
	if player._armor_overlay != null:
		player._armor_overlay.position.y += lift

## Each physics frame of the air fight: at a quarter of his health Nikola pulls
## back over the caps; at the end of it he falls.
func _step_nikola_air() -> void:
	# Joining the fight's teams resets his collision; in the air nothing stops him.
	if player.has_meta("flying_mask"):
		player.collision_mask = 0
	if _fight_held or _fight_ending:
		return
	var nikola := _nikola()
	if nikola == null:
		return
	if nikola.bounds != area_rects["capwalk"] and nikola.health <= ceili(nikola.max_health * NIKOLA_CAPS_SHARE):
		nikola.bounds = area_rects["capwalk"]
		nikola.market = false
		nikola.shout("...")
		GameState.notify("Nikola pulls back over the mushroom caps. Follow him.")
	if nikola.health <= nikola.floor_health:
		_nikola_falls()

## Nikola falls out of the sky and through a cap into the street below.
func _nikola_falls() -> void:
	_fight_ending = true
	_hold_fight(true)
	var nikola := _nikola()
	var at := nikola.global_position if nikola != null else player.global_position
	if nikola != null:
		nikola.grab()
	var cap := _cap_at(at)
	if cap >= 0 and (absf(at.x - cap_centre(cap).x) > cap_half_width(cap) + 8.0 or absf(at.y - cap_centre(cap).y) > CAP_HALF_HEIGHT):
		cap = -1
	_scene([
		_line("", "Your blow lands, and something in Nikola gives. He hangs still in the air for a moment, as if he had forgotten how."),
		_line("", "Then he drops." + (" He goes through the cap under him like a stone through a roof, and the street below takes him." if cap >= 0 else " He hits the street hard, and does not get up.")),
	], func() -> void:
		if nikola != null:
			nikola.visible = false
		set_flag(String(FIGHTS["nikola_air"]["flag"]))
		_end_fight()
		# The hole he left stays until the map is loaded again.
		if cap >= 0:
			var hole := _cap_overlay(cap, "gone", 2)
			if hole != null:
				hole.remove_from_group("cap_smash")
			_cap_chunks(cap)
		_set_mc_flying(false)
		_sync_story()
		GameState.notify("Nikola is beaten. Davor lies in the market. Go to him."))

func _burst_gold(at: Vector2) -> void:
	for k in 14:
		var bit := Sprite2D.new()
		bit.texture = load(GOLD_ART + "shard_%d.png" % (k % 3 + 1)) as Texture2D
		bit.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		bit.add_to_group("cap_smash")
		bit.global_position = at + Vector2(0, -6)
		bit.z_index = 2000
		add_child(bit)
		var out := at + Vector2.from_angle(randf() * TAU) * Vector2(randf_range(16, 44), randf_range(10, 26))
		var tween := bit.create_tween()
		tween.tween_property(bit, "global_position", out + Vector2(0, -randf_range(14, 30)), 0.25).set_ease(Tween.EASE_OUT)
		tween.parallel().tween_property(bit, "rotation", randf_range(-6.0, 6.0), 0.6)
		tween.tween_property(bit, "global_position", out, 0.25).set_ease(Tween.EASE_IN)
		tween.tween_property(bit, "modulate:a", 0.0, 0.5).set_delay(0.5)
		tween.tween_callback(bit.queue_free)

func _davor_killed() -> void:
	set_flag("davor_killed")
	set_flag(String(FIGHTS["nikola_market"]["flag"]))
	_apply_davor_killed()
	player.remove_from_group("trapped")
	_end_fight()
	_clear_gold()
	if player.has_meta("gold_foot"):
		player.global_position = player.get_meta("gold_foot")
		player.remove_meta("gold_foot")
	party.player_playable = true
	party.select(0)
	player.set_physics_process(true)
	_sync_story()
	start_fight("nikola_air")

## After Julius killed him, Davor is gone from the party.
func _apply_davor_killed() -> void:
	if not has_flag("davor_killed") or party == null or not is_instance_valid(party_davor):
		return
	if party.controlled == party.companions.find(party_davor) + 1:
		party.player_playable = true
		party.select(0)
	party.set_playable(party_davor, false)
	party_davor.visible = false
	party_davor.set_physics_process(false)
	party_davor.remove_from_group("party_target")
	party_davor.global_position = Vector2(-500, -500)

# ---------- the ending: the Banishing arrow through the ground ----------

func davor_body_at() -> Vector2:
	return _walkable(marker("market_center") + DAVOR_BODY_OFFSET)

## Davor lies in the market from Nikola's fall until the map is loaded again
## after the MC has dreamed and woken on the Lasta.
func _sync_davor_body() -> void:
	if not has_flag("nikola_beaten"):
		if is_instance_valid(_davor_body):
			_davor_body.queue_free()
		_davor_body = null
		return
	if is_instance_valid(_davor_body) or has_flag("dream_done"):
		return
	var at := davor_body_at()
	_davor_body = Sprite2D.new()
	_davor_body.texture = load(DAVOR_ART) as Texture2D
	_davor_body.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_davor_body.rotation = -PI * 0.5
	_davor_body.position = at + Vector2(0, -5)
	_davor_body.z_index = 100 + int(at.y) - 8
	_davor_body.name = "DavorBody"
	actors_root.add_child(_davor_body)

## A small square of glitch or void, drawn on the map.
func _end_square(at: Vector2, color: Color, size: Vector2, z: int) -> Polygon2D:
	var square := Polygon2D.new()
	square.polygon = PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)])
	square.color = color
	square.position = at - size * 0.5
	square.z_index = z
	square.add_to_group("cap_smash")
	add_child(square)
	_end_bits.append(square)
	return square

func _clear_end_bits() -> void:
	for bit in _end_bits:
		if is_instance_valid(bit):
			bit.queue_free()
	_end_bits.clear()

## The MC kneels by Davor and finds the arrow; Julius comes back and pins the
## MC flat with the ground glitch.
func _davor_body_scene() -> void:
	_ending_started = true
	player.set_physics_process(false)
	player.velocity = Vector2.ZERO
	var at := player.global_position
	var side := -1.0 if at.x > davor_body_at().x else 1.0
	var julius_at := _walkable(at + Vector2(-side * 72.0, -10.0))
	_scene([
		_line("", "You kneel by Davor. His eyes are open. You close them."),
		_line("", "His quiver is half empty. Under the last ordinary arrows there is one wrapped in cloth: a pale shaft, a black head with a violet rim."),
		_line("", "The Banishing arrow. He carried it the whole way and never said a word."),
		_line("", "Behind you, the air over the market goes thin and bright again."),
	], func() -> void:
		_julius_figure = _figure(JULIUS_ART, julius_at)
		_julius_figure.add_to_group("cap_smash")
		_scene([
			_line("Julius", "So Nikola lost. He was always better at breaking things than at finishing them."),
			_line("", "He lifts his heel and brings it down on the cobbles."),
		], func() -> void:
			_julius_pin(julius_at, func() -> void:
				_scene([
					_line("", "The glitch runs through the street to you. The ground goes soft, you drop to your chest, and it sets gold round you again."),
					_line("Julius", "You could have been something. I don't say that to many people. Money, ships, a seat next to mine. Instead you came here."),
					_line("Julius", "I know what you want. You want to save your little nation. You never will now. Nobody will even remember you tried."),
					_line("Julius", "And I know what Davor carried. I've known about that arrow since before you were born."),
				], _pinned_choice))))

## Julius's glitch crawls from his feet to the MC and holds the MC flat.
func _julius_pin(from: Vector2, done: Callable) -> void:
	player.add_to_group("trapped")
	var foot := player.global_position
	var bits := 16
	for k in bits:
		var t := float(k + 1) / float(bits + 1)
		var bit := _end_square(from.lerp(foot, t) + Vector2(randf_range(-3, 3), randf_range(-3, 3)), JULIUS_GLITCH[k % 2], Vector2(4, 2), 60)
		bit.modulate.a = 0.0
		var tween := bit.create_tween()
		tween.tween_interval(t * 0.9)
		tween.tween_property(bit, "modulate:a", 1.0, 0.05)
	var steps := create_tween()
	steps.tween_interval(1.0)
	# As in the gold trap: the ground phases, the MC sinks to the chest, and
	# it sets gold round him. His streak stays on the street.
	steps.tween_callback(func() -> void:
		_gold_layers("phase_back", "phase_front", foot))
	steps.tween_property(player, "global_position", foot + Vector2(0, GOLD_PHASE_SINK), 0.35)
	steps.tween_interval(0.25)
	steps.tween_property(player, "global_position", foot + Vector2(0, GOLD_SINK), 0.3)
	steps.tween_callback(func() -> void:
		_gold_layers("gold_back", "gold_front", foot)
		player.set_meta("gold_foot", foot))
	steps.tween_interval(0.4)
	steps.tween_callback(done)

func _pinned_choice() -> void:
	_scene([_line("Julius", "Shoot me. Go on. It can't touch me.")], Callable(), [
		_choice("Shoot him", func() -> void:
			_scene([
				_line("", "Your arms will not come up out of the gold. You can't even reach the bow."),
				_line("Julius", "Your hands are shaking."),
			], _pinned_choice)),
		_choice("Push the arrow into the street", func() -> void:
			_scene([
				_line("", "One hand is still free at the edge of the gold, with the arrow in it. You press it head first into the cobbles, the way his glitch went into them."),
				_line("", "The stone opens round it in blue and yellow, and takes it."),
			], _mc_streak)),
	])

## The arrow runs under the street in the MC's colours, on a curve away from
## Julius's own line, and comes up under his feet.
func _mc_streak() -> void:
	if not is_instance_valid(_julius_figure):
		_julius_erased()
		return
	var from: Vector2 = player.get_meta("gold_foot", player.global_position)
	var to: Vector2 = _julius_figure.position + Vector2(_julius_figure.texture.get_width() * 0.5, _julius_figure.texture.get_height() - 2)
	var bend := (to - from).orthogonal().normalized() * 34.0
	# The streak stays on the street, as Julius's does, until he is gone.
	var bits := 22
	for k in bits:
		var t := float(k + 1) / float(bits + 1)
		var at := from.lerp(from + bend + (to - from) * 0.5, t).lerp((from + bend + (to - from) * 0.5).lerp(to, t), t)
		var bit := _end_square(at + Vector2(randf_range(-2, 2), randf_range(-2, 2)), MC_GLITCH[k % 2], Vector2(4, 2), 60)
		bit.modulate.a = 0.0
		var tween := bit.create_tween()
		tween.tween_interval(t * 1.4)
		tween.tween_property(bit, "modulate:a", 1.0, 0.05)
	var arrow := _banishing_arrow()
	arrow.position = to + Vector2(0, 10)
	arrow.rotation = -PI * 0.5
	arrow.z_index = 100 + int(to.y) + 2
	arrow.visible = false
	var steps := create_tween()
	steps.tween_interval(1.5)
	steps.tween_callback(func() -> void:
		arrow.visible = true
		for k in 8:
			_end_square(to + Vector2(randf_range(-9, 9), randf_range(-3, 3)), MC_GLITCH[k % 2], Vector2(3, 3), 100 + int(to.y) + 1))
	steps.tween_property(arrow, "position", to + Vector2(0, -12), 0.18)
	steps.tween_callback(func() -> void:
		_scene([_line("Julius", "What-")], func() -> void: _erase_julius(to, arrow)))

## The Banishing arrow as drawn in the ending concept: pale shaft, violet
## feathers, a void-black head with a violet rim. It points along +x.
func _banishing_arrow() -> Node2D:
	var arrow := Node2D.new()
	arrow.add_to_group("cap_smash")
	var shaft := Line2D.new()
	shaft.points = PackedVector2Array([Vector2(-12, 0), Vector2(4, 0)])
	shaft.width = 2.0
	shaft.default_color = Color("f5eaff")
	arrow.add_child(shaft)
	for y in [-2.0, 2.0]:
		var feather := Line2D.new()
		feather.points = PackedVector2Array([Vector2(-12, y), Vector2(-8, 0)])
		feather.width = 1.5
		feather.default_color = Color("c9a8ff")
		arrow.add_child(feather)
	var rim := Polygon2D.new()
	rim.polygon = PackedVector2Array([Vector2(9, 0), Vector2(2, -4), Vector2(2, 4)])
	rim.color = VOID_EDGE
	arrow.add_child(rim)
	var head := Polygon2D.new()
	head.polygon = PackedVector2Array([Vector2(7, 0), Vector2(3, -2), Vector2(3, 2)])
	head.color = VOID_DARK
	arrow.add_child(head)
	add_child(arrow)
	_end_bits.append(arrow)
	return arrow

## Julius turns to void from the feet up and breaks into dark squares that
## drift away; a violet stain and the spent arrow are left.
func _erase_julius(foot: Vector2, arrow: Node2D) -> void:
	var figure := _julius_figure
	var steps := create_tween()
	if is_instance_valid(figure):
		steps.tween_property(figure, "modulate", VOID_DARK.lightened(0.15), 0.7)
	steps.tween_callback(func() -> void:
		var top := foot + Vector2(0, -24)
		for k in 26:
			var at := Vector2(foot.x + randf_range(-6, 6), lerpf(foot.y, top.y, randf()))
			var bit := _end_square(at, VOID_DARK if k % 3 != 0 else VOID_EDGE, Vector2(2, 2) * randf_range(1.0, 2.0), 100 + int(foot.y) + 3)
			var drift := bit.create_tween()
			drift.tween_property(bit, "position", bit.position + Vector2(randf_range(-14, 14), -randf_range(16, 40)), randf_range(0.9, 1.6))
			drift.parallel().tween_property(bit, "modulate:a", 0.0, 1.6)
		if is_instance_valid(figure):
			figure.queue_free()
		var stain := Polygon2D.new()
		var ring := PackedVector2Array()
		for k in 16:
			ring.append(Vector2(cos(TAU * k / 16.0) * 9.0, sin(TAU * k / 16.0) * 3.5))
		stain.polygon = ring
		stain.color = Color(VOID_EDGE, 0.45)
		stain.position = foot
		stain.z_index = 59
		stain.add_to_group("cap_smash")
		add_child(stain)
		if is_instance_valid(arrow):
			_end_bits.erase(arrow)
			arrow.position = foot + Vector2(-2, 1)
			arrow.rotation = 0.25
			arrow.z_index = 60)
	steps.tween_interval(1.4)
	steps.tween_callback(_julius_erased)

func _julius_erased() -> void:
	_julius_figure = null
	_scene([
		_line("", "There is nothing where he stood but a violet stain on the cobbles and the spent arrow."),
		_line("", "The gold round you cracks and falls away. You climb out. The market is very quiet."),
		_line("", "You can still feel the way the street carried the arrow, under the stones, where nobody was looking. You think you could do it again."),
	], func() -> void:
		set_flag("julius_erased")
		_clear_end_bits()
		var foot: Vector2 = player.get_meta("gold_foot", player.global_position)
		_clear_gold()
		_gold_piece("crater", foot, 60)
		_gold.clear()
		_burst_gold(foot)
		player.global_position = foot
		player.remove_meta("gold_foot")
		player.remove_from_group("trapped")
		player.set_physics_process(true)
		_sync_story()
		_pass_out())

## The MC drops in the market after Julius is gone, and dreams.
func _pass_out() -> void:
	_scene([
		_line("", "You take one step towards Davor, and the market tips over."),
		_line("", "The cobbles come up to meet you. Somewhere a long way off, Donat is shouting."),
		_line("", "Then it is dark, and warm, and you are somewhere else."),
	], func() -> void: dream_requested.emit())

## Each physics frame of the cap-walk fight: at low health, or once the time
## is up, Nikola throws the MC off the caps.
func _step_nikola(delta: float) -> void:
	if _fight_held or _fight_ending:
		return
	_nikola_seconds += delta
	var nikola := _nikola()
	if nikola != null and _smash_cap < 0 and _smashes_done < NIKOLA_SMASH_SECONDS.size() and _nikola_seconds >= float(NIKOLA_SMASH_SECONDS[_smashes_done]):
		_smashes_done += 1
		_plan_smash(nikola)
	if _nikola_seconds >= NIKOLA_THROW_SECONDS or GameState.health <= ceili(GameState.max_health * NIKOLA_THROW_SHARE):
		_nikola_throw()

## The centre of cap `i` on the map.
func cap_centre(i: int) -> Vector2:
	var cap: Array = CAPS[i]
	return marker("capwalk_rect_origin") + CAP_SHIFT + Vector2(cap[0], cap[1]) * CAP_SCALE

## Half the width of cap `i`'s walkable top on the map.
func cap_half_width(i: int) -> float:
	return (float(CAPS[i][2]) - 2.0) * CAP_SCALE

func cap_gone(i: int) -> bool:
	return _caps_gone.has(i)

## The standing cap nearest `at`.
func _cap_at(at: Vector2) -> int:
	var best := -1
	for i in CAPS.size():
		if not cap_gone(i) and (best < 0 or at.distance_to(cap_centre(i)) < at.distance_to(cap_centre(best))):
			best = i
	return best

## Picks the cap Nikola's next smash dive goes at: the first breaks the edge
## of the MC's cap; later ones knock out the standing cap next to the MC's on
## the side with more caps left, so the MC is cut off from the stairs.
func _plan_smash(nikola: NikolaBoss) -> void:
	var mine := _cap_at(player.global_position)
	if mine < 0:
		return
	var cap := -1
	var kind := "bite"
	if _caps_bitten.is_empty() and not _caps_bitten.has(mine):
		cap = mine
	else:
		var left := 0
		var right := 0
		for i in CAPS.size():
			if not cap_gone(i):
				if i < mine:
					left += 1
				elif i > mine:
					right += 1
		var side := -1 if left >= right else 1
		if (left if side < 0 else right) == 0:
			return
		cap = mine + side
		while cap_gone(cap):
			cap += side
		kind = "gone"
	_smash_cap = cap
	_smash_kind = kind
	nikola.smash_radius = cap_half_width(cap)
	nikola.smash_at = cap_centre(cap)
	_shake_cap(cap)

## The cap trembles before the smash.
func _shake_cap(i: int) -> void:
	var at := cap_centre(i)
	for k in 6:
		var line := Line2D.new()
		line.add_to_group("cap_smash")
		var a := Vector2.from_angle(k * TAU / 6.0) * Vector2(cap_half_width(i) + 6.0, CAP_HALF_HEIGHT + 4.0)
		line.points = PackedVector2Array([at + a, at + a * 1.12])
		line.width = 2.0
		line.default_color = Color(1.0, 0.9, 0.4, 0.9)
		line.z_index = 46
		actors_root.add_child(line)
		var tween := line.create_tween().set_loops(4)
		tween.tween_property(line, "position", Vector2(2, 0), 0.06)
		tween.tween_property(line, "position", Vector2(-2, 0), 0.06)
		line.create_tween().tween_interval(NikolaBoss.SMASH_WARN_SECONDS + 0.5).finished.connect(line.queue_free)

func _on_cap_smashed(_at: Vector2) -> void:
	var i := _smash_cap
	_smash_cap = -1
	if i < 0 or fight != "nikola_caps":
		return
	var cracks := _cap_overlay(i, "cracks", 3)
	if cracks != null:
		cracks.create_tween().tween_property(cracks, "modulate:a", 0.0, 1.5)
	_cap_chunks(i)
	if _smash_kind == "gone":
		_caps_gone.append(i)
		_cap_overlay(i, "gone", 2)
		_block_cap(i)
		var mine := _cap_at(player.global_position)
		var gone_shape := _gone_polygon(i)
		if Geometry2D.is_point_in_polygon(player.global_position, gone_shape) and mine >= 0:
			move_player(_walkable(cap_centre(mine)))
		GameState.notify("Nikola smashed a cap. It falls into the market, bridges and all.")
	else:
		_caps_bitten.append(i)
		_cap_overlay(i, "bite", 2)
		var bite := _bite_polygon(i)
		_block_polygon(bite)
		if Geometry2D.is_point_in_polygon(player.global_position, bite):
			move_player(_walkable(cap_centre(i) + Vector2(-cap_half_width(i) * 0.4, 0)))
		GameState.notify("Nikola's landing tore a piece out of the cap.")

func _cap_info(i: int) -> Dictionary:
	if _cap_smash_info.is_empty() and FileAccess.file_exists(CAP_SMASH_ART + "cap_smash.json"):
		var data = JSON.parse_string(FileAccess.get_file_as_string(CAP_SMASH_ART + "cap_smash.json"))
		if data is Dictionary:
			_cap_smash_info = data
	return _cap_smash_info.get(str(i), {})

## The drawing of cap `i` cracked, bitten or gone (tools/create_cap_smash_sprites.py),
## or null when there is none.
func _cap_overlay(i: int, kind: String, z: int) -> Sprite2D:
	var art := CAP_SMASH_ART + "cap%d_%s.png" % [i, kind]
	var info := _cap_info(i)
	if not ResourceLoader.exists(art) or not info.has(kind):
		return null
	var offset: Array = info[kind]
	var sprite := Sprite2D.new()
	sprite.add_to_group("cap_smash")
	sprite.texture = load(art) as Texture2D
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.centered = false
	sprite.position = cap_centre(i) + Vector2(float(offset[0]), float(offset[1]))
	sprite.z_index = z
	actors_root.add_child(sprite)
	return sprite

## The piece torn off cap `i`'s lower-right edge, as a map polygon.
func _bite_polygon(i: int) -> PackedVector2Array:
	var info := _cap_info(i)
	var out := PackedVector2Array()
	if info.has("bite_polygon"):
		for point: Array in info["bite_polygon"]:
			out.append(cap_centre(i) + Vector2(float(point[0]), float(point[1])))
		return out
	var rx := cap_half_width(i) + 4.0
	var ry := CAP_HALF_HEIGHT + 4.0
	out.append(cap_centre(i) + Vector2(rx * 0.3, ry * 0.25))
	for k in 7:
		var angle := lerpf(-0.15, PI * 0.6, k / 6.0)
		out.append(cap_centre(i) + Vector2(cos(angle) * rx, sin(angle) * ry))
	return out

## Cap `i` with half of each bridge to it, as a map polygon.
func _gone_polygon(i: int) -> PackedVector2Array:
	var at := cap_centre(i)
	var rx := cap_half_width(i) + 6.0
	var ry := CAP_HALF_HEIGHT + 6.0
	var out := PackedVector2Array()
	for k in 16:
		var angle := k * TAU / 16.0
		out.append(at + Vector2(cos(angle) * rx, sin(angle) * ry))
	return out

## Stops anyone walking onto cap `i` or across its bridges.
func _block_cap(i: int) -> void:
	_block_polygon(_gone_polygon(i))
	for j in [i - 1, i + 1]:
		if j < 0 or j >= CAPS.size():
			continue
		var a := cap_centre(i)
		var b := cap_centre(j)
		var from_x := a.x + signf(b.x - a.x) * (cap_half_width(i) - 4.0)
		var mid_x := (a.x + signf(b.x - a.x) * cap_half_width(i) + b.x - signf(b.x - a.x) * cap_half_width(j)) * 0.5
		var top := minf(a.y, b.y) - 16.0
		var bottom := maxf(a.y, b.y) + 16.0
		_block_polygon(PackedVector2Array([Vector2(from_x, top), Vector2(mid_x, top), Vector2(mid_x, bottom), Vector2(from_x, bottom)]))
		if not ResourceLoader.exists(CAP_SMASH_ART + "cap%d_gone.png" % i):
			var hole := Polygon2D.new()
			hole.add_to_group("cap_smash")
			hole.polygon = PackedVector2Array([Vector2(from_x, top + 10), Vector2(mid_x, top + 10), Vector2(mid_x, bottom - 10), Vector2(from_x, bottom - 10)])
			hole.color = Color(0.62, 0.8, 0.9)
			hole.z_index = 2
			actors_root.add_child(hole)
	if not ResourceLoader.exists(CAP_SMASH_ART + "cap%d_gone.png" % i):
		var hole := Polygon2D.new()
		hole.add_to_group("cap_smash")
		hole.polygon = _gone_polygon(i)
		hole.color = Color(0.62, 0.8, 0.9)
		hole.z_index = 2
		actors_root.add_child(hole)

func _block_polygon(points: PackedVector2Array) -> void:
	var body := StaticBody2D.new()
	body.add_to_group("cap_smash")
	body.collision_layer = 1
	body.collision_mask = 0
	var shape := CollisionPolygon2D.new()
	shape.polygon = points
	body.add_child(shape)
	actors_root.add_child(body)
	if not ResourceLoader.exists(CAP_SMASH_ART + "cap0_bite.png") and points.size() > 4 and points.size() < 12:
		var hole := Polygon2D.new()
		hole.add_to_group("cap_smash")
		hole.polygon = points
		hole.color = Color(0.62, 0.8, 0.9)
		hole.z_index = 2
		actors_root.add_child(hole)

## Bits of cap fly out and drop away.
func _cap_chunks(i: int) -> void:
	var at := cap_centre(i)
	var colour := Color8(150, 84, 176)
	for k in 12:
		var chunk := Polygon2D.new()
		chunk.add_to_group("cap_smash")
		chunk.polygon = PackedVector2Array([Vector2(-3, -2), Vector2(3, -3), Vector2(2, 3), Vector2(-2, 2)])
		chunk.color = colour.darkened(randf_range(0.0, 0.4))
		chunk.global_position = at
		chunk.z_index = 47
		actors_root.add_child(chunk)
		var out := at + Vector2.from_angle(k * TAU / 12.0) * Vector2(cap_half_width(i) + 10.0, CAP_HALF_HEIGHT)
		var tween := chunk.create_tween()
		tween.tween_property(chunk, "global_position", out, 0.25).set_ease(Tween.EASE_OUT)
		tween.parallel().tween_property(chunk, "rotation", randf_range(-4.0, 4.0), 0.8)
		tween.tween_property(chunk, "global_position", out + Vector2(0, 90), 0.55).set_ease(Tween.EASE_IN)
		tween.parallel().tween_property(chunk, "modulate:a", 0.0, 0.55)
		tween.tween_callback(chunk.queue_free)

## Nikola's kicks and swoops throw `body` along `push`, until a wall or a gap
## stops it. Slammed into a wall or a house, it takes WALL_SLAM_DAMAGE and
## bits of the wall fly off.
func throw_body(body: Node2D, push: Vector2) -> void:
	if not body is CharacterBody2D or not is_instance_valid(body):
		return
	var mover := body as CharacterBody2D
	mover.set_physics_process(false)
	mover.velocity = Vector2.ZERO
	var done := [Vector2.ZERO, false]
	var tween := create_tween()
	tween.tween_method(func(t: float) -> void:
		if not is_instance_valid(mover) or bool(done[1]):
			return
		var want := push * (1.0 - (1.0 - t) * (1.0 - t))
		var hit := mover.move_and_collide(want - done[0])
		done[0] = want
		if hit != null and hit.get_collider() is StaticBody2D or hit != null and hit.get_collider() is TileMapLayer:
			done[1] = true
			_wall_slam(mover, hit.get_position(), push), 0.0, 1.0, 0.3)
	tween.tween_callback(func() -> void:
		if is_instance_valid(mover) and not (mover == player and _fight_ending):
			mover.set_physics_process(true))

func _wall_slam(body: CharacterBody2D, at: Vector2, push: Vector2) -> void:
	if body.has_method("take_damage"):
		var amount := WALL_SLAM_DAMAGE
		if body == player and fight == "nikola_caps":
			amount = mini(amount, GameState.health - 1)
		if amount > 0:
			body.call("take_damage", amount, at + push.normalized() * 8.0)
	for k in 10:
		var bit := Polygon2D.new()
		bit.add_to_group("cap_smash")
		bit.polygon = PackedVector2Array([Vector2(-2, -2), Vector2(2, -1), Vector2(1, 2), Vector2(-2, 1)])
		bit.color = Color(0.55, 0.42, 0.3).lerp(Color(0.85, 0.8, 0.7), randf())
		bit.global_position = at
		bit.z_index = 2000
		actors_root.add_child(bit)
		var to := at + (-push.normalized()).rotated(randf_range(-1.2, 1.2)) * randf_range(10, 30) + Vector2(0, randf_range(-12, 4))
		var tween := bit.create_tween().set_parallel()
		tween.tween_property(bit, "global_position", to, 0.4).set_ease(Tween.EASE_OUT)
		tween.tween_property(bit, "rotation", randf_range(-5.0, 5.0), 0.4)
		tween.tween_property(bit, "modulate:a", 0.0, 0.3).set_delay(0.3)
		tween.chain().tween_callback(bit.queue_free)
	if fight in ["nikola_market", "nikola_air"]:
		_market_slam(at, push)
	if body == player:
		GameState.notify("Thrown into the wall.")

# ---- the market breaking under Nikola ----

func _market_pieces(names: Array) -> Array[Node2D]:
	var found: Array[Node2D] = []
	for holder in tiled_loader.map_objects("ambar_scenery"):
		if not holder.visible or holder.get_child_count() == 0:
			continue
		var sprite := holder.get_child(0) as Sprite2D
		if sprite != null and sprite.texture != null and names.has(sprite.texture.resource_path.get_file().get_basename()):
			found.append(holder)
	return found

func _piece_rect(holder: Node2D) -> Rect2:
	var sprite := holder.get_child(0) as Sprite2D
	return Rect2(holder.position, sprite.texture.get_size() * sprite.scale)

func _piece_foot(holder: Node2D) -> Vector2:
	var rect := _piece_rect(holder)
	return Vector2(rect.get_center().x, rect.end.y)

## Puts the market back as the map has it (a new try at the fight).
func _market_restore() -> void:
	for holder in _market_broken:
		if is_instance_valid(holder):
			holder.visible = true
			holder.remove_meta("holed")
			for child in holder.get_children():
				if child.is_in_group("market_smash"):
					child.queue_free()
	_market_broken.clear()
	tiled_loader.restore_opened()
	for group_id in _market_rubble:
		tiled_loader.set_group_blocked(group_id, false)
	_market_rubble.clear()
	for node in get_tree().get_nodes_in_group("market_smash"):
		node.queue_free()

## Called by NikolaBoss: a stall or small house near him (and inside where he
## flies) to throw at `target`, or {} if there is none.
func nikola_prop(from: Vector2, target: Vector2) -> Dictionary:
	var nikola := _nikola()
	var area := nikola.bounds if nikola != null else OUTSIDE_RECT
	var stalls: Array[Node2D] = []
	var houses: Array[Node2D] = []
	for holder in _market_pieces(MARKET_STALLS):
		if area.has_point(_piece_foot(holder)) and _piece_foot(holder).distance_to(from) <= NIKOLA_PROP_REACH:
			stalls.append(holder)
	for holder in _market_pieces(MARKET_HOUSES):
		var foot := _piece_foot(holder)
		# Not the house the target stands against: it must fly at him.
		if area.has_point(foot) and foot.distance_to(from) <= NIKOLA_PROP_REACH and foot.distance_to(target) > 60.0:
			houses.append(holder)
	var kind := "house" if not houses.is_empty() and (stalls.is_empty() or randf() < NIKOLA_HOUSE_SHARE) else "stall"
	var pool := houses if kind == "house" else stalls
	if pool.is_empty():
		return {}
	var holder: Node2D = pool[randi() % pool.size()]
	return {"kind": kind, "holder": holder, "at": _walkable(_piece_foot(holder) + Vector2(0, 8))}

## Called by NikolaBoss when he pulls the stall or house up: it is gone from
## its place (its ground can be walked over) and he holds a copy of it.
func nikola_lifts(prop: Dictionary) -> Node2D:
	var holder := prop.get("holder") as Node2D
	if not is_instance_valid(holder) or not holder.visible:
		return null
	var rect := _piece_rect(holder)
	var sprite := holder.get_child(0) as Sprite2D
	var held := Node2D.new()
	var copy := Sprite2D.new()
	copy.texture = sprite.texture
	copy.centered = false
	copy.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	copy.scale = sprite.scale
	copy.position = Vector2(-rect.size.x * 0.5, -rect.size.y)
	held.add_child(copy)
	_break_piece(holder)
	var foot := _piece_foot(holder)
	if String(prop.get("kind")) == "house":
		_market_sprite("bare_ground", foot, 60)
		_burst(foot, ["chunk_cap_1", "chunk_wall_1", "chunk_cap_2"], 8)
	else:
		_burst(foot, ["plank_1", "plank_2", "fruit_1", "fruit_2"], 8)
	return held

## Called by NikolaBoss where a thrown stall or house comes down: a stall
## shatters into planks, a house into a heap of rubble that blocks the way.
func nikola_prop_lands(kind: String, at: Vector2, _prop: Dictionary) -> void:
	if kind == "house":
		_rubble("rubble_big", at)
		_burst(at, ["chunk_cap_1", "chunk_cap_2", "chunk_wall_1", "chunk_wall_1"], 16)
		GameState.notify("Nikola threw a house.")
	else:
		_market_sprite("stall_heap", at, 60)
		_burst(at, ["plank_1", "plank_2", "cloth_1", "fruit_1", "fruit_2"], 16)

## Nikola landed (a dive or a smash): every stall under his ring breaks flat.
func _on_nikola_landed(at: Vector2, radius: float) -> void:
	if not fight in ["nikola_market", "nikola_air"]:
		return
	for holder in _market_pieces(MARKET_STALLS):
		var rect := _piece_rect(holder)
		var near := Vector2(clampf(at.x, rect.position.x, rect.end.x), clampf(at.y, rect.end.y - 14.0, rect.end.y))
		if NikolaBoss._in_ring(near, at, radius + 10.0):
			_smash_stall(holder)

func _smash_stall(holder: Node2D) -> void:
	var foot := _piece_foot(holder)
	_break_piece(holder)
	_market_sprite("stall_heap", foot, 60)
	_burst(foot, ["plank_1", "plank_2", "cloth_1", "fruit_1", "fruit_2"], 14)

## Hides a stall or house and frees the ground under it.
func _break_piece(holder: Node2D) -> void:
	holder.visible = false
	_market_broken.append(holder)
	tiled_loader.open_area(_piece_rect(holder).grow(-1.0))

## A body thrown into a house knocks a hole in its wall and a heap of rubble
## falls out in front of it; thrown into a stall, the stall breaks.
func _market_slam(at: Vector2, push: Vector2) -> void:
	for holder in _market_pieces(MARKET_STALLS):
		if _piece_rect(holder).grow(4.0).has_point(at):
			_smash_stall(holder)
			return
	for holder in _market_pieces(MARKET_HOUSES):
		var rect := _piece_rect(holder)
		if not rect.grow(4.0).has_point(at) or holder.has_meta("holed"):
			continue
		holder.set_meta("holed", true)
		if not _market_broken.has(holder):
			_market_broken.append(holder)
		var big := push.length() >= NikolaBoss.KICK_THROW * 0.9
		var art := MARKET_SMASH_ART + ("wall_hole_big.png" if big else "wall_hole_small.png")
		var hole := Sprite2D.new()
		hole.texture = load(art) as Texture2D
		hole.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		hole.add_to_group("market_smash")
		var x := clampf(at.x, rect.position.x + 12.0, rect.end.x - 12.0)
		hole.position = Vector2(x, rect.end.y - 14.0) - holder.position
		hole.z_index = 1
		holder.add_child(hole)
		_rubble("rubble_small", at - push.normalized() * 6.0 + Vector2(0, 4))
		_burst(at, ["chunk_wall_1", "chunk_cap_2", "chunk_wall_1"], 10)
		return

func _market_sprite(art: String, foot: Vector2, z: int) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = load(MARKET_SMASH_ART + art + ".png") as Texture2D
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.centered = false
	sprite.position = foot - Vector2(sprite.texture.get_width() * 0.5, sprite.texture.get_height())
	sprite.z_index = z
	sprite.add_to_group("market_smash")
	add_child(sprite)
	return sprite

## A heap of rubble at `foot` that blocks walking, except on cells someone
## stands on (so nobody gets stuck inside it).
func _rubble(art: String, foot: Vector2) -> void:
	var sprite := _market_sprite(art, foot, 100 + int(foot.y))
	var size := sprite.texture.get_size()
	var tile := Vector2(tiled_loader.tile_size)
	var area := Rect2(foot - Vector2(size.x * 0.4, size.y * 0.55), Vector2(size.x * 0.8, size.y * 0.55))
	var cells: Array[Vector2i] = []
	for cy in range(floori(area.position.y / tile.y), floori(area.end.y / tile.y) + 1):
		for cx in range(floori(area.position.x / tile.x), floori(area.end.x / tile.x) + 1):
			var centre := (Vector2(cx, cy) + Vector2(0.5, 0.5)) * tile
			var taken := false
			for body in [player, party_davor, party_donat, party_opto] + foes:
				if is_instance_valid(body) and (body as Node2D).global_position.distance_to(centre) < 12.0:
					taken = true
			if not taken:
				cells.append(Vector2i(cx, cy))
	if cells.is_empty():
		return
	_market_rubble_count += 1
	var group_id := "market_rubble_%d" % _market_rubble_count
	tiled_loader.add_runtime_group(group_id, cells)
	_market_rubble.append(group_id)

func _burst(at: Vector2, arts: Array, count: int) -> void:
	for k in count:
		var bit := Sprite2D.new()
		bit.texture = load(MARKET_SMASH_ART + String(arts[k % arts.size()]) + ".png") as Texture2D
		bit.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		bit.add_to_group("cap_smash")
		bit.global_position = at + Vector2(0, -8)
		bit.z_index = 2000
		add_child(bit)
		var out := at + Vector2.from_angle(randf() * TAU) * Vector2(randf_range(14, 40), randf_range(8, 22))
		var tween := bit.create_tween()
		tween.tween_property(bit, "global_position", out + Vector2(0, -randf_range(10, 26)), 0.25).set_ease(Tween.EASE_OUT)
		tween.parallel().tween_property(bit, "rotation", randf_range(-6.0, 6.0), 0.6)
		tween.tween_property(bit, "global_position", out, 0.25).set_ease(Tween.EASE_IN)
		tween.tween_property(bit, "modulate:a", 0.0, 0.5).set_delay(0.6)
		tween.tween_callback(bit.queue_free)

func _nikola() -> NikolaBoss:
	for foe in foes:
		if is_instance_valid(foe) and foe is NikolaBoss:
			return foe as NikolaBoss
	return null

## Nikola grabs the MC by the collar, lifts him, carries him to the edge of the
## caps and throws him; the MC falls into the market and the fall hurts.
func _nikola_throw() -> void:
	_fight_ending = true
	var nikola := _nikola()
	_hold_fight(true)
	player.set_physics_process(false)
	player.velocity = Vector2.ZERO
	var start := player.global_position
	var rect: Rect2 = area_rects["capwalk"]
	var edge := Vector2(start.x, rect.end.y - 4.0)
	var tween := create_tween()
	if nikola != null:
		nikola.grab()
		nikola.global_position = start + Vector2(-14, 0)
		nikola.shout("...")
		tween.tween_method(func(at: Vector2) -> void:
			player.global_position = at
			nikola.global_position = at + Vector2(-14, 0), start, start + Vector2(0, -18), 0.35)
		tween.tween_method(func(at: Vector2) -> void:
			player.global_position = at
			nikola.global_position = at + Vector2(-14, 0), start + Vector2(0, -18), edge + Vector2(0, -18), 0.6)
	tween.tween_interval(0.25)
	tween.tween_property(player, "rotation", TAU * 2.0, 0.7)
	tween.parallel().tween_property(player, "global_position", edge + Vector2(60, 80), 0.7)
	tween.parallel().tween_property(player, "modulate:a", 0.0, 0.7)
	tween.tween_callback(func() -> void:
		player.rotation = 0.0
		player.modulate = Color.WHITE
		_nikola_fall())

func _nikola_fall() -> void:
	set_flag(String(FIGHTS["nikola_caps"]["flag"]))
	_end_fight()
	move_player(_walkable(marker(NIKOLA_FALL_MARKER)))
	player.set_physics_process(true)
	var left := maxi(1, ceili(GameState.max_health * NIKOLA_FALL_SHARE))
	if GameState.health > left:
		GameState.damage_player(GameState.health - left, true)
	refresh_camera()
	_sync_story()
	_scene([
		_line("", "The caps spin away overhead. You go through a striped awning, then a stall of melons, and land on the cobbles of the market."),
		_line("", "Everything hurts. A black coat drops down out of the sky and lands between the stalls, without a sound."),
	], _refresh_status)

## Bricks and plaster fly out both ways from the wall and fade.
func _burst_bricks(at: Vector2) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in BRICKS:
		var brick := Sprite2D.new()
		brick.texture = load(BRICK_ART) as Texture2D
		brick.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		brick.position = at + Vector2(0, rng.randf_range(-16, 16))
		brick.z_index = 2000
		actors_root.add_child(brick)
		var side := -1.0 if i % 3 == 0 else 1.0
		var to := brick.position + Vector2(side * rng.randf_range(12, 48), rng.randf_range(-28, 28))
		var fly := brick.create_tween().set_parallel()
		fly.tween_property(brick, "position", to, 0.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		fly.tween_property(brick, "rotation", rng.randf_range(-6.0, 6.0), 0.6)
		fly.tween_property(brick, "modulate:a", 0.0, 0.6).set_delay(0.3)
		fly.chain().tween_callback(brick.queue_free)

func _after_charge() -> void:
	_apply_mc_away()
	_charging = false
	_scene([
		_line("", "Dust hangs in the hole. Out in the street there is nobody, only bricks on the cobbles and the noise of a fight going away towards the market."),
		_line("Donat", "He took him. Straight through the wall."),
		_line("Opto", "Towards the market. We have to go after them."),
		_line("Julius", "You have guests to see to first. Flasta, Pjeskers, Cena: they are yours."),
		_line("Pumpoo", "Donat, Opto, with me. We finish this, then we go after the MC."),
	], func() -> void:
		_teleport_julius(false)
		_sync_story()
		GameState.notify("You are in Opto's body; 4 and 2 switch between Opto and Donat.")
		start_fight("ballroom"))

## While the MC is out of the palace (mc_away) his body waits in the market,
## hidden and still, and the player cannot go back to it: the player is in
## Opto's body, or Donat's, in the ballroom. Otherwise the MC's body is
## playable again.
func _apply_mc_away() -> void:
	if party == null:
		return
	_apply_davor_killed()
	if not mc_away():
		# A save from before the ballroom loaded over a later one.
		if not party.player_playable:
			party.player_playable = true
			player.visible = true
			player.set_physics_process(true)
			party.player_order = "follow"
			party.select(0)
		return
	party.player_playable = false
	for pair: Array in [[party_donat, "ballroom_donat"], [party_opto, "ballroom_opto"]]:
		var companion := pair[0] as RaidSoldier
		if is_instance_valid(companion) and area(companion.global_position) != "palace_ballroom":
			companion.place(_walkable(marker(String(pair[1]))))
		if is_instance_valid(companion) and companion.order == "hold":
			companion.set_order("follow")
	if party.controlled == 0 or not party.playable(party.controlled_actor() as RaidSoldier):
		if not party.select(OPTO_INDEX):
			for i in party.companions.size():
				if party.select(i + 1):
					break
	player.velocity = Vector2.ZERO
	player.modulate = Color.WHITE
	player.global_position = _walkable(marker(MC_AWAY_MARKER))
	player.visible = false
	player.set_physics_process(false)
	party.player_order = "hold"
	party.player_hold = player.global_position
	if _camera != null:
		var active := controlled_actor()
		if active != null and _camera.get_parent() != active:
			_camera.reparent(active)
			_camera.position = Vector2(0, -24)
			_camera.make_current()
	refresh_camera()
	_refresh_status()

## Pjeskers's traps: two stoves that flare, a loose tile, a grease puddle, a
## second loose tile between the tables, and the pot rack over the middle table.
func _spawn_kitchen_traps() -> void:
	var traps: Array[KitchenTrap] = []
	for i in 2:
		var at := marker("trap_%d" % (i + 1))
		var flame := Rect2(at + STOVE_FLAME.position, STOVE_FLAME.size)
		traps.append(KitchenTrap.make("stove", at + Vector2(0, STOVE_FLAME.position.y), teams, flame, 3.2 * i))
	traps.append(KitchenTrap.make("tile", _walkable(marker("trap_3")), teams))
	traps.append(KitchenTrap.make("tile", _walkable(marker("pjeskers_dish_1") + Vector2(0, 32)), teams))
	traps.append(KitchenTrap.make("grease", _walkable(marker("trap_4")), teams, Rect2(), 2.0))
	traps.append(KitchenTrap.make("tile", _walkable(marker("kitchen_trap_5")), teams))
	traps.append(KitchenTrap.make("grease", _walkable(marker("kitchen_trap_6")), teams, Rect2(), 5.0))
	var table := marker("pjeskers_dish_3")
	traps.append(KitchenTrap.make("rack", table, teams, Rect2(table + RACK_SWING.position, RACK_SWING.size), 4.0))
	for trap in traps:
		actors_root.add_child(trap)

# ---------- the fights ----------

## Starts fights the party walks up to: the market after Julius, the east
## gate (Donat asks first), the farm while the Kiwis are there, and Luster on
## the watch tower; and the palace gate after Luster.
func _check_triggers() -> void:
	if fight != "" or _charging or not has_flag("julius_met") or _scene_playing() or ship_battle_open():
		return
	if has_flag("ballroom_won") and not has_flag("nikola_thrown"):
		_nikola_caps_scene()
		return
	if has_flag("nikola_thrown") and not has_flag("nikola_half"):
		_nikola_market_scene()
		return
	if has_flag("nikola_half") and not has_flag("nikola_beaten"):
		start_fight("nikola_air")
		return
	if has_flag("nikola_beaten") and not has_flag("julius_erased") and not _ending_started and is_instance_valid(_davor_body) \
			and player.global_position.distance_to(davor_body_at()) <= DAVOR_BODY_REACH:
		_davor_body_scene()
		return
	if has_flag("palace_entered") and area() in ["palace_hall", "palace_kitchen", "palace_gallery", "palace_ballroom", "palace_office", "palace_cell"]:
		_check_palace()
		return
	var at := controlled_actor().global_position
	if _gate_passed and at.distance_to(marker("eastgate_fight")) > float(FIGHT_TRIGGERS["eastgate"][1]) + 40.0:
		_gate_passed = false
	for id: String in FIGHT_TRIGGERS:
		if has_flag(String(FIGHTS[id]["flag"])):
			continue
		var trigger: Array = FIGHT_TRIGGERS[id]
		if at.distance_to(marker(String(trigger[0]))) > float(trigger[1]):
			continue
		if id == "market":
			start_fight("market")
			return
		if not has_flag("market_won"):
			continue
		if id == "eastgate":
			if _gate_passed:
				continue
			_at_east_gate()
		else:
			start_fight(id)
		return
	if has_flag("market_won") and at.distance_to(marker("palace_gate_outside")) <= PALACE_GATE_REACH:
		_palace_gate()

## Donat asks whether the player has come to help before the fight at the
## east gate starts, so walking past it starts nothing.
func _at_east_gate() -> void:
	controlled_actor().velocity = Vector2.ZERO
	var on := "On to the tower" if not has_flag("luster_won") else "Keep going"
	_tell("Donat", "Come to help, or just passing? Puffa and Ruff are right there, and they've seen you.", [
		_choice("Fight beside them", func() -> void: start_fight("eastgate")),
		_choice(on, func() -> void:
			_gate_passed = true
			_tell("Opto", "Go on. We'll hold them here.")),
	])

func _check_capwalk() -> void:
	if fight == "" and area() == "capwalk" and has_flag("market_won") and not has_flag("capwalk_won") and not has_flag("palace_entered"):
		start_fight("capwalk")

## At the palace gate, once Luster is down. If Donat and Opto were left
## alone at the east gate, they come up the street having won there; if the
## Turtles were left alone at the farm, Pumpoo reports that they won there.
func _palace_gate() -> void:
	var back := _walkable(marker("palace_gate_outside") + Vector2(0, 48))
	if has_flag("yard_won"):
		return
	if not has_flag("luster_won"):
		move_player(back)
		_tell("Davor", "Luster's still up on the watch tower. We go in now, he shoots us in the back.")
		return
	var lines := []
	if not has_flag("eastgate_won"):
		set_flag("eastgate_won")
		_sync_story()
		var i := 0
		for companion: RaidSoldier in _gate_pair():
			if is_instance_valid(companion):
				companion.place(_walkable(marker("palace_gate_outside") + Vector2(-20 + 40 * i, 40)))
				companion.set_order("follow")
			i += 1
		lines += [
			_line("", "Donat and Opto come up the street from the east gate. Donat's sleeve is torn, and Opto has a length of chain over his shoulder."),
			_line("Donat", "Puffa ran off crying. Ruff ran off twice. Don't ask."),
			_line("Opto", "The east gate is ours. I kept the chain."),
		]
	if not has_flag("farm_won"):
		set_flag("farm_won")
		_sync_story()
		lines += [
			_line("", "Davor's radio crackles."),
			_line("Pumpoo", "(On the radio.) Farm's ours. The Kiwis ran off south with their feathers full of snow. Shelly's still chasing one."),
			_line("Davor", "Good work. We're at the palace gate."),
			_line("Pumpoo", "(On the radio.) Then go. We'll hold the city."),
		]
	if has_flag("yard_won"):
		return
	if lines.is_empty():
		start_fight("yard")
	else:
		_scene(lines, func() -> void: start_fight("yard"))

## Starts fight `id` (a key of FIGHTS) at its current wave, or again after a
## loss. Everyone in it is back on their feet with their whole health.
func start_fight(id: String) -> void:
	if not FIGHTS.has(id) or party == null or has_flag(String(FIGHTS[id]["flag"])):
		return
	var again := fight == id
	_end_fight(false)
	fight = id
	_sync_split()
	if not again:
		wave = 0
	_fight_ending = false
	var info: Dictionary = FIGHTS[id]
	if bool(info.get("alone", false)) and not again and not bool(info.get("stay", false)):
		move_player(_walkable(marker(String(info.get("start", "palace_gate_inside")))))
	_help_done = 0
	if id == "luster":
		if area() == "tower_top" or again:
			move_player(_walkable(marker("tower_down_at") + Vector2(-40, 40)))
		if is_instance_valid(party_davor):
			if party_davor.bow_range != TOWER_BOW:
				_davor_bow = party_davor.bow_range
			party_davor.bow_range = TOWER_BOW
	teams.mc = player
	teams.mc_beaten = false
	if not mc_away():
		_join_team(player)
	for companion in _with_mc():
		companion.revive(companion.max_health)
		if bool(info.get("alone", false)):
			_bench(companion)
		else:
			_join_team(companion)
			companion.set_order("attack")
	if info.has("turtles"):
		_spawn_turtles(info["turtles"], info.get("turtle_kinds", TURTLE_KINDS))
		if id in ["cena", "ballroom"]:
			for turtle in turtles:
				if turtle.kind() == "pumpoo":
					turtle.floor_spray_every = CENA_SPRAY_SECONDS
		GameState.notify("B: Pumpoo sprays ice the way you face. Cena leaves prints after he crosses it.")
	_sync_story()
	_spawn_wave()
	if id == "ballroom":
		_ballroom_foes()
		_apply_mc_away()
		# Every try starts with Donat and Opto back by the stairs, away from the
		# Sokoli, and the player in Opto's body.
		for pair: Array in [[party_donat, "ballroom_donat"], [party_opto, "ballroom_opto"]]:
			if is_instance_valid(pair[0]):
				(pair[0] as RaidSoldier).place(_walkable(marker(String(pair[1]))))
		party.select(OPTO_INDEX)
	if id == "kitchen":
		_spawn_kitchen_traps()
	if id == "nikola_caps":
		_nikola_seconds = 0.0
		_smashes_done = 0
		_caps_gone.clear()
		_caps_bitten.clear()
		_smash_cap = -1
		for foe in foes:
			if foe is NikolaBoss:
				(foe as NikolaBoss).bounds = area_rects["capwalk"]
				(foe as NikolaBoss).smashed.connect(_on_cap_smashed)
	if id == "nikola_air":
		# The caps smashed on the cap walk stand whole again on the map.
		_caps_gone.clear()
		_caps_bitten.clear()
		_smash_cap = -1
		# After a load the MC may be anywhere in the city; the fight is over the market.
		if player.global_position.distance_to(marker("market_center")) > 220.0:
			move_player(_walkable(marker(NIKOLA_FALL_MARKER)))
		_set_mc_flying(true)
		for foe in foes:
			if foe is NikolaBoss:
				var nikola := foe as NikolaBoss
				nikola.bounds = Rect2(marker("market_center") - NIKOLA_MARKET_REACH, NIKOLA_MARKET_REACH * 2.0).intersection(OUTSIDE_RECT)
				nikola.air_duel = true
				nikola._set_lift(nikola.lift())
				nikola.spare_mc = false
				nikola.market = true
				nikola.landed.connect(_on_nikola_landed)
				nikola.health = ceili(nikola.max_health * NIKOLA_HALF_SHARE)
	if id == "nikola_market":
		_market_restore()
		for foe in foes:
			if foe is NikolaBoss:
				var nikola := foe as NikolaBoss
				nikola.bounds = Rect2(marker("market_center") - NIKOLA_MARKET_REACH, NIKOLA_MARKET_REACH * 2.0).intersection(OUTSIDE_RECT)
				nikola.definition["armor"] = NIKOLA_MARKET_ARMOR
				nikola.floor_health = ceili(nikola.max_health * NIKOLA_HALF_SHARE)
				nikola.spare_mc = false
				nikola.market = true
				nikola.landed.connect(_on_nikola_landed)
	_hold_fight(true)
	_scene(_fight_lines(id, again), func() -> void:
		_hold_fight(false)
		_refresh_status())

func _fight_lines(id: String, again: bool) -> Array:
	if again:
		return [_line("", "Back on your feet. Again.")]
	if bool(FIGHTS[id].get("street", false)):
		return [_line("", ["Hackers step out from between the houses. Julius's people really are in every street.",
			"A few of Julius's hackers were waiting round the corner.",
			"Hackers in a doorway. They saw you first."][int(id.trim_prefix("street_")) % 3])]
	match id:
		"market":
			return [
				_line("", "The market is empty of buyers. Hackers come out between the stalls instead: plain coats, Phase hackers flickering at the edges, and Pyjama hackers further back."),
				_line("Pumpoo", "Turtles! Spread out, ice in the middle!"),
				_line("Donat", "Three lots of them, by the look of it. Don't stop after the first."),
			]
		"capwalk":
			return [
				_line("", "Up on the cap walk, four hackers in jumpsuits turn round from the railing."),
				_line("Davor", "Keep away from the edge. It's a long way down to the market."),
			]
		"eastgate":
			return [
				_line("", "At the east gate Donat and Opto stand face to face with two Parrots: a puffed-up bird in a feather coat, and one with a ruff round his neck."),
				_line("Donat", "Took your time. We were about to start without you."),
				_line("Puffa", "The whole little Lasta crew! Julius said you'd come knocking."),
				_line("Ruff", "Which one of me are you going to hit? Choose carefully. (He swings a chain round his hand.)"),
				_line("", "Three hackers in jumpsuits step out of the gate arch behind them."),
				_line("Donat", "Purple Parrots. I've been waiting for this since Smokva."),
				_line("Opto", "Mind Ruff's chain. If it catches you, someone hit him, quick. And watch Puffa's line: it comes back pink."),
			]
		"farm":
			return [
				_line("", "Between the mushroom rows the Turtles and the Kiwis are already going at it. Snow and feathers everywhere."),
				_line("Flaps", "Sugar! You again. I still haven't paid off my ship."),
				_line("Pumpoo", "Lastans! Take the singer, the rest are ours!"),
			]
		"luster":
			return [
				_line("", "On top of the watch tower, on the blue cap, Luster stands with his chandelier glowing."),
				_line("Luster", "Only two of you? Julius said there'd be more. Never mind. I can see the whole street from up here."),
				_line("Davor", "He can't come down, and we can't go up. Arrows, then. I brought a bow."),
				_line("Luster", "Julius taught me a few things. Let me show you."),
				_line("", "His bolts come down over the walls. Every ring is followed by pink copies, one after another."),
				_line("Davor", "That cap at the foot of the tower is a bouncy one. If you jump on it, it'll throw you up there."),
			]
		"yard":
			return [
				_line("", "Inside the palace gate, on the white gravel, a hacker in a chimney hat waits under the green awnings. Smoke curls out of the top of the hat."),
				_line("Fire Ring Hacker", "Only you? Good. The others can watch through the bars."),
				_line("", "The gate swings shut behind you with a clang. On the other side, Davor grabs the bars."),
				_line("", "He rubs his oven mitts together, and three fireballs come out of the coal on his chain and start to circle him."),
				_line("Davor", "(Through the gate.) Mind the gaps between them! Step in, hit, step out. And when the ground goes red, get back!"),
			]
		"hall":
			return [
				_line("", "The entrance hall is all marble and red carpet. Five guards in cream and green stand between the staircases, and two of them have crossbows."),
				_line("Palace Guard", "The palace is closed to visitors. Especially to you."),
				_line("Pumpoo", "Sandro, Fidger, the crossbows. Lastans, the ones in front."),
			]
		"kitchen":
			return [
				_line("", "The cook pulls the apron over his head and throws it on the stove. Under it is an olive colonel's jacket with silver epaulettes, and under that another apron, white with red dots."),
				_line("Pjeskers", "Colonel Pjeskers, of the Sokoli. I cook for Julius, and I cook for his people. Today I cook you."),
				_line("", "Kitchen hands come out of the pantry with knives and ladles."),
				_line("Pjeskers", "And mind the floor. I know every loose tile in this kitchen. You don't."),
				_line("Opto", "Watch for anything that glows or rattles before it goes off. And hit him when he's at the stove; he's cooking for them."),
			]
		"ballroom":
			return [
				_line("Flasta", "Finally. I was getting bored of standing still."),
				_line("Pjeskers", "Supper is served. Mind the soup, it bites."),
				_line("", "Cena fades from sight at the edge of the dance floor."),
				_line("Pumpoo", "Ice on the floor for the invisible one. Donat, the big one with the sword is yours, and don't stand where she just hit!"),
				_line("Opto", "And the cook keeps feeding them. Knock his plates down."),
			]
		"nikola_air":
			return [
				_line("", "(You fly where you steer, over walls and roofs. Your blows reach him in the air now.)"),
			]
		"nikola_market":
			return [
				_line("", "(Davor's arrows reach Nikola in the air. A red line is his swoop, a red ring his dive; hit him yourself when he lands.)"),
			]
		"nikola_caps":
			return [
				_line("", "He rises off the cap without a sound. His shadow stays on the ground."),
				_line("", "(He can't be reached in the air. A red line is his swoop, a red ring is where he comes down. Hit him just after he lands.)"),
			]
		"cena":
			return [
				_line("", "Something brushes past the busts. On the pale floor, footprints appear one after another, and nobody makes them."),
				_line("Cena", "(Out of nowhere.) You can't see me."),
				_line("Pumpoo", "Watch the floor! He hits once and runs. Back to back, and don't stand alone!"),
			]
	return []

## The next wave of team 1, at its markers.
func _spawn_wave() -> void:
	foes.clear()
	var waves: Array = FIGHTS[fight]["waves"]
	var from_spot: Dictionary = {}
	for pair: Array in waves[wave]:
		var spot := String(pair[1])
		var count := int(from_spot.get(spot, 0))
		from_spot[spot] = count + 1
		var at := _walkable(marker(spot) + Vector2(-16 + 16 * (count % 3), -10 + 14 * (count / 3)))
		var foe := _make_foe(String(pair[0]), at)
		teams.register(foe, 1, true, String(foe.definition.get("name", foe.enemy_id)), foe.enemy_id)
		actors_root.add_child(foe)
		foes.append(foe)
	# Ruff's chain holds someone, and Puffa dashes at them.
	var puffa: SmokvaBrawler = null
	var ruff: SmokvaBrawler = null
	for foe in foes:
		if foe.enemy_id == "parrot_puffa":
			puffa = foe
		elif foe.enemy_id == "parrot_ruff":
			ruff = foe
	if puffa != null and ruff != null:
		ruff.chain_hooked.connect(puffa.charge_hooked)
	var luster := _luster()
	if luster != null:
		luster.set_perched(true, marker("luster_tower_seen"))
	for foe in foes:
		if foe is SokolEnemy:
			(foe as SokolEnemy).escaped.connect(_on_sokol_escaped)
	_refresh_status()

## Luster in the fight on the watch tower, or null.
func _luster() -> SmokvaBrawler:
	for foe in foes:
		if is_instance_valid(foe) and foe.enemy_id == "parrot_luster":
			return foe as SmokvaBrawler
	return null

## Each physics frame of the Luster fight: he is up on the tower top unless
## the player is on the roof with him; arrows aimed up at him fly over the
## walls and hit him; and hackers come running as his health drops.
func _step_luster() -> void:
	var luster := _luster()
	if luster == null or luster.health <= 0:
		return
	var on_roof := area() == "tower_top"
	if on_roof and luster.perched:
		luster.set_perched(false, _walkable(marker("luster_tower_spot")))
		luster.shout("You climbed up? Rude.")
	elif not on_roof and not luster.perched:
		luster.set_perched(true, marker("luster_tower_seen"))
	if luster.perched:
		var top := luster.global_position + Vector2(0, -10)
		for node in actors_root.get_children():
			if not node is Projectile or node is SpiralBolt or node.is_queued_for_deletion() or teams.team_of(node) != 0:
				continue
			var shot := node as Projectile
			if not shot.has_meta("aimed_up"):
				var to_top := top - shot.global_position
				shot.set_meta("aimed_up", to_top.length() < 260.0 and absf(rad_to_deg(shot.direction.angle_to(to_top))) <= LUSTER_AIM_DEGREES)
				if bool(shot.get_meta("aimed_up")):
					shot.collision_mask &= ~ArenaTeams.WALLS
			if bool(shot.get_meta("aimed_up")) and shot.global_position.distance_to(top) <= LUSTER_HIT_RADIUS:
				luster.take_damage(shot.damage, shot.global_position)
				shot.queue_free()
	if _step_help(luster, LUSTER_HELP):
		luster.shout("Help! Up here!")
		GameState.notify("Hackers come running to the watch tower.")

## Sends the next groups of `help` ([health share, [[enemy id, marker], ...]])
## once `boss`'s health is down to their share. True when a group came.
func _step_help(boss: Enemy, help: Array) -> bool:
	var came := false
	while _help_done < help.size() and boss.health <= int(boss.max_health * float(help[_help_done][0])):
		var count := 0
		for pair: Array in help[_help_done][1]:
			var foe := _make_foe(String(pair[0]), _walkable(marker(String(pair[1])) + Vector2(-12 + 24 * (count % 2), 0)))
			teams.register(foe, 1, true, String(foe.definition.get("name", foe.enemy_id)), foe.enemy_id)
			actors_root.add_child(foe)
			foes.append(foe)
			count += 1
		_help_done += 1
		came = true
	return came

## In the ballroom the Sokoli fight to the end, and Pjeskers cooks at the
## buffet instead of waiting in a corner.
func _ballroom_foes() -> void:
	for foe in foes:
		if foe is SokolEnemy:
			(foe as SokolEnemy).escape_share = 0.0
		if foe is PjeskersBoss:
			var pjeskers := foe as PjeskersBoss
			pjeskers.hold_at = Vector2.ZERO
			pjeskers.stove = _walkable(marker("ballroom_buffet")) if markers.has("ballroom_buffet") else _walkable(marker("pjeskers_ballroom"))

## Donat and Opto are both down while the MC is away: the ballroom is lost.
func _on_party_down() -> void:
	if fight == "" or _fight_ending:
		return
	_fight_ending = true
	_fight_lost.call_deferred()

## The Sokol in the current fight, or null.
func _sokol() -> SokolEnemy:
	for foe in foes:
		if is_instance_valid(foe) and foe is SokolEnemy:
			return foe as SokolEnemy
	return null

func _on_sokol_escaped() -> void:
	if fight == "" or _fight_ending:
		return
	_fight_ending = true
	_fight_won.call_deferred(fight)

func _make_foe(enemy_id: String, at: Vector2) -> Enemy:
	_spawned += 1
	var sid := "story_ambar_%s_%d" % [enemy_id, _spawned]
	if enemy_id.begins_with("kiwi_"):
		var kiwi := SkampKiwi.new()
		kiwi.configure(enemy_id, SkampKiwi.ART % enemy_id.trim_prefix("kiwi_"), at, sid)
		kiwi.flee_point = marker("kiwis_enter")
		return kiwi
	if enemy_id.begins_with("parrot_"):
		var parrot := SmokvaBrawler.new()
		parrot.configure(enemy_id, PARROT_ART % enemy_id, at, sid)
		parrot.relentless = true
		if enemy_id == "parrot_luster":
			parrot.glitch_rings = LUSTER_GLITCH_RINGS
		elif enemy_id == "parrot_ruff":
			parrot.chain_hook = true
			parrot.decoy_health = RUFF_DECOY_HEALTH
		elif enemy_id == "parrot_puffa":
			parrot.dash_echo = true
		return parrot
	if enemy_id == "pjeskers":
		var pjeskers := PjeskersBoss.new()
		pjeskers.configure(enemy_id, PjeskersBoss.ART, at, sid)
		pjeskers.relentless = true
		pjeskers.stove = _walkable(marker("pjeskers_stove"))
		pjeskers.hold_at = _walkable(marker("pjeskers_corner"))
		return pjeskers
	if enemy_id == "flasta":
		var flasta := FlastaBoss.new()
		flasta.configure(enemy_id, FlastaBoss.ART, at, sid)
		flasta.relentless = true
		return flasta
	if enemy_id == "nikola":
		var nikola := NikolaBoss.new()
		nikola.configure(enemy_id, NikolaBoss.ART, at, sid)
		nikola.relentless = true
		return nikola
	if enemy_id == "cena":
		var cena := CenaBoss.new()
		cena.configure(enemy_id, CenaBoss.ART, at, sid)
		cena.relentless = true
		return cena
	if enemy_id.begins_with("palace_"):
		var guard := Enemy.new()
		guard.configure(enemy_id, GUARD_ART % enemy_id, at, sid)
		guard.relentless = true
		return guard
	if enemy_id == "firering_hacker":
		var fire := FireRingHacker.new()
		fire.configure(enemy_id, FireRingHacker.ART if ResourceLoader.exists(FireRingHacker.ART) else HACKER_ART, at, sid)
		fire.relentless = true
		return fire
	var hacker := Enemy.new()
	var art := HACKER_ART
	if enemy_id == "void_hacker":
		art = ROCK_ART % "hacker"
	elif enemy_id == "hacker_trooper":
		art = ROCK_ART % "hacker_trooper"
	hacker.configure(enemy_id, art, at, sid)
	hacker.relentless = true
	return hacker

func _spawn_turtles(spots: Array, kinds: Array = TURTLE_KINDS) -> void:
	turtles.clear()
	var i := 0
	for kind: String in kinds:
		# Turtles that share a marker stand in a row below it.
		var shared := spots.count(spots[i]) > 1
		var at := _walkable(marker(String(spots[i])) + (Vector2(-36 + 18 * i, 28) if shared else Vector2.ZERO))
		_spawned += 1
		var turtle := SnowTurtle.new()
		turtle.name = "Turtle" + kind.capitalize()
		turtle.configure("turtle_" + kind, SnowTurtle.ART % kind, at, "story_ambar_turtle_%s_%d" % [kind, _spawned])
		if kind == "pumpoo":
			turtle.refill_point = at
		teams.register(turtle, 0, true, String(TURTLE_NAMES[kind]), turtle.enemy_id)
		actors_root.add_child(turtle)
		turtles.append(turtle)
		i += 1
	director = ArenaTurtleDirector.new(teams, 0)
	director.turtles = turtles
	add_child(director)

## Puts one of the party's bodies on team 0 for the fight, keeping what it had.
func _join_team(body: Node2D) -> void:
	if not is_instance_valid(body) or not teams.entry_of(body).is_empty():
		return
	var collider := body as CollisionObject2D
	_saved_bodies[body.get_instance_id()] = {"node": body, "layer": collider.collision_layer, "mask": collider.collision_mask, "priority": body.process_physics_priority}
	teams.register(body, 0, false, String(body.name), String(body.name))

## Takes `body` out of the fight: it waits unseen outside the palace gate.
func _bench(body: Node2D) -> void:
	if not is_instance_valid(body) or _benched.has(body):
		return
	_benched.append(body)
	body.visible = false
	body.global_position = _walkable(marker("palace_gate_outside") + Vector2(16 * _benched.size(), 24))
	if body is RaidSoldier:
		var companion := body as RaidSoldier
		companion.set_physics_process(false)
		companion.velocity = Vector2.ZERO
		companion.remove_from_group("party_target")
		companion.collision_layer = 0

func _unbench() -> void:
	for body in _benched:
		if not is_instance_valid(body):
			continue
		body.visible = true
		if body is RaidSoldier:
			var companion := body as RaidSoldier
			companion.set_physics_process(true)
			if not companion.down:
				companion.collision_layer = 4 | 64
				companion.add_to_group("party_target")
	_benched.clear()
	# A fight the MC fights alone benches dead Davor with the others.
	_apply_davor_killed()

## Stops or starts the fight while a scene plays.
func _hold_fight(on: bool) -> void:
	_fight_held = on
	var nodes: Array = []
	for entry in teams.fighters:
		var node: Node = entry["node"]
		if is_instance_valid(node) and node != player and not _benched.has(node):
			nodes.append(node)
	for node in actors_root.get_children():
		if node is Projectile or node is SkampKiwi.EggDrop or node is SkampKiwi.Yolk or node is SnowTurtle.Snowball or node is OptoFighter.OptoShield:
			nodes.append(node)
	nodes += get_tree().get_nodes_in_group("kitchen_trap") + get_tree().get_nodes_in_group("pjeskers_plate")
	for node in nodes:
		if is_instance_valid(node):
			node.set_physics_process(not on)
			if node is CharacterBody2D:
				(node as CharacterBody2D).velocity = Vector2.ZERO
	if is_instance_valid(director):
		director.set_physics_process(not on)

## Takes everyone of team 1 and every Turtle in the fight off the map, with
## their shots and helpers, puts the party's bodies back as they were, and
## brings back anyone benched. `all` also forgets the fight and its wave.
func _end_fight(all: bool = true) -> void:
	for node in actors_root.get_children():
		if node is Enemy or node is Projectile or node is SkampKiwi.EggDrop or node is SkampKiwi.Yolk or node is SnowTurtle.Snowball \
				or node is OptoFighter.OptoShield or node is SlashArc or node is IskraTarTrail \
				or node.is_in_group("turtle_ice") or node.is_in_group("skamp_yolk") or node.is_in_group("cap_smash") or node.is_in_group(SmokvaBrawler.FX_GROUP):
			node.queue_free()
	foes.clear()
	turtles.clear()
	if is_instance_valid(director):
		director.queue_free()
	director = null
	if is_instance_valid(party_opto):
		party_opto.cancel_cast()
	if is_instance_valid(party_davor) and party_davor.bow_range == TOWER_BOW:
		party_davor.bow_range = _davor_bow
	teams.clear()
	teams.mc = player
	for id: int in _saved_bodies:
		var saved: Dictionary = _saved_bodies[id]
		var body: Node2D = saved["node"]
		if not is_instance_valid(body):
			continue
		var collider := body as CollisionObject2D
		# A companion who is down keeps his empty layer until he is fed.
		if not (body is RaidSoldier and (body as RaidSoldier).down):
			collider.collision_layer = int(saved["layer"])
		collider.collision_mask = int(saved["mask"])
		body.process_physics_priority = int(saved["priority"])
	_saved_bodies.clear()
	_unbench()
	for group: String in ["damageable", "snow_turtle", "kiwi_hype"]:
		for node in [player, party_donat, party_davor, party_opto]:
			if is_instance_valid(node) and node.is_in_group(group) and not node is Enemy:
				node.remove_from_group(group)
	for node in [player, party_donat, party_davor, party_opto]:
		if is_instance_valid(node) and not node.is_in_group("party_target") and not (node is RaidSoldier and (node as RaidSoldier).down):
			node.add_to_group("party_target")
	_ice_drift.clear()
	_fight_held = false
	_fight_ending = false
	for companion in _companions():
		companion.set_physics_process(true)
		if companion.order == "attack":
			companion.set_order("follow")
	if all:
		fight = ""
		wave = 0
	_sync_story()

func _refresh_status() -> void:
	var ui := _ui()
	if ui != null:
		ui.refresh_location()

## Team 1 beaten: the next wave, or the fight is won.
func _check_wave() -> void:
	if fight == "" or _fight_held or _fight_ending:
		return
	teams._drop_freed()
	if teams.standing_count(1) > 0:
		return
	var waves: Array = FIGHTS[fight]["waves"]
	if wave + 1 < waves.size():
		wave += 1
		for foe in foes:
			if is_instance_valid(foe) and not foe is SkampKiwi:
				foe.queue_free()
		_spawn_wave()
		_hold_fight(true)
		var lines := [_line("", "More of them come out from between the stalls.")]
		if fight == "hall":
			lines = [_line("", "Doors bang on the landing. More guards come down both staircases, and two hackers with them."), _line("Pumpoo", "Keep them on the stairs! Ice on the carpet!")]
		elif wave == waves.size() - 1:
			lines = [_line("", "The last of them come out: Pyjama hackers and Jumpsuits, in no hurry at all."), _line("Pumpoo", "Last lot! Hold the ice!")]
		_scene(lines, func() -> void: _hold_fight(false))
		return
	_fight_ending = true
	_fight_won.call_deferred(fight)

func _fight_won(id: String) -> void:
	set_flag(String(FIGHTS[id]["flag"]))
	_hold_fight(true)
	if bool(FIGHTS[id].get("street", false)):
		_scene([_line("", "The last of them runs off between the houses.")], _end_fight)
		return
	match id:
		"market":
			_scene([
				_line("", "The last hacker runs off down an alley. The market is quiet, and the Turtles are still standing."),
				_line("Pumpoo", "Good. That's the warm-up."),
				_line("Sandro", "(Coming back from the south road.) Pumpoo, Kiwis on the farms. All four of them, digging up the mushroom rows."),
				_line("Pumpoo", "Then the Turtles go south. Feathers are ours."),
				_line("Pumpoo", "Come by the farm if you get bored. If you don't, we'll manage."),
				_line("", "The Turtles head off down the south road, Shelly well ahead of the others."),
				_line("Davor", "The Parrots hold the east gate. Puffa and Ruff, and Jumpsuits with them."),
				_line("Donat", "Then that's mine. I owe those two since Smokva."),
				_line("Opto", "Ours. I'm going with you. Someone has to keep the shield up while you shout at them."),
				_line("Davor", "And Luster's up on the watch tower in the west. From up there he can shoot at anyone in the street. You and I get him down."),
				_line("Donat", "If you finish early, come and watch me work. If not, we'll manage. Like the Turtles."),
				_line("", "Donat and Opto head off east, towards the gate."),
			], func() -> void:
				_end_fight()
				GameState.notify("Donat and Opto hold the east gate. Help them, or leave it to them. Luster is on the watch tower in the west. The Turtles are at the farm in the south."))
		"capwalk":
			_scene([
				_line("", "The last Jumpsuit hacker climbs over the railing and slides down a mushroom stem to the street."),
				_line("Donat", "They do that on purpose, you know. Look cool on the way out."),
			], _end_fight)
		"eastgate":
			_scene([
				_line("Puffa", "Fine! FINE! Julius can do his own fighting!"),
				_line("Ruff", "The real me is leaving now. So is the other one."),
				_line("", "The two Parrots scramble up the watch post and over the wall."),
				_line("Donat", "Thanks for coming. Not that we needed it."),
				_line("Opto", "Together again, then. The palace is north, through the square."),
			], _end_fight)
		"farm":
			set_flag("farm_helped")
			_scene([
				_line("Flaps", "Sugar, we're leaving! Again!"),
				_line("", "The Kiwis scatter between the mushroom rows and are gone over the south wall."),
				_line("Pumpoo", "Thanks for the help. We had it, mind."),
				_line("Shelly", "I had it. The rest of you were slow."),
				_line("Pumpoo", "We'll hold the city. Go and knock on Julius's door."),
			], _end_fight)
		"yard":
			_scene([
				_line("", "The fireballs sputter out one after another. The hacker sits down on the gravel, and the smoke from his hat goes thin and grey."),
				_line("Fire Ring Hacker", "Julius said you'd be tired by now. Julius says a lot of things."),
				_line("", "He crawls off behind the hedges. The gate creaks open, and the others come through."),
				_line("Davor", "Well fought. Alone, against that."),
				_line("Opto", "The palace door is right there."),
				_line("Davor", "Then that's where we go next."),
			], func() -> void:
				_end_fight()
				GameState.notify("The city is won. The fight in the palace is not in the game yet."))
		"hall":
			_scene([
				_line("", "The last guard drops his halberd and runs up the stairs. The hall goes quiet, apart from the ice cracking on the carpet."),
				_line("Pumpoo", "Two ways up from here. The gallery on the left, and the service stairs from the kitchen below."),
				_line("Pumpoo", "We take the gallery. You take the kitchen. Whoever gets to the top first waits for the others."),
				_line("Donat", "The kitchen. I could eat."),
				_line("Opto", "Be careful, Pumpoo."),
				_line("Pumpoo", "Careful is for people without shells. Sandro, Fidger, with me."),
				_line("", "The three Turtles go through the side door into the gallery."),
			], func() -> void:
				_end_fight()
				GameState.notify("The Turtles took the gallery. The stairs down to the kitchen are in the east corner of the hall."))
		"kitchen":
			_scene([
				_line("", "Pjeskers kicks over the big pot. Hot grease runs across the floor between you and him."),
				_line("Pjeskers", "Dinner is at eight, upstairs! Don't be late!"),
				_line("", "He tears the planks off the service stairs and runs up them. A moment later something heavy slides against the door at the top."),
				_line("", "His kitchen hands run out after him, and the traps go quiet."),
				_line("Donat", "He'll be up there when we get there. With a pan."),
				_line("Opto", "Then we go round. Through the gallery, after the Turtles."),
			], func() -> void:
				_end_fight()
				GameState.notify("Pjeskers ran up the service stairs. Go back up to the hall and through the gallery door."))
		"cena":
			_scene([
				_line("", "Cena flickers into view, one hand pressed to his side. Under the dotted mask he is breathing hard."),
				_line("Cena", "You hit me. Nobody hits me."),
				_line("", "He fades again. The footprints run to the far end of the gallery and out through the side door, and the door swings shut."),
				_line("Pumpoo", "He'll be up there. With the others."),
				_line("Pumpoo", "Sandro and Fidger stay here till it's done. Then we take them home."),
				_line("Donat", "Then let's get it done."),
				_line("Opto", "(He looks at the green door between the niches.) That one's open now. Cena must have come out of there."),
			], func() -> void:
				_end_fight()
				GameState.notify("Cena got away. The ballroom is up the side stairs at the end of the gallery."))
		"ballroom":
			_scene([
				_line("", "Flasta goes down on one knee, and her sword rings on the marble. Pjeskers's pan is on the floor beside him, and Cena lies where the ice gave him away."),
				_line("Flasta", "Julius... said you'd be easy."),
				_line("", "The ballroom is quiet. Through the hole in the wall comes the noise of the fight in the market."),
				_line("Pumpoo", "That was for Sandro and Fidger."),
				_line("Donat", "Now the MC. To the market."),
			], func() -> void:
				_end_fight()
				_apply_mc_away()
				_sync_story())
		"luster":
			_scene([
				_line("", "Luster's chandelier flickers and goes dark. He sits down hard on the tower cap."),
				_line("Luster", "That... wasn't the trick he promised me."),
				_line("", "He slides down the far side of the cap and runs off along the wall."),
				_line("Davor", "That's the tower clear. The palace gate is north, past the square."),
			], func() -> void:
				_end_fight()
				GameState.notify("Luster is beaten. The palace gate is in the north."))

# ---------- losing a fight ----------


func _on_health_changed(health: int, max_health: int) -> void:
	if fight == "" or _fight_ending or health > 0:
		return
	GameState.health = 1
	GameState.health_changed.emit.call_deferred(1, max_health)
	_fight_ending = true
	_fight_lost.call_deferred()

func _fight_lost() -> void:
	var id := fight
	if id == "":
		return
	_hold_fight(true)
	var lines := [
		_line("", "A blow knocks you flat, and for a moment Pajser spins round you."),
		_line("Davor", "Up! Get up! This is Julius's town; nobody rests here."),
	]
	if id == "yard":
		lines = [
			_line("", "The fire closes round you and you go down on the gravel."),
			_line("Davor", "(Through the gate.) Up! When the ground glows, back off!"),
		]
	if id == "luster":
		lines = [
			_line("", "The bolts close round you and you go down in the grass."),
			_line("Davor", "Up! Watch the pink flash, then move!"),
		]
	if id == "hall":
		lines = [
			_line("", "A halberd shaft catches you behind the knees and you go down on the carpet."),
			_line("Donat", "Up! The crossbows first, they never stop shooting."),
		]
	if id == "kitchen":
		lines = [
			_line("", "The frying pan rings off your head, and the kitchen spins."),
			_line("Donat", "Up! Hit him while he cooks, and keep off anything that glows."),
		]
	if id == "ballroom":
		lines = [
			_line("", "Flasta's sword and its pink echo come down together, and the ballroom spins."),
			_line("Pumpoo", "Up! Both of you! Step away after she swings, and knock the cook's plates down."),
		]
	if id == "nikola_air":
		lines = [
			_line("", "Nikola knocks you out of the sky. You catch yourself a hand's width over the cobbles, and rise again."),
		]
	if id == "nikola_market":
		lines = [
			_line("", "Nikola's fist comes down, and the market goes dark for a moment."),
			_line("Davor", "Up! Keep away from where he lands, the whole ground shakes!"),
		]
	if id == "cena":
		lines = [
			_line("", "You never see the blow. You are on the floor, and a line of footprints walks away from you."),
			_line("Pumpoo", "Up! Stand close to the others. He picks whoever is alone."),
		]
	_scene(lines, func() -> void:
		GameState.restore_health()
		start_fight(id))

# ---------- the party ----------

func _companions() -> Array[RaidSoldier]:
	var out: Array[RaidSoldier] = []
	for companion in [party_donat, party_davor, party_opto]:
		if is_instance_valid(companion):
			out.append(companion)
	return out

## The companions with the MC, leaving out Donat and Opto while they hold
## the east gate.
func _with_mc() -> Array[RaidSoldier]:
	var out: Array[RaidSoldier] = []
	for companion in _companions():
		if not _away.has(companion):
			out.append(companion)
	return out

## Whether Donat and Opto hold the east gate on their own: after the market,
## until the east gate is won, except while the MC fights there with them.
func pair_away() -> bool:
	return has_flag("market_won") and not has_flag("eastgate_won") and fight != "eastgate"

## Donat and Opto, the pair who hold the east gate.
func _gate_pair() -> Array[RaidSoldier]:
	var out: Array[RaidSoldier] = []
	for companion: RaidSoldier in [party_donat, party_opto]:
		if is_instance_valid(companion):
			out.append(companion)
	return out

## Whether Davor keeps the palace door, from the moment the others go in.
func davor_outside() -> bool:
	return has_flag("palace_entered") and not has_flag("nikola_thrown")

## Donat and Opto stay in the palace with Pumpoo after the ballroom, while the
## MC fights Nikola and then faces Julius alone.
func pair_in_palace() -> bool:
	return has_flag("ballroom_won") and not has_flag("julius_erased")

## The companions away from the party, each with where they stand and what
## they are doing there: Donat and Opto at the east gate, Davor at the
## palace door.
func _away_spots() -> Dictionary:
	var out: Dictionary = {}
	if pair_away():
		var i := 0
		for companion in _gate_pair():
			out[companion] = [_walkable(marker("eastgate_fight") + EASTGATE_WAIT[i]), "holding the east gate"]
			i += 1
	if pair_in_palace():
		for pair: Array in [[party_donat, "ballroom_donat"], [party_opto, "ballroom_opto"]]:
			if is_instance_valid(pair[0]):
				out[pair[0]] = [_walkable(marker(String(pair[1]))), "in the palace with Pumpoo"]
	if davor_outside() and is_instance_valid(party_davor):
		out[party_davor] = [_walkable(marker("palace_door_at") + DAVOR_DOOR), "keeping the palace door"]
	return out

## Sends the companions who are away (_away_spots) to their places, and the
## others back to the party. While away they stand there, cannot be taken
## over, and no hacker elsewhere goes for them.
func _sync_split() -> void:
	if party == null:
		return
	var spots := _away_spots()
	for companion: RaidSoldier in spots:
		if not _away.has(companion):
			_away.append(companion)
			party.set_playable(companion, false)
		# A party move (stairs, a door) takes everyone; they go back to their place.
		var spot: Vector2 = spots[companion][0]
		if companion.global_position.distance_to(spot) > 24.0 or companion.leaping():
			companion.place(spot)
		companion.hold_at(spot, String(spots[companion][1]))
		companion.remove_from_group("party_target")
	for companion in _away.duplicate():
		if spots.has(companion):
			continue
		_away.erase(companion)
		if not is_instance_valid(companion):
			continue
		party.set_playable(companion, true)
		if fight == "":
			companion.set_order("follow")
		if not companion.down:
			companion.add_to_group("party_target")

## Donat, Davor in the Elite Armor and Opto follow the player, as on Smokva.
func _sync_party() -> void:
	if player == null:
		return
	if party == null:
		party = TravelParty.new(self)
		add_child(party)
		party_donat = DonatFighter.new()
		party_donat.name = "PartyDonat"
		party_donat.configure("donat", "Donat", "res://assets/art/smokva/donat.png", _walkable(player.global_position + Vector2(-18, 14)), "sword", 0, self)
		party_donat.max_health = 320
		party_donat.health = 320
		party_donat.armor = 3
		party_donat.speed = 92.0
		party_donat.strike_damage = int(GameData.enemy("donat_duel").get("damage", 28))
		party_donat.apply_ledomat_reward()
		party_donat.strike_cooldown = 1.1
		actors_root.add_child(party_donat)
		party_donat._refresh_health_bar()
		party_donat.set_talk(talk_to_donat)
		party.add_companion(party_donat)
		party_davor = RaidSoldier.new()
		party_davor.name = "PartyDavor"
		party_davor.configure("davor", "Davor", "res://assets/art/engineeria/davor.png", _walkable(player.global_position + Vector2(18, 14)), "sword", 1, self)
		party_davor.max_health = 260
		party_davor.health = 260
		party_davor.halve_when_controlled = true
		party_davor.speed = 100.0
		party_davor.strike_damage = 30
		party_davor.strike_cooldown = 0.6
		party_davor.follow_sight = 140.0
		party_davor.can_leap = true
		GameState.dress_davor(party_davor)
		actors_root.add_child(party_davor)
		party_davor._refresh_health_bar()
		party_davor.set_talk(talk_to_davor)
		party.add_companion(party_davor)
		party_opto = OptoFighter.create(self, _walkable(player.global_position + Vector2(0, 22)), 2)
		actors_root.add_child(party_opto)
		party_opto._refresh_health_bar()
		party_opto.set_talk(talk_to_opto)
		party_opto.add_to_group("opto")
		party_opto.return_point = player.respawn_position
		party.add_companion(party_opto)
		party.everyone_down.connect(_on_party_down)
	party.select(0)
	for companion in _companions():
		companion.revive(companion.max_health)
		if _away.has(companion):
			continue
		var offset := Vector2(-18, 14) if companion == party_donat else (Vector2(18, 14) if companion == party_davor else Vector2(0, 22))
		companion.global_position = _walkable(player.global_position + offset)
		companion.set_order("follow")
	party.player_order = "follow"
	_apply_mc_away()

func controlled_actor() -> CharacterBody2D:
	if party != null:
		return party.controlled_actor()
	return super.controlled_actor()

func party_leader() -> Node2D:
	return party.controlled_actor() if party != null else player

func attack_as(actor: CharacterBody2D) -> void:
	if party != null and party.attack_as(actor):
		return
	super.attack_as(actor)

## 1-4 and Q, R, T for the party.
func _unhandled_input(event: InputEvent) -> void:
	if party != null and player != null and not player.ui_is_open() and not get_tree().paused:
		if fight != "" and bool(FIGHTS[fight].get("alone", false)) and TravelParty.party_key(event):
			GameState.notify("The others are behind the gate.")
			get_viewport().set_input_as_handled()
			return
		if party.handle_input(event):
			get_viewport().set_input_as_handled()
			_refresh_status()
			return
		if event.is_action_pressed("order_ice") and order_ice():
			get_viewport().set_input_as_handled()
			return
	super._unhandled_input(event)

## B in the fights with Cena: Pumpoo sprays a jet of ice from where he stands
## along the way the player's body faces, so Cena has to cross it. True when
## the key was used here.
func order_ice() -> bool:
	if fight not in ["cena", "ballroom"] or _fight_held:
		return false
	var actor := controlled_actor()
	var facing: Vector2 = actor.get("facing") if actor != null and actor.get("facing") != null else Vector2.RIGHT
	for turtle in turtles:
		if is_instance_valid(turtle) and turtle.kind() == "pumpoo":
			var why := turtle.order_jet(facing)
			if why != "":
				GameState.notify(why)
			return true
	return false

## Test hook: an ArenaMcAi that plays the MC in the Nikola fights (tests/arena_nikola).
var fight_ai: ArenaMcAi

func drive_player_body(body: Player, delta: float) -> bool:
	if fight_ai != null and fight in ["nikola_market", "nikola_air"] and not _fight_held and party.controlled == 0:
		fight_ai.step(body, self, delta)
		return true
	return party != null and party.drive_player_body(body, delta)

## Who a fighter of either team may pick: as in ArenaWorld, a Turtle hidden in
## Sandro's disguise or Fidger's snow cloud is skipped.
func nearest_hostile(origin: Vector2, radius: float) -> Enemy:
	var nearest: Enemy
	var best := radius
	for node in get_tree().get_nodes_in_group("damageable"):
		if not node is Enemy or not node.visible or node.is_queued_for_deletion() or node.is_in_group("turtle_disguised"):
			continue
		# Cena unseen: only while his fresh wet prints give him away.
		if node.is_in_group("unseen") and not (node is CenaBoss and (node as CenaBoss).tracked()):
			continue
		if fight != "" and teams.team_of(node) == 0:
			continue
		if SnowTurtle.SnowCloud.hides(get_tree(), (node as Node2D).global_position, origin):
			continue
		var distance := origin.distance_to((node as Node2D).global_position)
		if distance < best:
			nearest = node
			best = distance
	# Nikola in the air is out of the "damageable" group, but Davor can still
	# shoot at him (_step_nikola_market).
	if fight == "nikola_market":
		var nikola := _nikola()
		if nikola != null and nikola.airborne() and origin.distance_to(nikola.global_position) < best:
			nearest = nikola
	return nearest

## As ArenaWorld.movement_factor: Sandro's paint, Scoot's hype ring for his own
## team, Flaps' yolk for the other team.
func movement_factor(at: Vector2, mover: Node = null) -> float:
	if SmokvaBrawler.held(mover):
		return 0.0
	var factor := 1.0
	if SnowTurtle.Paint.on(mover):
		factor *= SnowTurtle.Paint.SLOW
	if PjeskersBoss.dizzy(mover):
		factor *= PjeskersBoss.DIZZY_SLOW
	if fight == "":
		return factor
	var team := teams.team_of(mover)
	if mover is SkampKiwi and SkampKiwi.in_hype(get_tree(), at):
		factor *= SkampKiwi.HYPE_SPEED
	for yolk in get_tree().get_nodes_in_group("skamp_yolk"):
		if yolk is SkampKiwi.Yolk and teams.team_of(yolk) != team and (yolk as SkampKiwi.Yolk).covers(at):
			factor *= YOLK_SLOW
			break
	return factor

func _physics_process(delta: float) -> void:
	if player != null and not get_tree().paused:
		_check_triggers()
		_check_wave()
	if fight == "luster":
		_step_luster()
	elif fight == "nikola_caps":
		_step_nikola(delta)
	elif fight == "nikola_air":
		_step_nikola_air()
	elif fight == "nikola_market" and _davor_last >= 0.0:
		_step_davor_last(delta)
	elif fight == "nikola_market":
		_step_nikola_market()
	elif fight != "" and FIGHTS[fight].has("help"):
		var sokol := _sokol()
		if sokol != null and not sokol.has_escaped and _step_help(sokol, FIGHTS[fight]["help"]):
			sokol.shout("To me! In here!")
	if fight != "":
		teams.step_shields(delta)
		if not get_tree().get_nodes_in_group("turtle_ice").is_empty():
			_slide_on_ice(delta)
		else:
			_ice_drift.clear()
	if _camera != null and player != null:
		var id := area()
		if id != _camera_area:
			_camera_area = id
			refresh_camera()
			_refresh_status()
			_check_capwalk()

## On Pumpoo's ice everyone keeps sliding, whichever team they are on (as in ArenaWorld).
func _slide_on_ice(delta: float) -> void:
	for entry in teams.fighters:
		if not is_instance_valid(entry["node"]) or not entry["node"] is CharacterBody2D or teams.is_beaten(entry["node"]):
			continue
		var mover := entry["node"] as CharacterBody2D
		var id := mover.get_instance_id()
		if not SnowTurtle.IcePatch.under(get_tree(), mover.global_position):
			_ice_drift.erase(id)
			continue
		var drift: Vector2 = _ice_drift.get(id, mover.velocity)
		drift = drift.lerp(mover.velocity, clampf(ICE_GRIP * delta, 0.0, 1.0))
		_ice_drift[id] = drift
		mover.move_and_collide(drift * ICE_SLIDE * delta)
