class_name SmokvaWorld
extends GameWorld

## Smokva: Krešo's bar on a space rock in the Sea of Propuh, modelled on Caffe
## bar Smokva in Ždrelac. Built by tools/build_smokva_world.py from the
## approved concept (tools/create_smokva_concept.py).
##
## Two lobes joined by a stone bridge: the landing pad with the Lasta on the
## west lobe, the bar and its walled yard on the east one. The bar is a single
## room: the counter and the drinks at the top right, the couch under the TV at
## the top left, table soccer and darts on the left. Krešo plays darts and
## table soccer with the player (scripts/ui/darts_game.gd and
## scripts/ui/table_soccer_game.gd).
##
## Krešo is greedy and cheap but fun, with a strange sense of humour; he likes
## beer and is a little paranoid and delusional. The eight hackers from
## tools/create_hacker_designs.py drink here and can be talked to; each has a
## few lines that come round in turn.
##
## The story here: the player asks Krešo about the Republic ship that took
## Davor, and he points them to Donat, a grumpy young rank 12 hacker at the
## second table. Three of the hackers are the Purple Parrots, a gang on
## Julius's payroll (Puffa, Luster their leader, and Ruff, each with a purple
## feather). When the player goes to Donat they step in: Julius wants the
## player, and whatever the player answers, it comes to a fight. Donat wants
## no part of it. Krešo throws everyone out, and in the yard, just before the
## fight, the player and Donat switch bodies by accident, which forces him to
## fight. During the fight they switch again every SWITCH_SECONDS; both bodies
## flicker shortly before, and a switch waits while Donat's body is down. They
## switch back for good once the fight ends. The other five hackers watch.
## Afterwards Donat duels the player in their own bodies, tells them the ship
## went to Bavarin, and joins. The fighters and their powers are in
## scripts/actors/smokva_brawler.gd and scripts/actors/donat_fighter.gd.
##
## Neither fight is saved halfway: the flags record only finished steps, so a
## load goes back to before the fight and the player starts it again by
## talking to Donat. The Lasta flies here from R-7 or Otpornik, and Otpornik is
## not offered again from Smokva.
##
## After Bavarin (BavarinWorld) the Lasta comes back here with Davor freed
## (back_from_bavarin), and from then on Veki flies to Skamp (SkampWorld). Donat and Davor travel with the player as a party
## (TravelParty, _sync_party): 1, 2 and 3 put the player in their own body,
## Donat's or Davor's, and Q, R and T order the others to follow, hold or
## attack.
##
## The flight back is played: the party starts in the Lasta's control room
## (in_flight, the "flight" area below the bar on the map) and trains on her
## top deck, up the ladder (the "deck" area), on the
## way (LastaTraining). Donat teaches the MC Glitching I, Evade and Combo, with
## two drills; Davor runs his own two drills and his boost comes after them
## (GameState.complete_davor_drills). When all four are done Veki lands, the
## first arrival plays a short scene ("back_seen"), and Krešo has news: a
## Republic wanted poster for the MC signed by Dvornik, one of the three Istrators
## ("kizaru_news"). After that Veki flies on to Skamp. Saves from before the flight
## was added, which already have "back_seen", are counted as landed.
##
## The flight from Skamp, after Opto's goodbye to Dalibor (SkampWorld.farewell),
## is played the same way (flight() is "skamp"): Davor trains Opto on the top
## deck with the player in Opto's body (SKAMP_FLIGHT_DRILLS, LastaTraining),
## and Veki lands only once every drill is done. The last drill gives Opto his
## trained powers (OptoFighter.trained). Its flags have the "skamp_flight_"
## prefix (SKAMP_FLIGHT_PREFIX). Another teacher's drills for this flight go
## in SKAMP_FLIGHT_DRILLS under the teacher's name.
##
## On that flight, once the drills are done, Veki spots the Snow Turtles'
## ship instead of landing. A ship battle with them (TURTLE_BATTLE_LINES)
## always ends with their grappling hook in the Lasta ("harpooned"), and the
## five Turtles (scripts/actors/snow_turtle.gd) come over the planks to fight
## the party on the two roofs: the Lasta's top deck and their own ship's roof,
## the "board" area below the top deck on the map. Nobody dies: a beaten
## Turtle sits down, and when all five sit the Turtles say it was a test,
## admit the attack on the diplomats' ship at Chvarak, propose the attack on
## Julius, and warn that Dvornik's ship is on Smokva. A knocked-out player is
## helped up by Pumpoo and the fight starts again. The flags have the
## "skamp_flight_" prefix: "turtles_hooked" once the hook is in, so a load
## goes straight back to the roof fight, and "turtles_done" after it. Before
## they leave, Pumpoo's crew fits their grappling hook to the Lasta ("hook",
## which ShipBattle reads as HOOK_FLAG: R fires it in every ship battle).
##
## After the Turtles, talking to Veki starts the ship battle with Dvornik's
## Istrator ship over Smokva (KIZARU_BATTLE_LINES, GameData.SHIPS "kizaru_ship").
## Dvornik stays on the ground and sends it up with his two Admins, Zvonko and
## Mladen. One of its escorts fights the Lasta first, then two more, and only
## then does the Istrator ship come in and try to hook her. Losing (her hull, or
## its hook catching her), Veki pulls the Lasta out and the battle can be tried
## again. When the Lasta's hook catches the Istrator ship, at any hull, the party
## crosses the chain into it ("kizaru_ship_beaten"; Veki offers the crossing again later,
## and the hole in the coat room leads back).
##
## Inside, the ship has three decks to the right of everything else on the
## map ("kz_main", "kz_upper", "kz_lower"; KZ_LINKS are the stairs, ladders
## and the down-only laundry chute between them, KZ_SPOTS the things to look
## at). The way to the bridge goes up the spiral stair and down the far
## stairs; the Trophy Room's door to the gallery is bolted on the Trophy Room
## side and, once unbolted ("kz_shortcut_open"), is a short way back to the
## chain. Walking onto the bridge starts the fight with Zvonko and Mladen
## (KizaruAdmin), with Krešo chained to the wheel between them and the door
## sealed behind the party. Mladen's trapdoor drops the MC, the wanted Brine,
## into the brig on the lower deck (kizaru_mc_below), and Donat, Davor and Opto
## fight the Admins, the player switching between them; the MC climbs back up
## when the fight ends. All three down, or a load, starts it again, and beating
## both frees Krešo ("kizaru_admins_beaten").
##
## Then Veki lowers the damaged Istrator ship onto the pad on the chain
## (land_kizaru_ship). The flight from Skamp ends there ("done"), and
## "kizaru_landed" is set: the wreck stands where the Lasta usually does, the
## Lasta hovers above it with Donat, Davor, Opto and Krešo watching from her
## top deck, and the MC jumps down alone. Walking into the yard past the gate
## starts the duel with Dvornik (Dvornik, scripts/actors/dvornik.gd), with
## Republic soldiers standing round the fence and only watching
## (start_dvornik_duel; "dvornik_met" after the first time). A knockout or a
## load starts the duel again. Beating him ("dvornik_beaten") gives the MC his
## Elite Armor (GameData "elite_armor"); Dvornik, in navy underclothes and
## white gloves, leaves in a Republic launch, Veki drags the wreck off the pad
## and lands the Lasta in her usual place (_dvornik_won, _dvornik_leaves,
## _lasta_lands).
##
## The same two decks are the parked Lasta's inside when she stands on the pad:
## the ramp (lasta_ramp) leads up to the airlock in the control room, and the
## stairs go between the control room and the lower deck.

const SMOKVA_MAP := "res://maps/smokva.tmj"
const ART := "res://assets/art/smokva/"
const FLAG_PREFIX := "smokva_"
const TouchControls := preload("res://scripts/ui/touch_controls.gd")
const DartsGameScript = preload("res://scripts/ui/darts_game.gd")
const TableSoccerScript = preload("res://scripts/ui/table_soccer_game.gd")
## The rock and the room in map pixels (tools/build_smokva_world.py).
const OUTSIDE_RECT := Rect2(0, 0, 960, 600)
const ROOM_RECT := Rect2(280, 792, 400, 280)
## Drinks at the bar: price in gold, health restored, and what Krešo says.
const DRINKS := {
	"beer": {"name": "Beer", "price": 6, "health": 5,
		"line": "Six gold. (He counts it twice and bites one coin.) Cheers. I'll have one too, to keep you company. You're paying for that one as well."},
	"pelinkovac": {"name": "Pelinkovac", "price": 9, "health": 10,
		"line": "Pelinkovac. Forty herbs. I know thirty-nine of them. The fortieth is a secret, and a secret costs extra. Nine gold."},
	"cedevita": {"name": "Cedevita", "price": 4, "health": 3,
		"line": "Cedevita, orange. Four gold: two for the powder, one for the water, one for stirring. I stirred it very well."},
}
## Food from Krešo's kitchen: ordinary food items (GameData "toast", "burek",
## "cevapi") that go into the pack, eaten with H or given to a companion from
## the pack. Price and healing come from GameData; here is what Krešo says.
const FOOD_LINES := {
	"toast": "Toast, ham and cheese. The ham is real. The cheese is mostly real. The crumbs stay here, they're mine.",
	"burek": "Burek with meat. Yesterday's, but yesterday was a good day. Yogurt is extra. Looking at the yogurt is also extra.",
	"cevapi": "Ten ćevapi with onion and lepinja. Nobody fights well hungry. Nobody pays well hungry either.",
}
## The hackers drinking at Smokva: sprite (assets/art/smokva/hackers/), name and
## the lines they say, one per talk, in turn.
const HACKERS := {
	"aquarium": {"name": "Fishbowl", "lines": [
		"Don't tap the glass. Server gets nervous. Server is the fish.",
		"Server is my backup. Everything I know, I told him first. He forgets it in three seconds, so it's very secure.",
		"Krešo charges me for the water every time I top up the bowl. He calls it a cover charge.",
	]},
	"big_puffer": {"name": "Puffa", "lines": [
		"Mmf. Mmf mmf mmf.",
		"(He pulls the zip down an inch.) I said the jacket is the right size. (He zips it back up.)",
		"Mmmf! (He points at the dartboard, then at himself, then gives you a thumbs up.)",
	]},
	"grills": {"name": "Floppy", "lines": [
		"One point four four megabytes on my chest. My whole life's work. Fits nicely.",
		"The hat? I can't see a thing. Hacking is all done by feel.",
		"Krešo owes me three beers from darts. He says the board was wet. The board is indoors.",
	]},
	"fur_ruff": {"name": "Ruff", "lines": [
		"The nose is not a joke, darling. It's a red light. It means stop looking at me.",
		"Three chains: one for work, one for play and one in case the other two get stolen.",
		"Krešo says the jukebox listens to us. I unplugged it twice. It still plays.",
	]},
	"cap_stack": {"name": "Fivecap", "lines": [
		"Five caps, one for each project. When a project is done, a cap comes off. It hasn't happened yet.",
		"Number 4. Four what? Just 4.",
		"Table soccer with Krešo? He spins the rods. Everybody knows. Nobody says.",
	]},
	# Fivecap also sells arrows (ARMS_DEALER): after his line he offers to open his coat.
	"cable_durag": {"name": "Plug", "lines": [
		"This is Ekran. Say hello, Ekran. (The monitor grins at you.)",
		"Plug the cables in and I run all night. That's not a figure of speech.",
		"Out here the only network is the stars. Slow, but honest.",
		"Ekran welds, too. Plates, motors, anything that holds still. Bring gold, he eats a lot of power.",
	]},
	"rainbow_clown": {"name": "Bonbon", "lines": [
		"Honk. That's hello. Honking is free; at Smokva nothing else is.",
		"My headphones play one song, the same one as the jukebox. We're in sync.",
		"I asked Krešo for a glass of water. He charged me for the glass.",
	]},
	"chandelier": {"name": "Luster", "lines": [
		"Luster, like the lamp. It's on my head so people know where the party is.",
		"Every ring is from a different job. Don't ask which job.",
		"Krešo says the fig tree is watching us. I've been watching it back. Nothing yet.",
	]},
}
## Where the hackers stop on their rounds, at half size like the concept art:
## "room" points are from the bar's top left, "yard" points from the rock's.
## Chairs stand 7 to the side of each table; a hacker at a chair is at the
## table. Krešo's end of the counter (stools 140 to 160) stays free for the
## player.
const PLACES := {
	"table_1_left": ["room", Vector2(113, 69)], "table_3_right": ["room", Vector2(143, 93)],
	"table_4_right": ["room", Vector2(183, 93)], "table_5_left": ["room", Vector2(113, 117)],
	"table_6_right": ["room", Vector2(167, 117)],
	"stool_120": ["room", Vector2(120, 55)], "stool_130": ["room", Vector2(130, 55)],
	"stool_170": ["room", Vector2(170, 55)], "stool_180": ["room", Vector2(180, 55)],
	"stool_190": ["room", Vector2(190, 55)],
	"jukebox": ["room", Vector2(107, 27)], "couch": ["room", Vector2(20, 31)],
	"darts_line": ["room", Vector2(78, 112)], "darts_watch": ["room", Vector2(80, 124)],
	"soccer_low": ["room", Vector2(22, 88)], "soccer_high": ["room", Vector2(20, 52)],
	"garden_1": ["yard", Vector2(305, 217)], "garden_2": ["yard", Vector2(341, 203)],
	"garden_3": ["yard", Vector2(283, 239)],
	"lounge_1": ["yard", Vector2(409, 151)], "lounge_2": ["yard", Vector2(437, 155)],
	"swing": ["yard", Vector2(314, 174)],
	"donat_seat": ["room", Vector2(165, 71)],
}
## Each hacker's round: places and how many seconds they stay at each.
const ROUTINES := {
	"aquarium": [["table_1_left", 25.0], ["jukebox", 6.0], ["stool_120", 14.0]],
	"big_puffer": [["stool_130", 30.0], ["darts_line", 14.0]],
	"grills": [["table_5_left", 22.0], ["darts_watch", 16.0], ["stool_170", 12.0]],
	"fur_ruff": [["couch", 30.0], ["table_3_right", 20.0], ["jukebox", 8.0]],
	"chandelier": [["table_4_right", 28.0], ["stool_180", 14.0], ["lounge_1", 25.0]],
	"cable_durag": [["lounge_2", 30.0], ["swing", 14.0], ["garden_2", 20.0]],
	"rainbow_clown": [["garden_1", 25.0], ["soccer_low", 20.0], ["stool_190", 12.0]],
	"cap_stack": [["garden_3", 25.0], ["soccer_high", 20.0], ["table_6_right", 15.0]],
}

## The Purple Parrots: their hacker id, the enemy they fight as and their sprite with the feather.
const PARROTS := {
	"big_puffer": {"enemy": "parrot_puffa", "art": "hackers/parrot_puffa.png"},
	"chandelier": {"enemy": "parrot_luster", "art": "hackers/parrot_luster.png"},
	"fur_ruff": {"enemy": "parrot_ruff", "art": "hackers/parrot_ruff.png"},
}
## Where everyone stands for the fight in the yard, from the bar door, in map pixels.
const FIGHT_PLAYER := Vector2(-16, 64)
const FIGHT_DONAT := Vector2(16, 64)
const FIGHT_PARROTS := [Vector2(-56, 150), Vector2(0, 170), Vector2(56, 150)]
## The five hackers who do not fight watch from round the yard.
const WATCH_PLACES := ["garden_1", "garden_2", "garden_3", "lounge_1", "swing"]
## The duel ends when Donat is down to this share of his health (his guard is
## broken) or when he knocks the player down.
const DUEL_GUARD_SHARE := 0.5
## In the fight with the Parrots only one of them attacks at a time; the turn
## passes on after this many seconds.
const PARROT_TURN_SECONDS := 5.0
## Where Donat watches from before the fight, among the watchers, from the bar door.
const FIGHT_DONAT_WATCH := Vector2(100, 70)
## In the fight the player and Donat switch bodies every SWITCH_SECONDS; both
## bodies flicker for the last SWITCH_WARN_SECONDS before it.
const SWITCH_SECONDS := 8.0
const SWITCH_WARN_SECONDS := 2.0
## What Donat shouts at each switch, in turn.
const SWITCH_BARKS := ["AGAIN?!", "Give it back!", "Stop DOING that!", "Your body smells like fish."]
## How often the player's body, driven by Donat, looks for a new path.
const BODY_REPATH_SECONDS := 0.4
## What Donat says before anyone asks him about the ship, in turn.
const DONAT_LINES := [
	"Busy. Being the strongest on this rock is a full-time job.",
	"Everyone here's beaten. Some of them twice. It's boring.",
	"Krešo says I scare away customers. Not my fault they're soft.",
]

## What Krešo says when the player comes to the bar, one per visit, in turn.
const KRESO_LINES := [
	"Welcome to Smokva. Beer is six gold. Water is seven; water has to be shipped in.",
	"Don't lean on the counter. The Republic can hear through wood. I read that somewhere. Or I dreamed it.",
	"This is my fourth beer. The first three were quality control.",
	"See the fig tree outside? Only one in the whole Sea. People have tried to steal it. I sleep with one eye on it.",
	"Your pilot, Veki. She looked at my fridge like she knows something. Does she know something?",
	"A tab? No tabs. The last man with a tab turned into a space rock. That's how R-7 got there.",
]
## Krešo's greeting the first time the player talks to him.
const KRESO_EYES_LINES := [
	["Krešo", "Funny eyes. When did you go blind? HA!"],
	["Krešo", "You remind me of some fucker that used to drink here, years back. Same look, like you're listening to somebody I can't hear."],
	["You", "Who was he?"],
	["Krešo", "Oh, that was a long time ago. Don't really remember. (He wipes the same glass for a long time.)"],
]

## The photo on the bar wall, top left in assets/art/smokva/room.png pixels
## (tools/create_davor_photo_concept.py). The room is drawn at twice that size.
const PHOTO_FRAME_AT := Vector2(60, 6)
const PHOTO := ART + "davor_photo.png"

## The Lasta on the pad, top left in map pixels.
const LASTA_AT := Vector2(46, 262)
## The drills that finish each teacher's part of the flight (LastaTraining).
const DONAT_DRILLS := ["evade", "combo"]
const DAVOR_DRILLS := ["footwork", "timing"]
## The drills on the flight from Skamp, by teacher. Each is done once its flag
## (drill_flag) is set.
const SKAMP_FLIGHT_DRILLS := {"davor": ["moving_shield", "two_rings", "golden_armor"], "donat": ["repeat"]}
const SKAMP_FLIGHT_PREFIX := "skamp_flight_"
## The names the teachers offer the Skamp flight drills under.
## On ice a body's slide turns towards where it is walking at this rate (per
## second), and carries it this share of its walking speed on top.
const ICE_GRIP := 1.4
const ICE_SLIDE := 0.9
const DRILL_NAMES := {"moving_shield": "Moving shield", "two_rings": "Two rings", "golden_armor": "Golden Armor", "repeat": "Repeat"}
## Radio lines in the ship battle with the Snow Turtles, who hook the Lasta.
const TURTLE_BATTLE_LINES := {
	"start": [["Pumpoo", "Lasta! Lovely ship. We'd like a closer look. A much closer look."],
		["Veki", "Who flies a ship shaped like a soup bowl?"],
		["Davor", "Keep them off our side, Veki. That launcher on their roof isn't for show."]],
	"side_open": [["Veki", "They're off our {side}. Fire!"]],
	"hit": [["Opto", "They're throwing snow at us! In space!"]],
	"low": [["Veki", "She can't take much more. They're not even trying to sink us."]],
	"harpoon": [["Veki", "Red strip off their side! That's a hook. Get out of it!"]],
	"harpoon_miss": [["Pumpoo", "Missed! Reel it in, Fidger. Again!"]],
	"point_blank": [["Pumpoo", "Enough dancing. Hook her!"],
		["Veki", "They're right on top of us. I can't shake them!"]],
}
## Radio lines in the ship battle with Dvornik's Istrator ship over Smokva.
const KIZARU_BATTLE_LINES := {
	"start": [["Dvornik", "(On the radio, from the ground.) Lasta. Is that a ship or a soup pot? I don't go up there; space is dusty. Zvonko, Mladen: clean them out of my sky."],
		["Zvonko", "Ladies and gentlemen, round one! An escort warms up the soup pot. The gold waits for the main event!"],
		["Veki", "Escorts first. Keep out of the red lanes; those are chain shots."]],
	"side_open": [["Veki", "They're off our {side}. Fire!"]],
	"escort_down": [["Donat", "One less. Who's next?"]],
	"escort_wave_2": [["Zvonko", "Round two! Two escorts, one from each side. Pick a favourite!"]],
	"main_ship": [["Mladen", "Article 4: when the escorts fall, the commander's ship engages. Zvonko, engage."],
		["Veki", "Here comes the gold one. Hook it with R and we go across. Keep out of its red strip; if its hook gets us first, we're done."]],
	"hit": [["Zvonko", "A hit, a point! Who's counting? I am!"]],
	"low": [["Veki", "She can't take much more of this!"]],
	"enemy_hit": [["Zvonko", "Ten points to the soup pot! Don't get used to it."]],
	"enemy_low": [["Mladen", "Zvonko, Article 9: the commander's ship is not to be scratched. It is being scratched!"]],
	"harpoon": [["Veki", "Red strip off their nose! That's a hook. Get out of it!"]],
	"harpoon_miss": [["Zvonko", "Missed! Reel it in, again!"]],
	"harpoon_hit": [["Zvonko", "Hooked! The soup pot is on the line!"]],
	"hook_caught": [["Veki", "Got one! Hit it while it's on the chain!"]],
	"hook_missed": [["Opto", "Missed! Get closer and wait for the reload."]],
	"hook_free": [["Veki", "It's off the chain!"]],
	"boarded": [["Davor", "The hook's in. Across the chain, all of you! Krešo's on that ship."]],
	"lost": [["Veki", "I'm cutting us loose and pulling out. We'll come back at them."]],
}
## Radio lines in the ship battle with the Purple Parrots (scripts/ship_battle/ship_battle.gd).
const PARROT_BATTLE_LINES := {
	"start": [["Luster", "Did you think Julius would let you just fly off? He still wants that face."],
		["Donat", "Give me the left guns. I'm not here for the right."],
		["Veki", "Same keys as always: Q left, E right. Give them a side."]],
	"side_open": [["Veki", "They're off our {side}. Fire!"]],
	"hit": [["Donat", "They scratched your ugly ship. Good. Now hit them back."]],
	"low": [["Veki", "She can't take much more of this!"]],
	"flee": [["Luster", "Julius will hear about this! Into the current, go, go!"]],
	"won": [["Veki", "They dived into the current. Let them run."]],
	"lost": [["Veki", "We're losing air. I'm taking her down. Now!"]],
}

var markers: Dictionary = {}
var veki: StationStaff
var kreso_sprite: Sprite2D
var lasta_sprite: Sprite2D
## The olive tree's trunk and crown over the ground picture (_watch_olive).
var olive_cover: Node2D
var bar_game: Control
var _game_layer: CanvasLayer
var _spots: Dictionary = {}
var hackers: Dictionary = {}
var _talks: Dictionary = {}
## Donat at his table, or by the Lasta once he has joined.
var donat: StationStaff
## The player, Donat and Davor once they are back from Bavarin.
var party: TravelParty
var party_donat: DonatFighter
var party_davor: RaidSoldier
## Opto travels with the party once he has joined on Skamp.
var party_opto: OptoFighter
var parrot_fight_active := false
var duel_active := false
## The Parrots fighting in the yard (Ruff's decoy is not counted).
var _parrots: Array = []
var donat_fighter: DonatFighter
var donat_duel: SmokvaBrawler
var _fight_ending := false
## The Parrot whose turn it is to attack, and how long the turn has left.
var parrot_turn: Object
var _parrot_turn_time := 0.0
## True from the yard scene before the fight until the Parrots come at the player.
var yard_standoff := false
## True while the player is in Donat's body and Donat is in the player's.
var bodies_switched := false
## Seconds until the next switch; it waits at 0 while Donat's body is down.
var switch_time := 0.0
var _switch_count := 0
var _flicker: Tween
## The walking route of the player's body while Donat drives it.
var _body_path := PackedVector2Array()
var _body_path_index := 0
var _body_repath := 0.0
## The Lasta's two decks, from the map's rect markers.
var flight_rect := Rect2()
var lower_rect := Rect2()
var deck_rect := Rect2()
var training: LastaTraining
## The Snow Turtles' boarding fight (see the header).
var board_rect := Rect2()
var kizaru_fight_active := false
var kizaru_admins: Array[KizaruAdmin] = []
## Krešo chained to the wheel on the Istrator ship's bridge, until the Admins are beaten.
var kizaru_hostage: KizaruAdmin.Hostage
var _kizaru_ending := false
## The companions Mladen's trapdoor dropped into the brig for this fight.
var kizaru_mc_below := false
## The Republic soldiers in the rooms on the way to the bridge.
var kizaru_soldiers: KizaruSoldiers
var kizaru_obstacles: KizaruObstacles
## The Istrator ship's decks ("kz_main", "kz_upper", "kz_lower") and its bridge.
var kz_rects: Dictionary = {}
var kz_bridge_rect := Rect2()
var turtle_fight_active := false
## The Turtles whose turn it is to close in (see _direct_turtles), and how long
## until the turn passes.
var turtle_turn: Array[SnowTurtle] = []
var turtle_turn_time := 0.0
var turtles: Array[SnowTurtle] = []
var _turtles_ending := false
## Each body's slide on Pumpoo's ice, by instance id.
var _ice_drift: Dictionary = {}
var drive_sprite: Sprite2D
var _drive_frames: Array[Texture2D] = []
var _drive_time := 0.0

func _ready() -> void:
	add_to_group("game_world")
	actors_root = Node2D.new()
	actors_root.name = "Actors"
	add_child(actors_root)
	tiled_loader = TiledLoader.new()
	tiled_loader.name = "TiledWorld"
	add_child(tiled_loader)
	if not tiled_loader.load_map(SMOKVA_MAP):
		push_error("Smokva map could not be loaded.")
		return
	move_child(tiled_loader, 0)
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SMOKVA_MAP))
	for layer: Dictionary in data["layers"]:
		if layer["name"] == "Markers":
			for point: Dictionary in layer["objects"]:
				markers[point["name"]] = Vector2(point["x"], point["y"])
	flight_rect = Rect2(marker("flight_rect_origin"), marker("flight_rect_end") - marker("flight_rect_origin"))
	lower_rect = Rect2(marker("lower_rect_origin"), marker("lower_rect_end") - marker("lower_rect_origin"))
	deck_rect = Rect2(marker("deck_rect_origin"), marker("deck_rect_end") - marker("deck_rect_origin"))
	board_rect = Rect2(marker("board_rect_origin"), marker("board_rect_end") - marker("board_rect_origin"))
	for deck: String in KZ_DECKS:
		kz_rects["kz_" + deck] = Rect2(marker("kz_%s_rect_origin" % deck), marker("kz_%s_rect_end" % deck) - marker("kz_%s_rect_origin" % deck))
	kz_bridge_rect = Rect2(marker("kz_bridge_rect_origin"), marker("kz_bridge_rect_end") - marker("kz_bridge_rect_origin"))
	_spawn_player(GameState.SMOKVA_ARRIVAL, "res://art/concepts/source/player.png")
	player.respawn_position = marker("respawn")
	player.respawn_location_name = "Smokva"
	for thing: Node in tiled_loader._object_root.get_children():
		if (thing.get_child(0) as Sprite2D).texture.resource_path.ends_with("tall/olive.png"):
			olive_cover = thing as Node2D
	lasta_sprite = _sprite_at("res://assets/art/otpornik/lasta.png", LASTA_AT, 1.0, LASTA_AT.y + 112.0)
	lasta_sprite.name = "Lasta"
	kreso_sprite = _sprite_at(ART + "kreso.png", marker("kreso") - Vector2(8, 22), 1.0, marker("kreso").y)
	kreso_sprite.name = "Krešo"
	var frame := _sprite_at(ART + "photo_frame.png", ROOM_RECT.position + PHOTO_FRAME_AT * 2.0, 2.0, ROOM_RECT.position.y)
	frame.name = "PhotoFrame"
	veki = StationStaff.new()
	veki.name = "Veki"
	veki.configure("smokva:veki", "Veki", "res://assets/art/iskra/npcs/veki.png", marker("veki_post"))
	actors_root.add_child(veki)
	veki.service_requested.connect(func(_id: String, _title: String) -> void: _talk_to_veki())
	_spawn_spots()
	_spawn_drive()
	training = LastaTraining.new(self)
	add_child(training)
	training.place_dummy(marker("deck_dummy"))
	training.drill_finished.connect(_on_drill_finished)
	_spawn_hackers()
	_spawn_donat()
	kizaru_soldiers = KizaruSoldiers.new(self)
	add_child(kizaru_soldiers)
	kizaru_obstacles = KizaruObstacles.new(self)
	add_child(kizaru_obstacles)
	GameState.health_changed.connect(_on_health_changed)
	_game_layer = CanvasLayer.new()
	_game_layer.name = "BarGames"
	_game_layer.layer = 1001
	add_child(_game_layer)
	apply_loaded_state()

func marker(id: String) -> Vector2:
	return Vector2(markers.get(id, GameState.SMOKVA_ARRIVAL))

## Where `at` is (the controlled body by default): "yard", "bar", "flight"
## (the Lasta's control room), "lower" (her lower deck), "deck" (her top deck)
## "board" (her top deck with the Snow Turtles' ship hooked alongside), or
## "kz_main", "kz_upper", "kz_lower" (the decks of Dvornik's Istrator ship).
func area(at: Vector2 = Vector2.INF) -> String:
	var spot := controlled_actor().global_position if at == Vector2.INF and player != null else at
	for id: String in kz_rects:
		if (kz_rects[id] as Rect2).grow(32.0).has_point(spot):
			return id
	if flight_rect.grow(32.0).has_point(spot):
		return "flight"
	if lower_rect.grow(32.0).has_point(spot):
		return "lower"
	if deck_rect.grow(32.0).has_point(spot):
		return "deck"
	if board_rect.grow(32.0).has_point(spot):
		return "board"
	if spot.y >= ROOM_RECT.position.y - 96.0 and spot.y <= ROOM_RECT.end.y + 96.0:
		return "bar"
	return "yard"

## True in Krešo's bar.
func in_room(at: Vector2 = Vector2.INF) -> bool:
	return area(at) == "bar"

## True on the Lasta or on the Istrator ship hooked to her.
func in_ship(at: Vector2 = Vector2.INF) -> bool:
	return area(at) in ["flight", "lower", "deck", "board"] or in_kizaru(at)

func in_kizaru(at: Vector2 = Vector2.INF) -> bool:
	return area(at).begins_with("kz_")

func on_kizaru_bridge(at: Vector2 = Vector2.INF) -> bool:
	var spot := controlled_actor().global_position if at == Vector2.INF and player != null else at
	return kz_bridge_rect.has_point(spot)

func _area_rect() -> Rect2:
	match area():
		"bar": return ROOM_RECT
		"flight": return flight_rect
		"lower": return lower_rect
		"deck": return deck_rect
		"board": return board_rect
	if in_kizaru():
		return kz_rects[area()]
	return OUTSIDE_RECT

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
	match area():
		"bar": return "SMOKVA · THE BAR"
		"flight": return "LASTA · CONTROL ROOM, IN FLIGHT" if in_flight() else "SMOKVA · THE LASTA, CONTROL ROOM"
		"lower": return "LASTA · LOWER DECK, IN FLIGHT" if in_flight() else "SMOKVA · THE LASTA, LOWER DECK"
		"deck": return "LASTA · TOP DECK, IN FLIGHT" if in_flight() else "SMOKVA · THE LASTA, TOP DECK"
		"board": return "LASTA · TOP DECK, HOOKED TO THE SNOW TURTLES"
		"kz_main": return "ISTRATOR SHIP · THE BRIDGE" if on_kizaru_bridge() else "ISTRATOR SHIP · MAIN DECK"
		"kz_upper": return "ISTRATOR SHIP · UPPER DECK"
		"kz_lower": return "ISTRATOR SHIP · LOWER DECK"
	return "SMOKVA · THE YARD"

func story_status_text() -> String:
	if has_flag("dvornik_beaten") and not in_flight():
		if dvornik_duel_active:
			return "Dvornik is beaten."
		if has_flag("davor_armored"):
			return "Smokva is free, and Davor wears Dvornik's Elite Armor. Veki on the pad flies the party to Ambar, where Julius lives."
		return "Smokva is free, and Dvornik's Elite Armor is yours."
	if dvornik_duel_active and is_instance_valid(dvornik):
		return "Duel with Dvornik (%d/%d). Red rings, a gold line and dotted lines show what comes; beer and mud make him stop to wipe his armor. Each time his armor cracks he learns a new trick." % [dvornik.health, dvornik.max_health]
	if dvornik_waiting():
		return "Dvornik waits in Krešo's yard. Cross the bridge; you fight him alone. The others watch from the Lasta."
	if kizaru_fight_active:
		var up := kizaru_admins.filter(func(admin: Variant) -> bool: return is_instance_valid(admin) and not admin.sitting).map(func(admin: KizaruAdmin) -> String: return admin.kind().capitalize())
		return "Fight %s on the bridge.%s Mind Krešo at the wheel. You are in %s." % [" and ".join(up), " You fell into the brig; Donat, Davor and Opto fight on (2, 3 and 4 switch between them)." if kizaru_mc_below else "", party.controlled_name() if party != null else "your own body"]
	if turtle_fight_active:
		var standing := turtles.filter(func(turtle: Variant) -> bool: return is_instance_valid(turtle) and not turtle.sitting).size()
		return "Fight the Snow Turtles on the two roofs (%d still standing). You are in %s." % [standing, party.controlled_name() if party != null else "your own body"]
	if yard_standoff:
		return "You are in Donat's body."
	if parrot_fight_active:
		return "Fight the Purple Parrots (%d left). You are in %s." % [_parrots.size(), "Donat's body" if bodies_switched else "your own body"]
	if duel_active:
		return "Duel with Donat: bring him down to half of his health."
	if training != null and training.running():
		return training.status_text()
	if in_flight():
		return _flight_status()
	if back_from_bavarin() and not has_flag("kizaru_news"):
		return "Back on Smokva. Krešo waves you over to the bar: he has news."
	if back_from_bavarin():
		if is_instance_valid(party_opto):
			return "Back on Smokva with Davor and Opto. Veki can fly you to Skamp. 1-4: your body, Donat's, Davor's, Opto's. Q, R, T: the others follow, hold or attack. You are in %s." % (party.controlled_name() if party != null else "your own body")
		return "Back on Smokva with Davor. Veki can fly you to Skamp. 1, 2, 3: your body, Donat's, Davor's. Q, R, T: the others follow, hold or attack. You are in %s." % (party.controlled_name() if party != null else "your own body")
	if has_flag("ship_battle_won"):
		return "The Parrots got away into the current. Talk to Veki to fly to Bavarin."
	if has_flag("donat_joined"):
		return "Donat has joined you. The Republic ship went to Bavarin. Talk to Veki to take off."
	if has_flag("parrots_beaten"):
		return "Donat wants a duel. Talk to him at his table."
	if has_flag("asked_ship"):
		return "Ask Donat, at the second table in the bar, about the Republic ship."
	return "Krešo's bar. Darts and table soccer are inside." if not in_room() else "Talk to Krešo at the bar, or play darts or table soccer."

## True once Davor has been freed on Bavarin; the Lasta then brings everyone back here.
func back_from_bavarin() -> bool:
	return GameState.defeated_persistent_enemies.has(BavarinWorld.FLAG_PREFIX + "davor_freed")

## True on a flight to Smokva, before Veki lands.
func in_flight() -> bool:
	return flight() != ""

## The flight the Lasta is on: "bavarin" on the way back from Bavarin ("back_seen"
## counts as landed, for saves made before that flight was in the game),
## "skamp" on the way from Skamp after Opto's goodbye, "" on the pad.
func flight() -> String:
	if back_from_bavarin() and not has_flag("flight_done") and not has_flag("back_seen"):
		return "bavarin"
	if back_from_bavarin() and GameState.defeated_persistent_enemies.has(SkampWorld.FLAG_PREFIX + "farewell") and not skamp_flight_flag("done"):
		return "skamp"
	return ""

func skamp_flight_flag(id: String) -> bool:
	return GameState.defeated_persistent_enemies.has(SKAMP_FLIGHT_PREFIX + id)

func set_skamp_flight_flag(id: String) -> void:
	if not skamp_flight_flag(id):
		GameState.defeated_persistent_enemies.append(SKAMP_FLIGHT_PREFIX + id)
		GameState.military_changed.emit()

## Every drill of the flight from Skamp, all teachers together.
func skamp_flight_drills() -> Array:
	var all := []
	for teacher: String in SKAMP_FLIGHT_DRILLS:
		all.append_array(SKAMP_FLIGHT_DRILLS[teacher])
	return all

## The story flag that records drill `id` as done.
func drill_flag(id: String) -> String:
	if id in skamp_flight_drills():
		return SKAMP_FLIGHT_PREFIX + id + "_done"
	return FLAG_PREFIX + id + "_drill_done"

func drill_done(id: String) -> bool:
	return GameState.defeated_persistent_enemies.has(drill_flag(id))

## Who runs drill `id`: "donat" or "davor".
func teacher_of(id: String) -> String:
	for teacher: String in SKAMP_FLIGHT_DRILLS:
		if id in SKAMP_FLIGHT_DRILLS[teacher]:
			return teacher
	return "donat" if id in DONAT_DRILLS else "davor"

func has_flag(id: String) -> bool:
	return GameState.defeated_persistent_enemies.has(FLAG_PREFIX + id)

func set_flag(id: String) -> void:
	if not has_flag(id):
		GameState.defeated_persistent_enemies.append(FLAG_PREFIX + id)
		GameState.military_changed.emit()

## True when the player killed Roko, the Red Pelicans' hacker, on Iskra.
func killed_roko() -> bool:
	for flag in ["pelican_cleared", "hacker_killed"]:
		if GameState.defeated_persistent_enemies.has("iskra_investigation_" + flag):
			return true
	return false

func _safe_loaded_position(saved: Vector2) -> Vector2:
	if saved.is_finite() and tiled_loader.is_walkable_position(saved):
		return saved
	return marker("arrival")

func capture_player_position() -> void:
	# Saved with the MC in the brig during the bridge fight, a load puts him back on the bridge.
	GameState.remember_player_position(marker("kz_main_bridge_mc") if kizaru_mc_below else player.global_position)

func apply_loaded_state() -> void:
	close_bar_game()
	close_ship_battle()
	_end_fights()
	_end_turtle_fight()
	_end_kizaru_fight()
	_end_dvornik_duel()
	_sync_story()
	_sync_kizaru_doors()
	_sync_kizaru_fog()
	_sync_kizaru_hostage()
	kizaru_soldiers.reset()
	kizaru_obstacles.reset()
	if training != null:
		training.stop()
	player.global_position = _safe_loaded_position(GameState.player_position)
	if in_flight() and not in_ship(player.global_position):
		player.global_position = marker("flight_entry")
	GameState.player_position = player.global_position
	_sync_party()
	# A load (or the arrival after a flight) brings the companions' saved wounds.
	_apply_party_health()
	_sync_veki()
	_sync_landing()
	refresh_camera()
	if (flight() == "bavarin" and not has_flag("flight_seen")) or (flight() == "skamp" and not skamp_flight_flag("seen")):
		call_deferred("_flight_intro")
	elif turtles_boarding():
		# A load during the boarding starts the roof fight again.
		call_deferred("start_turtle_fight")
	elif dvornik_waiting() and has_flag("dvornik_met"):
		# A load during the duel starts it again.
		call_deferred("start_dvornik_duel")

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

# ---------- places ----------

## Invisible places to interact with outside and in the bar.
class BarSpot extends Node2D:
	signal used(id: String)
	var spot_id := ""
	var text := ""

	func _ready() -> void:
		add_to_group("interactable")

	func get_interaction_text() -> String:
		return text

	func interact(_actor: Node) -> void:
		used.emit(spot_id)

const SPOTS := {
	"lasta": "Look at the Lasta",
	"lasta_ramp": "Go up the ramp into the Lasta",
	"flight_airlock": "Go out through the airlock",
	"flight_stairs": "Go down to the lower deck",
	"lower_stairs": "Go up to the control room",
	"flight_ladder": "Climb up to the top deck",
	"deck_hatch": "Climb down to the control room",
	"deck_ladder": "Climb down the outside ladder",
	"deck_mast": "Look at the mast",
	"flight_drive": "Look at the drive",
	"flight_table": "Look at the chart table",
	"flight_posters": "Look at the posters",
	"lower_bunk": "Lie down on a bunk",
	"lower_store": "Look at the stores",
	"lower_locker": "Open the lockers",
	"dock_sign": "Read the sign",
	"olive": "Look at the olive tree",
	"swing": "Sit on the swing",
	"fig": "Look at the fig tree",
	"lounge": "Look at the lounge",
	"bar_door": "Go into the bar",
	"room_door": "Go out to the yard",
	"bar": "Talk to Krešo",
	"couch": "Sit on the couch",
	"jukebox": "Look at the jukebox",
	"darts": "Play darts",
	"table_soccer": "Play table soccer",
	"wc_door": "Look at the door",
	"photo": "Look at the photo",
}

func _spawn_spots() -> void:
	var all := SPOTS.duplicate()
	all.merge(KZ_SPOTS)
	for link: String in KZ_LINKS:
		for deck: String in [KZ_LINKS[link][1], KZ_LINKS[link][2]]:
			all["kz_%s_%s" % [deck, link]] = _kz_link_text(link, deck)
	for id: String in all:
		var spot := BarSpot.new()
		spot.name = "Spot_" + id
		spot.spot_id = id
		spot.text = all[id]
		spot.global_position = marker(id)
		actors_root.add_child(spot)
		spot.used.connect(_on_spot)
		_spots[id] = spot

func move_player(to: Vector2) -> void:
	if party != null:
		party.move_all(to)
	else:
		player.global_position = to
	player.velocity = Vector2.ZERO
	GameState.remember_player_position(to)
	refresh_camera()
	var ui := _ui()
	if ui != null:
		ui.refresh_location()

func _on_spot(id: String) -> void:
	match id:
		"lasta":
			if dvornik_waiting():
				_tell("", "Dvornik's Istrator ship sits on the pad, smoking. The Lasta hangs in the air above it; Donat waves you on towards the yard.")
			else:
				_tell("", "The Lasta stands on the pad with her ramp down. Veki is beside her.")
		"lasta_ramp":
			if dvornik_waiting():
				_tell("", "The Lasta's ramp hangs far out of reach. Veki won't land until Dvornik is dealt with.")
			else:
				board_lasta()
		"flight_airlock":
			if in_flight():
				# The Sea of Propuh has air to breathe, and nobody falls off a ship in flight.
				_tell("", "You step out of the airlock into the open. The wind of the dust current smells of rust and figs. You climb the outside ladder to the top deck.")
				move_player(marker("deck_entry"))
			else:
				move_player(_walkable(marker("lasta_ramp") + Vector2(0, 16)))
		"flight_stairs": move_player(marker("lower_entry"))
		"lower_stairs": move_player(_walkable(marker("flight_stairs") + Vector2(0, -16)))
		"flight_ladder": move_player(marker("deck_entry"))
		"deck_hatch": move_player(_walkable(marker("flight_ladder") + Vector2(0, 16)))
		"deck_ladder":
			if in_flight():
				_tell("", "You climb down the outside ladder and in through the airlock.")
				move_player(_walkable(marker("flight_airlock") + Vector2(0, -16)))
			else:
				move_player(_walkable(marker("lasta_ramp") + Vector2(0, 16)))
		"deck_mast": _tell("", "A beacon and a bundle of antenna wire on an iron mast. The red light blinks slowly." if in_flight() else "A beacon and a bundle of antenna wire on an iron mast. The red light is off while she stands on the pad.")
		"flight_drive": _tell("", "Four square cylinders pump on their bed of flagstones. Under them, behind the brass window, the star drive glows." if in_flight() else "The drive sleeps behind its brass window, still warm.")
		"flight_table": _tell("", "Veki's charts of the Sea of Propuh, pinned under a mug. Smokva is circled twice, Bavarin crossed out hard.")
		"flight_posters": _tell("", "Old posters on the wood panels: a dust-race, a fish market, a band nobody aboard has heard of.")
		"lower_bunk":
			_tell("", "You lie down on a narrow bunk. The drive hums through the hull.")
		"lower_locker": _open_lockers()
		"lower_store": _tell("", "Crates of dried figs, water, rope and spare filters, strapped down against the jumps.")
		"dock_sign": _tell("", "SMOKVA, painted in gold on an old plank. Under it, smaller: \"Landing free. Drinks are not.\"")
		"olive": _tell("", "An old olive tree in a round bed, its trunk twisted like rope. A lamp in the grass lights it from below.")
		"swing":
			_tell("", "You sit on the swing under its green canopy and rock for a while. The flags flutter over the yard.")
		"fig": _tell("", "A young fig tree in the lawn. The bar is named after it, or it was planted for the name. Nobody remembers which.")
		"lounge": _tell("", "Barrel tables on artificial grass under a dark awning. Purple and cyan lamps shine up into the trees.")
		"bar_door": move_player(marker("room_entry"))
		"room_door": move_player(marker("bar_door"))
		"bar":
			if dvornik_waiting():
				_tell("", "Nobody is behind the counter. Krešo is up on the Lasta, watching the yard.")
			else:
				_talk_to_kreso()
		"couch":
			_tell("", "You sink into the couch under the TV. A match from some other planet is on, with the sound off.")
		"jukebox": _tell("", "The jukebox glows pink. Most of the buttons are worn blank. The one that still works plays the same old song.")
		"darts": open_darts()
		"table_soccer": open_table_soccer()
		"wc_door": _tell("", "WC. Someone has written \"The Republic sits here too\" on the door in chalk.")
		"photo": look_at_photo()
		_:
			if id.begins_with("kz_"):
				_on_kizaru_spot(id)

# ---------- people ----------

## The Lasta's lockers on the lower deck (GameState.lasta_storage).
func _open_lockers() -> void:
	if _ui() != null:
		_ui().open_lasta_storage()

func _ui() -> GameUI:
	return get_tree().get_first_node_in_group("game_ui") as GameUI

func _line(speaker: String, text: String) -> Dictionary:
	var focus: Node2D = veki if speaker == "Veki" else null
	if speaker == "Davor" and is_instance_valid(party_davor):
		focus = party_davor
	if speaker == "Donat":
		focus = player if bodies_switched else _donat_body()
	for id: String in hackers:
		if HACKERS[id]["name"] == speaker:
			focus = hackers[id]
	return {"speaker": speaker, "text": text, "focus": focus}

## Whichever Donat is in the world now: the fighter, the duellist or the one who talks.
func _donat_body() -> Node2D:
	if is_instance_valid(donat_fighter):
		return donat_fighter
	if is_instance_valid(donat_duel):
		return donat_duel
	if is_instance_valid(party_donat):
		return party_donat
	return donat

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

## The next line in turn for `who`, counting talks since the world loaded.
func next_line(who: String, lines: Array) -> String:
	var count: int = _talks.get(who, 0)
	_talks[who] = count + 1
	return String(lines[count % lines.size()])

func _talk_to_kreso() -> void:
	var choices := [
		_choice("Play darts", open_darts),
		_choice("Play table soccer", open_table_soccer),
		_choice("Buy a drink", drinks_menu),
		_choice("Order food", food_menu),
	]
	if not has_flag("donat_joined"):
		choices.append(_choice("Ask about a Republic ship", ask_about_ship))
	if has_flag("photo_seen"):
		choices.append(_choice("Ask about the photo", ask_about_photo))
	choices.append(_choice("Not now", Callable()))
	if back_from_bavarin() and not in_flight() and not has_flag("kizaru_news"):
		kizaru_news(choices)
		return
	if not has_flag("kreso_eyes"):
		# The first time, Krešo notices the Brine's eyes. Years ago a young
		# Brine drank here with Davor, and Krešo won't say more about it.
		set_flag("kreso_eyes")
		_scene(KRESO_EYES_LINES.map(func(line: Array) -> Dictionary: return _line(line[0], line[1])), Callable(), choices)
		return
	_tell("Krešo", next_line("kreso", KRESO_LINES), choices)

## Back from Bavarin, Krešo shows the player the Republic's wanted poster: the
## Istrator Dvornik, one of the three best the Republic has, in Elite Armor and
## with its best weapons, is coming for the one who beat Martin.
func kizaru_news(choices: Array = []) -> void:
	set_flag("kizaru_news")
	_scene([
		_line("Krešo", "You. Here. Quiet. Don't look at the window, they can read lips. I read that somewhere."),
		_line("", "Krešo slaps three folded posters on the counter, each under the navy and gold seal of the Republic. The first is a drawing of your face, not a kind one."),
		_line("", "WANTED BY THE REPUBLIC, for the raid on Bavarin and the attack on Admin Martin. Bring alive. Reward: 10,000 gold. Signed: Dvornik, Istrator of the Republic."),
		_line("", "The second is Donat, red hair and all. WANTED: the hacker who helped him. Reward: 8,000 gold."),
		_line("", "The third is Davor. WANTED: Davor, the old soldier. Reward: 20,000 gold."),
		_line("Krešo", "A trader brought them this morning. Fifty of each, all over the Sea. Very big rewards. I am not tempted. Very much."),
		_line("Donat", "Eight thousand? I'm worth less than the new kid?"),
		_line("Donat", "And twenty for HIM? He's old! What did you do, old man?"),
		_line("Davor", "Twenty. Hah. It used to be forty."),
		_line("Donat", "...What?"),
		_line("Davor", "(He laughs and doesn't explain.)"),
		_line("Donat", "Dvornik. Of course. Martin cries, and the Republic sends an Istrator."),
		_line("Krešo", "The Istrators are the three best the Republic has. Elite Armor. Weapons nobody else gets. They don't send them for pickpockets."),
		_line("Krešo", "The last place an Istrator visited, they had to rename. There was nothing left to call it."),
		_line("Davor", "Dvornik. I know the name."),
		_line("Donat", "And?"),
		_line("Davor", "And nothing. Not here."),
		_line("Krešo", "Not here is right. Drink something, pay for it, and if anyone asks, I never saw you. That costs extra, by the way."),
	] + DAVOR_STORY_LINES.map(func(line: Array) -> Dictionary: return _line(line[0], line[1])), func() -> void: _refresh_status(), choices)

## After the posters Davor explains the forty thousand. What he tells is all he
## knows: the Velvet Pups' attack on the capital, Block destroyed, the Creator
## (not seen for a hundred years, since before Karlo founded the Republic on
## Block) coming out of the shadows to stop
## it, his apprentice killing the Creator and losing his body, the grave on R-7,
## and how he earned the bounty after refusing the New Republic. The apprentice
## is the Voice from R-7, but nobody names him.
const DAVOR_STORY_LINES := [
	["Donat", "Forty thousand. You owe us a story, old man."],
	["Davor", "(He sighs and sits down.) Fine. Krešo, three beers. On my tab."],
	["Krešo", "Your tab is older than him. (He points at Donat.)"],
	["Davor", "Before the split there was one Republic. Its heart was Block, the Command Block on Blockovia. All of the Republic's power came from it."],
	["Davor", "I was an Admin then. The best of them, they said."],
	["Davor", "Then came the Velvet Pups. A hacker organisation. Terrorists. They hit the capital itself, and in that fight Block was destroyed. That much you can read in any library."],
	["Donat", "And the part you can't?"],
	["Davor", "Every child knows Karlo founded the Republic. He found Block, and the years are counted from that day."],
	["Davor", "Older stories told of a Creator, from before the Republic. Nobody had seen him in a hundred years. We thought he was dead, or just a story."],
	["Davor", "Then, in the middle of that fight, he walked out. Alive."],
	["Davor", "He'd been ruling all along, from the shadows. None of us knew. Not even the Admins."],
	["Davor", "He'd seen his Republic burning, and came to stop it himself."],
	["Davor", "Some would say he kept the Republic standing. Others, that he played god with it. I only saw him that once. I don't know which is true."],
	["Davor", "My apprentice stood against him. A Brine. (He looks at your eyes.) Like you."],
	["Davor", "The Creator died. My apprentice lost his body."],
	["Davor", "I buried him on a rock nobody remembers. R-7."],
	["", "(You think of the voice in the cave.)"],
	["Davor", "After that I didn't want to be an Admin anymore. I left and wandered. I thought the Republic would govern itself."],
	["Donat", "So how does a wanderer get to forty thousand?"],
	["Davor", "The New Republic wanted me back. I said no. Then a few Admins went to burn a planet that wouldn't join them. I stopped them."],
	["Davor", "That's where the forty came from. It's dropped since. Age, I suppose."],
	["Donat", "And the Creator, who was he really?"],
	["Davor", "That's all I know."],
	["", "(Donat glances at the photo on the wall. \"D. and the kid.\")"],
]

## The faded photo between the TV and the back door: Davor at about 40 and the
## Voice at about 20, before the fall of the Capital, so before he became a Brine:
## his eyes are still ordinary grey. Nobody names him.
func look_at_photo() -> void:
	set_flag("photo_seen")
	var lines := [
		_photo_line("", "A faded photo in a wooden frame. Two men drinking at this counter, years ago."),
		_photo_line("", "One of them is Davor, his beard still brown. The other is a young man, hardly more than a boy, grinning like he just won something."),
		_photo_line("", "Behind the counter, a younger Krešo is wiping a glass."),
		_line("", "On the back, in Krešo's handwriting: \"SMOKVA. D. and the kid. Their tab is still open!! – K.\""),
	]
	if has_flag("donat_joined"):
		lines.append(_line("Donat", "(Looking over your shoulder.) That one with the cap has my eyes. ...Weird. Whatever."))
	_scene(lines)

func _photo_line(speaker: String, text: String) -> Dictionary:
	var line := _line(speaker, text)
	line["picture"] = PHOTO
	return line

func ask_about_photo() -> void:
	_scene([
		_line("Krešo", "What photo? There's no photo there. There's never been a photo."),
		_line("Krešo", "(He wipes the same glass for a long time.) ...They never paid, you know. Either of them."),
	])

## Krešo makes a joke of it, then sends the player to Donat.
func ask_about_ship() -> void:
	if has_flag("asked_ship"):
		_scene([
			_line("Krešo", "Ask the red-haired one, I told you. Do I look like a map? Maps are cheaper than me."),
			_line("Donat", "(Donat, at the second table, doesn't look up.)"),
		])
		return
	set_flag("asked_ship")
	_scene([
		_line("You", "Has a Republic ship come past here? Navy hull, a gold stripe."),
		_line("Krešo", "Right, I know of a Republic ship. Who do you think I am? Ahaaa. Like I know everything."),
		_line("Krešo", "(He looks left, then right, then at the fridge.) I know nothing. Knowing things is how they get you."),
		_line("Krešo", "You can ask that guy. Red hair, second table. He ran into them not long ago. Good luck getting a word out of him; he bites."),
		_line("Donat", "(At the second table, a young hacker in an orange hoodie is eating chips and glaring at nobody.)"),
	], func() -> void: GameState.notify("Ask Donat about the Republic ship."))

func drinks_menu() -> void:
	var choices := []
	for id: String in DRINKS:
		choices.append(_choice("%s (%d gold)" % [DRINKS[id]["name"], DRINKS[id]["price"]], buy_drink.bind(id)))
	choices.append(_choice("Nothing", Callable()))
	_tell("Krešo", "Beer, Pelinkovac or Cedevita. Prices are on the board. The board is in my head.", choices)

## A drink restores a little health. Krešo takes the money first.
func buy_drink(id: String) -> bool:
	var drink: Dictionary = DRINKS[id]
	if not GameState.spend_gold(int(drink["price"])):
		_tell("Krešo", "No gold, no %s. I'm not a charity, I'm a bar. Charities don't have darts." % drink["name"])
		return false
	GameState.health = mini(GameState.max_health, GameState.health + int(drink["health"]))
	GameState.health_changed.emit(GameState.health, GameState.max_health)
	_tell("Krešo", String(drink["line"]))
	return true

## Krešo's kitchen. After each purchase he says his line and offers the menu
## again, so several meals can be bought in a row; "Nothing" ends it.
func food_menu(said: String = "Kitchen's open. Toast, burek or ćevapi, wrapped to take away. Eat it when it hurts.") -> void:
	var choices := []
	for id: String in FOOD_LINES:
		var item := GameData.item(id)
		choices.append(_choice("%s (%d gold, heals %d)" % [item["name"], item["buy"], item["heal"]], buy_food.bind(id)))
	choices.append(_choice("Nothing", Callable()))
	_tell("Krešo", said, choices)

## Krešo takes the money first, then the food goes into the pack.
func buy_food(id: String) -> bool:
	var item := GameData.item(id)
	if not GameState.spend_gold(int(item["buy"])):
		food_menu("No gold, no %s. I can let you smell it. Smelling is free. Today." % item["name"])
		return false
	GameState.add_item(id)
	food_menu("%s %d gold. Anything else?" % [String(FOOD_LINES[id]), int(item["buy"])])
	return true

func _spawn_hackers() -> void:
	for id: String in HACKERS:
		if PARROTS.has(id) and has_flag("parrots_beaten"):
			continue
		var hacker := SmokvaHacker.new()
		hacker.name = "Hacker_" + id
		var stops := []
		for stop: Array in ROUTINES[id]:
			stops.append({"at": place(String(stop[0])), "wait": float(stop[1])})
		var art := ART + (String(PARROTS[id]["art"]) if PARROTS.has(id) else "hackers/%s.png" % id)
		hacker.configure(id, HACKERS[id]["name"], art, stops[0]["at"])
		actors_root.add_child(hacker)
		# Everyone starts at their first stop, part of the way through the stay.
		hacker.start_route(self, stops, float(stops[0]["wait"]) * randf_range(0.2, 1.0))
		hacker.service_requested.connect(func(hacker_id: String, _title: String) -> void: talk_to_hacker(hacker_id))
		hackers[id] = hacker

## A place from PLACES in map pixels.
func place(id: String) -> Vector2:
	var entry: Array = PLACES[id]
	var origin := ROOM_RECT.position if entry[0] == "room" else Vector2.ZERO
	return origin + Vector2(entry[1]) * 2.0

## The regular who sells arrows from his coat (game_ui "smokva_arms").
const ARMS_DEALER := "cap_stack"
## The regular who repairs the Lasta and sells the faster loaders, out in the lounge; Fivecap
## sells the stronger TNT (GameData.LASTA_YARDS).
const WELDER := "cable_durag"

func talk_to_hacker(id: String) -> void:
	var hacker: Dictionary = HACKERS[id]
	var choices := []
	if id == ARMS_DEALER:
		choices = [_choice("Show me the arrows", func() -> void:
			var ui := _ui()
			if ui != null:
				ui.open_service("smokva_arms", "Fivecap's Coat")), _choice("Never mind", func() -> void: pass)]
		if lasta_in_reach():
			choices.insert(1, _choice("Anything stronger, for the ship?", _open_yard.bind("smokva_fivecap")))
	elif id == WELDER and lasta_in_reach():
		choices = [_choice("Can Ekran work on the Lasta?", _open_yard.bind("smokva_plug")), _choice("Never mind", func() -> void: pass)]
	_tell(String(hacker["name"]), next_line(id, hacker["lines"]), choices)

## True while the Lasta stands on the pad.
func lasta_in_reach() -> bool:
	return GameState.owns_lasta() and not in_flight() and not dvornik_waiting()

func _open_yard(yard_id: String) -> void:
	var ui := _ui()
	if ui != null:
		ui.open_service("shipyard_" + yard_id, String(GameData.LASTA_YARDS[yard_id]["title"]))

## Before Donat joins, the Lasta goes nowhere from Smokva; Otpornik is behind
## the party now. With Donat aboard, Veki takes off, and the Purple Parrots'
## ship is waiting (start_ship_battle). After the battle the Lasta is back on
## the pad for repairs, and Veki flies the party on to Bavarin (BavarinWorld).
func _talk_to_veki() -> void:
	if in_flight():
		_talk_to_veki_in_flight()
	elif has_flag("davor_armored"):
		_tell("Veki", "My pad, my ship, no Istrators. The Turtles say Julius sits in Pajser, on Ambar, in a palace the size of a planet. I can land on the meadow west of the town. Shall we?", [
			_choice("Fly to Ambar", func() -> void: story_travel_requested.emit("ambar")),
			_choice("Not yet", Callable()),
		])
	elif has_flag("dvornik_beaten"):
		_tell("Veki", "My pad, my ship, no Istrators. Give Davor his gold first, then we'll talk about where we go.")
	elif back_from_bavarin():
		var offer := [
			_choice("Fly to Skamp", func() -> void: story_travel_requested.emit("skamp")),
			_choice("Not yet", Callable()),
		]
		var veki_line := _line("Veki", "She's patched enough for a short hop. Skamp is on the western edge of the Sea: fishermen, nobody's flag, and a meadow I can land on. Shall we?")
		if has_flag("kiwi_warning") or GameState.defeated_persistent_enemies.has(SkampWorld.FLAG_PREFIX + "invited"):
			_scene([veki_line], Callable(), offer)
			return
		# The first time Veki offers Skamp, Krešo warns them about the Kiwis.
		set_flag("kiwi_warning")
		_scene([
			veki_line,
			_line("", "Krešo leans out of the bar door and shouts across the pad."),
			_line("Krešo", "Skamp? Hey! A trader in here this morning saw the Bordeu Kiwis heading that way."),
			_line("Krešo", "Kiwis. Hackers. They take everything that isn't nailed down. And then the nails."),
			_line("Davor", "Then the fishermen there could use some company."),
			_line("Krešo", "Bring me back a langoustine. And my nails."),
		], Callable(), offer)
	elif has_flag("ship_battle_won"):
		_tell("Veki", "The hull is patched, more or less. I'll set her down in a canyon south of Martin's base, where nobody looks. Bavarin?", [
			_choice("Fly to Bavarin", func() -> void: story_travel_requested.emit("bavarin")),
			_choice("Not yet", Callable()),
		])
	elif has_flag("donat_joined"):
		_tell("Veki", "Bavarin. A Republic base. I would rather fly into a sun, but a sun has never taken Davor. Shall we go?", [
			_choice("Take off", start_ship_battle),
			_choice("Not yet", Callable()),
		])
	else:
		_tell("Veki", "The drive is warm. Otpornik is behind us now; the Republic will be watching that port.")
		GameState.notify("The rest of the Sea of Propuh is not in the game yet.")

# ---------- the ship battle with the Purple Parrots ----------

## The Lasta lifts off, and the Parrots' ship comes out of the dust current.
func start_ship_battle() -> void:
	if ship_battle_open():
		return
	_scene([
		_line("", "The Lasta lifts off the pad. Smokva's fig tree shrinks to a dot."),
		_line("Veki", "Company. A purple ship, coming out of the current. Is that a beak on the nose?"),
		_line("Donat", "Purple Parrots. Of course it is. They never learn."),
	], open_parrot_battle)

func open_parrot_battle() -> ShipBattle:
	return open_ship_battle("parrot_ship", PARROT_BATTLE_LINES, ["You", "Veki", "Donat"], _ship_battle_finished)

func _ship_battle_finished(result: String) -> void:
	if result == "won":
		set_flag("ship_battle_won")
		_scene([
			_line("Luster", "(On the radio, crackling.) Julius will hear about this. Julius hears about everything."),
			_line("Veki", "They're gone into the current. And our hull has more holes than Krešo's excuses."),
			_line("Veki", "I'm taking her back down to Smokva to patch her. Then Bavarin."),
			_line("Donat", "Fine. Not because I'm scared of them. Because your ship is ugly AND broken."),
		])
	else:
		_scene([
			_line("Veki", "We're down. Back on Smokva's pad, and still breathing. That's the good news."),
			_line("Donat", "Turn a SIDE to them. The nose has no guns. Even I know that, and I don't even like ships."),
			_line("Veki", "Talk to me when you want another go."),
		])

# ---------- the Snow Turtles' boarding ----------

## True after the Turtles' hook caught the Lasta and before the roof fight is won.
func turtles_boarding() -> bool:
	return flight() == "skamp" and skamp_flight_flag("turtles_hooked") and not skamp_flight_flag("turtles_done")

## Instead of Smokva, the scope shows the Snow Turtles' ship.
func turtles_spotted() -> void:
	if ship_battle_open() or turtle_fight_active:
		return
	if skamp_flight_flag("turtles_hooked"):
		start_turtle_fight()
		return
	training.stop()
	_scene([
		_line("Veki", "Smokva's on the scope. And something else. Something round and white, coming up on our right."),
		_line("Donat", "That's a shell. A big shell with a launcher on its back."),
		_line("Davor", "Everyone to the guns. Whatever it is, it's not here to sell us figs."),
	], open_turtle_battle)

## Dvornik's ship lifts off the pad to meet the Lasta.
func kizaru_spotted() -> void:
	if ship_battle_open():
		return
	training.stop()
	if not skamp_flight_flag("hook"):
		# A save from before the hook existed: the Turtles fitted it anyway.
		set_skamp_flight_flag("hook")
	_scene([
		_line("Veki", "Smokva's on the scope. And that ship on the pad isn't staying on the pad."),
		_line("", "Below, by Krešo's bar, a long navy and gold ship lifts off and turns its nose up towards you. It is twice the Lasta's length, and its gold catches the sun."),
		_line("Donat", "That's not a ship. That's a crossbow somebody gave an engine."),
		_line("Opto", "There's nobody in gold on the bridge. He's still standing on the pad."),
		_line("Davor", "He's sending his ship to do it for him. Everyone to the guns."),
	], open_kizaru_battle)

func open_kizaru_battle() -> ShipBattle:
	return open_ship_battle("kizaru_ship", KIZARU_BATTLE_LINES, ["You", "Veki", "Donat", "Davor", "Opto"], _kizaru_battle_finished)

## Boarded, the party goes across the chain onto the Istrator ship; lost, Veki
## pulls out and the battle can be tried again by talking to her.
func _kizaru_battle_finished(result: String) -> void:
	if result != "boarded":
		_scene([
			_line("Veki", "(Breathing hard.) We're out of his range. She'll hold. Tell me when you want another go at him, or if you'd rather go back to Skamp and patch her up first."),
		])
		return
	set_skamp_flight_flag("kizaru_ship_beaten")
	_refresh_status()
	_scene([
		_line("", "The chain pulls tight. The Istrator ship hangs off the Lasta's side, its engines straining against the hook."),
		_line("Zvonko", "(On the radio.) A hook! Oh, that's dirty. Two points off for style."),
		_line("Mladen", "There is nothing in the regulations about hooks. Nothing. I've checked twice."),
		_line("Krešo", "(Somewhere behind them, faintly.) Is that the Lasta? Tell her I'm not paying for the scratches!"),
		_line("Davor", "Krešo's alive. Across the chain, and mind the gold. It's slippery."),
	], cross_to_kizaru)

# ---------- inside the Istrator ship ----------

## The ship's decks on the map (tools/kizaru_interior_map.py), top to bottom.
const KZ_DECKS := ["main", "upper", "lower"]
const KZ_DECK_ORDER := {"upper": 0, "main": 1, "lower": 2}
## The ways between decks: id -> [kind, deck, deck]. Each end has a marker
## "kz_<deck>_<id>" at the same place on its deck. The laundry chute only goes down.
const KZ_LINKS := {
	"C1": ["spiral stair", "main", "upper"],
	"C2": ["stairs", "main", "upper"],
	"C3": ["stairs", "main", "lower"],
	"C4": ["laundry chute", "main", "lower"],
	"C5": ["ladder", "main", "upper"],
	"C6": ["ladder", "main", "lower"],
}
## Things to look at and use on the Istrator ship, by marker.
const KZ_SPOTS := {
	"kz_main_hole": "Climb back up the chain to the Lasta",
	"kz_main_boot_sign": "Read the sign",
	"kz_main_cupboard": "Open the cupboard",
	"kz_main_gallery": "Look at the portraits",
	"kz_main_mirrors": "Look in the mirrors",
	"kz_main_bath": "Look at the bath",
	"kz_main_laundry": "Look at the laundry",
	"kz_main_armoury": "Look at the glass case",
	"kz_main_trophies": "Look at the trophies",
	"kz_main_shortcut": "Unbolt the door to the gallery",
	"kz_main_shortcut_gallery": "Try the door",
	"kz_main_desk": "Look at the desk",
	"kz_main_servants": "Look at the servants' table",
	"kz_upper_tea": "Look at the piano",
	"kz_upper_bedroom": "Look at the bed",
	"kz_upper_microphone": "Look at the microphone",
	"kz_upper_scoreboard": "Look at the scoreboard",
	"kz_upper_hats": "Look at the hat boxes",
	"kz_upper_cards": "Look at the card table",
	"kz_lower_galley": "Look at the stove",
	"kz_lower_bunks": "Lie down on a bunk",
	"kz_lower_engine": "Look at the engine",
	"kz_lower_dirty_water": "Look at the buckets",
	"kz_lower_brig": "Look into the brig",
	"kz_lower_anchor": "Look at the anchor",
	"kz_lower_springs": "Look at the springs",
}
const KZ_LOOKS := {
	"kz_main_boot_sign": [["", "A brass sign over a rack of white slippers: WIPE YOUR FEET. THEN WIPE THEM AGAIN. - D."], ["Donat", "I wiped them. On his carpet."]],
	"kz_main_cupboard": [["", "Mops, buckets, tins of polish, and a soldier in navy and gold squeezed in among the mops."], ["Soldier", "I'm not here. I'm a mop."], ["Davor", "Then stay a mop."]],
	"kz_main_gallery": [["", "Dvornik twelve times in gold frames: Dvornik with a mop, Dvornik with a medal, Dvornik frowning at a speck. The carpet is white, and now it has your footprints on it."]],
	"kz_main_mirrors": [["", "Mirrors all round the room and a spiral stair up the middle. A hundred of you look back, all of them muddy."]],
	"kz_main_bath": [["", "A bath with gold taps, full to the brim, and a gold duck floating in it."], ["Opto", "Can I keep the duck?"], ["Davor", "No."]],
	"kz_main_laundry": [["", "White shirts on a line, all the same shirt. A hatch in the wall says LAUNDRY. DOWN ONLY."]],
	"kz_main_armoury": [["", "Racks of crossbow bolts, and in a locked glass case three bolts with white heads, labelled BANISHING. The key isn't here."], ["Davor", "Leave them. Whatever they banish, I don't want them pointed at us."]],
	"kz_main_trophies": [["", "Polished boots on plinths, gold cups for CLEANEST SHIP three years running, and a gold bust of Dvornik. Its nose has been polished flat."]],
	"kz_main_desk": [["", "Mladen's desk, empty. A stamp, an ink pad and a form half filled in: REQUEST TO ARREST A BARMAN, IN THREE COPIES."], ["Opto", "He's gone to the bridge. He took the other two copies."]],
	"kz_main_servants": [["", "A long table set for twelve, with nobody at it. Every fork points the same way."]],
	"kz_upper_tea": [["", "A white piano. One key is missing, and a complaint about it is pinned to the lid."]],
	"kz_upper_bedroom": [["", "A four-poster bed with gold posts and a mirror over it. The sheets are so tight a coin would bounce off them."]],
	"kz_upper_microphone": [["", "Zvonko's microphone on a gold stand, still warm. A card beside it, in his handwriting: LASTA 2, ISTRATOR 9. The 9 is crossed out."]],
	"kz_upper_scoreboard": [["", "A board of every fight Zvonko has commentated, with marks out of ten for style. Nobody has more than six."]],
	"kz_upper_hats": [["", "Hat boxes stacked to the ceiling. Every hat in them is navy."]],
	"kz_upper_cards": [["", "A card game left half played. Someone was cheating: there are five aces on the table."], ["Donat", "Not me. I wasn't even here."]],
	"kz_lower_galley": [["", "A pot of soup still warm on the stove. It smells of polish."]],
	"kz_lower_engine": [["", "The engine core turns in polished brass, scorched now where the Lasta's shots came through."]],
	"kz_lower_dirty_water": [["", "Every bucket of mop water on the ship ends up here. Dvornik has never been down. It shows."]],
	"kz_lower_brig": [["", "An empty cell, a chair and an empty tin of mints. On the lid, scratched with a fork: I.O.U. MINTS. K."], ["Davor", "He was here. They've taken him up."]],
	"kz_lower_anchor": [["", "A gold anchor on a gold chain, polished, never used."]],
	"kz_lower_springs": [["", "The springs of the nose crossbows, wound tight. A sign says DO NOT TOUCH."], ["Donat", "I wasn't going to."]],
}

## The text of the spot at the `deck` end of link `link`.
func _kz_link_text(link: String, deck: String) -> String:
	var kind: String = KZ_LINKS[link][0]
	var other: String = KZ_LINKS[link][2] if KZ_LINKS[link][1] == deck else KZ_LINKS[link][1]
	var up: bool = KZ_DECK_ORDER[other] < KZ_DECK_ORDER[deck]
	match kind:
		"laundry chute": return "Look up the laundry chute" if up else "Slide down the laundry chute"
		"ladder": return "Climb up the ladder" if up else "Climb down the ladder"
	return ("Go up the " if up else "Go down the ") + kind

## Across the chain from the Lasta into the hole the hook tore in the coat room.
func cross_to_kizaru() -> void:
	if flight() != "skamp" or not skamp_flight_flag("kizaru_ship_beaten") or ship_battle_open():
		return
	training.stop()
	move_player(marker("kz_main_entry"))
	_refresh_status()
	if skamp_flight_flag("kizaru_entered"):
		return
	set_skamp_flight_flag("kizaru_entered")
	_scene([
		_line("", "Hand over hand along the chain, with the sky under your boots, and in through the hole the hook tore in the Istrator ship's side."),
		_line("", "A coat room. Navy coats on gold hooks, every one brushed. The floor is so clean it squeaks."),
		_line("Donat", "We're tracking mud on it. Good."),
		_line("Davor", "Zvonko and Mladen will have Krešo on the bridge, at the front. Stay together."),
	])

## The dark over the Istrator ship's rooms the party has not been in yet, one
## per deck. Its texture (assets/art/smokva/kizaru_fog_<deck>.png, from
## tools/kizaru_interior_map.py fog_ids) holds the room id of each plan pixel
## (10 and up a room, 0 space). A shader draws the dark wherever the room's
## entry in `seen` is 0; the map is drawn at 2x, like the decks.
class KizaruFog extends Sprite2D:
	const ROOMS := 64
	const SHADER := """
shader_type canvas_item;
uniform sampler2D seen : filter_nearest;
uniform vec4 dark : source_color;
void fragment() {
	float id = floor(texture(TEXTURE, UV).r * 255.0 + 0.5);
	float shown = texture(seen, vec2((id + 0.5) / 64.0, 0.5)).r;
	COLOR = (id < 10.0 || shown > 0.5) ? vec4(0.0) : dark;
}
"""
	var ids: Image
	var _seen := Image.create(ROOMS, 1, false, Image.FORMAT_R8)
	var _seen_texture: ImageTexture

	func setup(deck: String, at: Vector2) -> void:
		texture = load("res://assets/art/smokva/kizaru_fog_%s.png" % deck)
		ids = texture.get_image()
		centered = false
		position = at
		scale = Vector2(2, 2)
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		# Above every actor (z 100 + y); Godot caps z_index at 4096.
		z_index = 4090
		z_as_relative = false
		_seen_texture = ImageTexture.create_from_image(_seen)
		var shader := Shader.new()
		shader.code = SHADER
		var look := ShaderMaterial.new()
		look.shader = shader
		look.set_shader_parameter("seen", _seen_texture)
		look.set_shader_parameter("dark", Color("100e1c"))
		material = look

	## The room id under `at` (world position), or 0 off the rooms.
	func room_at(at: Vector2) -> int:
		if ids == null:
			return 0
		var p := Vector2i(((at - position) / 2.0).floor())
		if p.x < 0 or p.y < 0 or p.x >= ids.get_width() or p.y >= ids.get_height():
			return 0
		return int(round(ids.get_pixel(p.x, p.y).r * 255.0))

	func is_seen(room: int) -> bool:
		return _seen.get_pixel(room, 0).r > 0.5

	func show_room(room: int) -> void:
		if room < 10 or room >= ROOMS or is_seen(room):
			return
		_seen.set_pixel(room, 0, Color(1, 0, 0))
		_seen_texture.update(_seen)

	func clear() -> void:
		_seen.fill(Color(0, 0, 0))
		_seen_texture.update(_seen)

## A shut door on the Istrator ship, drawn over the cells of its door group:
## "bolted" is a white door with a gold bolt, "sealed" a navy bar with
## Mladen's gold seal in the middle.
class KizaruDoor extends Node2D:
	var cells: Array[Vector2i] = []
	var style := "bolted"

	func setup(door_cells: Array[Vector2i], door_style: String) -> void:
		cells = door_cells
		style = door_style
		var bottom := 0
		for cell in cells:
			bottom = maxi(bottom, cell.y * 16 + 16)
		z_index = 100 + bottom
		queue_redraw()

	func _draw() -> void:
		var ink := Color("1c1730")
		var gold := Color("f6c840")
		var body := Color("f6f4ec") if style == "bolted" else Color("2c345c")
		for cell in cells:
			draw_rect(Rect2(cell * 16, Vector2(16, 16)), body)
		for cell in cells:
			for side: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				if not cells.has(cell + side):
					var a := Vector2(cell * 16) + (Vector2(side) * 8.0 + Vector2(8, 8)) - Vector2(side.y, side.x).abs() * 8.0
					var b := a + Vector2(side.y, side.x).abs() * 16.0
					draw_line(a, b, gold if style == "sealed" else ink, 2.0)
		var middle := Vector2.ZERO
		for cell in cells:
			middle += Vector2(cell * 16) + Vector2(8, 8)
		middle /= maxf(1.0, cells.size())
		if style == "sealed":
			draw_circle(middle, 7.0, gold)
			draw_circle(middle, 4.0, Color("b28022"))
			draw_circle(middle, 2.0, gold)
		else:
			draw_rect(Rect2(middle - Vector2(6, 2), Vector2(12, 4)), gold)
			draw_rect(Rect2(middle - Vector2(6, 2), Vector2(12, 4)), ink, false, 1.0)

var _kizaru_doors: Dictionary = {}
## KizaruFog per deck ("main", "upper", "lower").
var kizaru_fog: Dictionary = {}

## The rooms seen on the Istrator ship are saved as flight flags "kz_seen_<deck>_<room>".
func _sync_kizaru_fog() -> void:
	for deck: String in KZ_DECKS:
		if not kizaru_fog.has(deck):
			var fog := KizaruFog.new()
			fog.name = "KizaruFog_" + deck
			add_child(fog)
			fog.setup(deck, (kz_rects["kz_" + deck] as Rect2).position)
			kizaru_fog[deck] = fog
		var fog: KizaruFog = kizaru_fog[deck]
		fog.clear()
		for room in KizaruFog.ROOMS:
			if skamp_flight_flag("kz_seen_%s_%d" % [deck, room]):
				fog.show_room(room)

## Lifts the dark off the room whoever the player controls is standing in.
func _watch_kizaru_fog() -> void:
	if player == null or not in_kizaru():
		return
	var deck := area().trim_prefix("kz_")
	var fog: KizaruFog = kizaru_fog.get(deck)
	if fog == null:
		return
	var room := fog.room_at(controlled_actor().global_position)
	if room >= 10 and not fog.is_seen(room):
		fog.show_room(room)
		set_skamp_flight_flag("kz_seen_%s_%d" % [deck, room])

## Opens the Trophy Room's door to the gallery once it has been unbolted, and
## seals the bridge door while the Admins fight there.
func _sync_kizaru_doors() -> void:
	if tiled_loader == null:
		return
	var shortcut := skamp_flight_flag("kz_shortcut_open")
	tiled_loader.set_group_blocked("kz_shortcut", not shortcut)
	# Before the fight the door is bolted until the two bolts of KizaruObstacles are drawn.
	tiled_loader.set_group_blocked("kz_bridge", kizaru_fight_active or (kizaru_obstacles != null and kizaru_obstacles.bridge_bolted()))
	for pair: Array in [["kz_shortcut", "bolted"], ["kz_bridge", "sealed"]]:
		if not _kizaru_doors.has(pair[0]) and tiled_loader.has_group(pair[0]):
			var door := KizaruDoor.new()
			door.name = "Door_" + pair[0]
			add_child(door)
			door.setup(tiled_loader.group_cells(pair[0]), pair[1])
			_kizaru_doors[pair[0]] = door
		if _kizaru_doors.has(pair[0]):
			(_kizaru_doors[pair[0]] as Node2D).visible = tiled_loader.group_blocked(pair[0])
	if _spots.has("kz_main_shortcut"):
		_spots["kz_main_shortcut"].text = "Look at the door" if shortcut else KZ_SPOTS["kz_main_shortcut"]
		_spots["kz_main_shortcut_gallery"].text = "Look at the door" if shortcut else KZ_SPOTS["kz_main_shortcut_gallery"]

func _on_kizaru_spot(id: String) -> void:
	var link := id.get_slice("_", 2)
	if KZ_LINKS.has(link):
		var deck := id.get_slice("_", 1)
		var other: String = KZ_LINKS[link][2] if KZ_LINKS[link][1] == deck else KZ_LINKS[link][1]
		if KZ_LINKS[link][0] == "laundry chute" and KZ_DECK_ORDER[other] < KZ_DECK_ORDER[deck]:
			_tell("", "The chute goes up into the dark, steep and polished. Nobody is climbing that.")
			return
		if KZ_LINKS[link][0] == "laundry chute":
			_tell("", "You slide down the chute in a rush of warm air and land in a pile of towels.")
		move_player(marker("kz_%s_%s" % [other, link]))
		return
	match id:
		"kz_main_hole":
			_tell("", "You climb back out through the hole and up the chain onto the Lasta's top deck.")
			move_player(marker("deck_entry"))
			return
		"kz_main_shortcut":
			if not skamp_flight_flag("kz_shortcut_open"):
				set_skamp_flight_flag("kz_shortcut_open")
				_sync_kizaru_doors()
				_tell("", "The door to the gallery is bolted on this side. You slide the bolt back: a quicker way to the coat room and the chain.")
			else:
				_tell("", "The door to the gallery, unbolted.")
			return
		"kz_main_shortcut_gallery":
			if skamp_flight_flag("kz_shortcut_open"):
				_tell("", "The door to the Trophy Room, unbolted.")
			else:
				_tell("", "Bolted from the other side. Through the keyhole: gold cups and boots on plinths.")
			return
		"kz_lower_bunks":
			_tell("", "You lie down on a soldier's bunk. The sheets are ironed into points, but it's a bed.")
			return
	if KZ_LOOKS.has(id):
		var lines := []
		for line: Array in KZ_LOOKS[id]:
			if line[0] == "Opto" and not is_instance_valid(party_opto):
				continue
			lines.append(_line(line[0], line[1]))
		_scene(lines)

# ---------- the fight on the Istrator ship's bridge ----------

## True while the Admins still hold the bridge and Krešo.
func kizaru_admins_waiting() -> bool:
	return flight() == "skamp" and skamp_flight_flag("kizaru_ship_beaten") and not skamp_flight_flag("kizaru_admins_beaten")

## Krešo at the wheel, from the boarding until the Admins are beaten.
func _sync_kizaru_hostage() -> void:
	var wanted := kizaru_admins_waiting()
	if wanted and not is_instance_valid(kizaru_hostage):
		kizaru_hostage = KizaruAdmin.create_kreso(marker("kz_kreso"))
		actors_root.add_child(kizaru_hostage)
	elif not wanted and is_instance_valid(kizaru_hostage):
		kizaru_hostage.queue_free()
		kizaru_hostage = null

## The fight starts when whoever the player controls walks onto the bridge.
func _watch_kizaru_bridge() -> void:
	if kizaru_fight_active or not kizaru_admins_waiting() or player == null or get_tree().paused:
		return
	var ui := _ui()
	if (ui != null and ui.scene_playing()) or not on_kizaru_bridge():
		return
	start_kizaru_fight(not skamp_flight_flag("kizaru_bridge_seen"))

## The party by the bridge door, Zvonko and Mladen by the chart table, Krešo
## chained to the wheel between them. Mladen seals the door behind the party.
func start_kizaru_fight(first: bool = false) -> void:
	if not kizaru_admins_waiting() or party == null:
		return
	_end_kizaru_fight()
	training.stop()
	_sync_kizaru_hostage()
	kizaru_fight_active = true
	_kizaru_ending = false
	set_skamp_flight_flag("kizaru_bridge_seen")
	party.select(0)
	move_player(marker("kz_main_bridge_mc"))
	var spots := {party_donat: "kz_main_bridge_donat", party_davor: "kz_main_bridge_davor", party_opto: "kz_main_bridge_opto"}
	for companion: RaidSoldier in _companions():
		companion.revive(companion.max_health)
		companion.end_charm()
		companion.global_position = marker(String(spots[companion]))
		companion.set_order("attack")
	for kind: String in KizaruAdmin.KINDS:
		var admin := KizaruAdmin.create(kind, marker("kz_main_bridge_" + kind))
		actors_root.add_child(admin)
		admin.beaten.connect(_on_admin_beaten)
		kizaru_admins.append(admin)
	KizaruAdmin.pair(kizaru_admins[0], kizaru_admins[1], kizaru_hostage.position, kizaru_hostage)
	_sync_kizaru_doors()
	refresh_camera()
	_refresh_status()
	var lines := []
	if first:
		lines.append_array([
			_line("", "The bridge: gold consoles, a chart table, a captain's chair nobody has sat in. In the middle, chained to the ship's wheel, Krešo."),
			_line("Krešo", "Finally! Do you know what they give you to drink up here? Nothing. Not even water. I've been licking the polish."),
			_line("Zvonko", "And here they come, folks! Muddy boots, no style, four against two. The crowd is on its feet!"),
			_line("Mladen", "Regulation four, paragraph nine: visitors to the bridge must be announced. You were not announced."),
			_line("", "Mladen presses a gold seal to the bridge door. It shuts behind you with a clang."),
			_line("Mladen", "Paragraph ten: a wanted person found aboard is to be held below until collected. The Brine is wanted. Dvornik signed the poster himself."),
			_line("", "His hand rests on a gold lever by the chart table. Under your boots, the floor has a square seam in it."),
		])
	else:
		lines.append_array([
			_line("Zvonko", "Back for the rematch! Folks, I love a comeback. Mirko, Slavko, say hello."),
			_line("", "Mladen seals the bridge door again and puts his hand on the lever."),
			_line("Mladen", "Paragraph ten still applies. The Brine goes below."),
		])
	_hold_kizaru_fight(true)
	if _companions().is_empty():
		# Nobody to fight on: the MC stays up and fights as he is.
		_scene(lines, func() -> void: _hold_kizaru_fight(false))
		return
	if not party.everyone_down.is_connected(_on_kizaru_party_down):
		party.everyone_down.connect(_on_kizaru_party_down)
	_scene(lines, _kizaru_trapdoor.bind(first))

## Mladen pulls the lever: the MC falls through the trapdoor into the brig on
## the lower deck, out of the fight until it ends. Donat, Davor and Opto fight
## on, and the player is put in Donat's body; 2, 3 and 4 switch between them,
## and the MC's own body cannot be chosen (TravelParty.player_playable).
func _kizaru_trapdoor(first: bool) -> void:
	if not kizaru_fight_active or kizaru_mc_below:
		return
	kizaru_mc_below = true
	party.player_playable = false
	for i in party.companions.size():
		if party.select(i + 1):
			break
	KizaruSeal.lift(player)
	player.velocity = Vector2.ZERO
	player.global_position = _walkable(marker("kz_lower_brig"))
	player.visible = false
	# Off: his body stays in the brig. Input stays on: the keys in the companions' bodies go through Player._unhandled_input.
	player.set_physics_process(false)
	refresh_camera()
	_refresh_status()
	var lines := [
		_line("", "Mladen pulls the lever. The floor drops open under you, and you fall through into the dark. The trapdoor snaps shut."),
		_line("Zvonko", "And the Brine is OUT of the ring! Three against two, folks, and the three are the ones nobody bet on!"),
		_line("Donat", "Nobody bets on me? Write that down, Mladen. In three copies."),
		_line("Davor", "Opto, stay behind me. Donat, don't do anything I wouldn't do. Which leaves you very little."),
		_line("Opto", "My shield stops their powers? Or do their powers stop my shield? I'll find out, I suppose."),
	]
	if first:
		lines.append(_line("You", "(From below, faintly.) The brig. Somebody ate all the mints."))
	_scene(lines, func() -> void:
		_hold_kizaru_fight(false)
		if first:
			GameState.notify("You are in Donat's body; 2, 3 and 4 switch between Donat, Davor and Opto. Zvonko's clubs show their way in red first, and he bows after a hit. Mladen's ring seals powers, and he stops to read his rule book. A club that hits Krešo stops them both."))

## Donat, Davor and Opto are all down: the Admins win this round.
func _on_kizaru_party_down() -> void:
	if not kizaru_fight_active or not kizaru_mc_below or _kizaru_ending:
		return
	_kizaru_ending = true
	_kizaru_fight_lost.call_deferred()

## The MC climbs back up out of the brig after the fight, to whoever the
## player was in.
func _kizaru_return_mc() -> void:
	if not kizaru_mc_below:
		return
	kizaru_mc_below = false
	var at := controlled_actor().global_position if party != null else marker("kz_main_bridge_mc")
	player.set_physics_process(true)
	player.visible = true
	if party != null:
		party.player_playable = true
		party.select(0)
	player.global_position = _walkable(at + Vector2(0, 16))
	player.velocity = Vector2.ZERO

## Stops or starts the fight while a scene plays.
func _hold_kizaru_fight(on: bool) -> void:
	KizaruAdmin.hold(actors_root, on)
	for node in actors_root.get_children():
		if node is Projectile or node is OptoFighter.OptoShield:
			node.set_physics_process(not on)
	for companion in _companions():
		companion.set_physics_process(not on)
		companion.velocity = Vector2.ZERO

## Takes the Admins and everything their powers left off the map and unseals the door.
func _end_kizaru_fight() -> void:
	for admin in kizaru_admins:
		if is_instance_valid(admin):
			admin.queue_free()
	kizaru_admins.clear()
	if actors_root != null:
		KizaruAdmin.clear_effects(actors_root)
		for node in actors_root.get_children():
			if node is SlashArc or (node is Projectile and not (node as Projectile).from_player):
				node.queue_free()
	if is_instance_valid(party_opto):
		party_opto.cancel_cast()
	for companion in _companions():
		companion.end_charm()
		companion.set_physics_process(true)
		if companion.order == "attack":
			companion.set_order("follow")
	_kizaru_return_mc()
	kizaru_fight_active = false
	_kizaru_ending = false
	_sync_kizaru_doors()

func _on_admin_beaten(_admin: KizaruAdmin) -> void:
	_refresh_status()
	if not kizaru_fight_active or _kizaru_ending:
		return
	for admin in kizaru_admins:
		if is_instance_valid(admin) and not admin.sitting:
			return
	_kizaru_ending = true
	_kizaru_won.call_deferred()

## A knockout: the Admins put the player back on his feet and start again.
func _kizaru_fight_lost() -> void:
	if not kizaru_fight_active:
		return
	_hold_kizaru_fight(true)
	_scene([
		_line("", "Up on the bridge, three thumps, one after another. Then Zvonko, counting to ten."),
		_line("Zvonko", "And DOWN they go! Ten points each! Mladen, get them up, the show isn't over."),
		_line("Mladen", "Regulation twelve: an unfinished fight is started again from the beginning."),
	], func() -> void:
		GameState.restore_health()
		start_kizaru_fight())

## Both Admins sit on the bridge floor. Krešo comes off the wheel.
func _kizaru_won() -> void:
	_hold_kizaru_fight(true)
	set_skamp_flight_flag("kizaru_admins_beaten")
	var sitting := kizaru_admins.duplicate()
	var below := kizaru_mc_below
	kizaru_admins.clear()
	_end_kizaru_fight()
	kizaru_admins.assign(sitting)
	_sync_kizaru_hostage()
	_refresh_status()
	var lines := [
		_line("Zvonko", "(Flat on his back.) And that's... that's the match, folks. I'd like to thank Mirko. And Slavko."),
		_line("Mladen", "This is highly irregular. I will be writing all of you up. In three copies."),
		_line("", "The trapdoor bangs open from below, and you climb up out of the brig, cross and dusty."),
		_line("", "Davor knocks the chain off the wheel with the hilt of his sword. Krešo rubs his wrists."),
		_line("Krešo", "About time. Who's paying for the days the bar was shut? Not me. I was kidnapped."),
		_line("Opto", "We brought figs."),
		_line("Krešo", "Figs. I'm rescued by a fig delivery."),
		_line("Davor", "Dvornik's still on the pad. He sent these two up so he wouldn't get dust on his coat."),
		_line("Veki", "(Down the chain, shouting.) Their engine's dying! I'll lower her onto the pad on the chain, nice and slow. Hold on to something gold."),
	]
	if not is_instance_valid(party_opto):
		lines.remove_at(5)
		lines.remove_at(5)
	if not below:
		lines.remove_at(2)
	_scene(lines, land_kizaru_ship)

func open_turtle_battle() -> ShipBattle:
	return open_ship_battle("turtle_ship", TURTLE_BATTLE_LINES, ["You", "Veki", "Donat", "Davor", "Opto"], _turtle_battle_finished)

## However the battle went, the Turtles' hook ends up in the Lasta (they hook
## from point blank before either ship can sink), and they come aboard.
func _turtle_battle_finished(_result: String) -> void:
	set_skamp_flight_flag("turtles_hooked")
	start_turtle_fight(true)

## The party on the Lasta's top deck by the hatch, the five Turtles on their
## own roof alongside; they come over the planks.
func start_turtle_fight(first: bool = false) -> void:
	if not turtles_boarding() or party == null:
		return
	_end_turtle_fight()
	training.stop()
	turtle_fight_active = true
	_turtles_ending = false
	party.select(0)
	move_player(marker("board_party_mc"))
	var spots := {party_donat: "board_party_donat", party_davor: "board_party_davor", party_opto: "board_party_opto"}
	for companion: RaidSoldier in _companions():
		companion.revive(companion.max_health)
		companion.end_charm()
		companion.global_position = marker(String(spots[companion]))
		companion.set_order("attack")
	for kind: String in SnowTurtle.KINDS:
		var turtle := SnowTurtle.create(kind, marker("board_" + kind))
		if kind == "pumpoo":
			turtle.refill_point = marker("board_pump")
		actors_root.add_child(turtle)
		turtle.beaten.connect(_on_turtle_beaten)
		turtles.append(turtle)
	refresh_camera()
	_refresh_status()
	var lines := []
	if first:
		lines.append_array([
			_line("", "The hook bites into the Lasta's hull with a bang, and the chain goes tight. The two ships grind together, roof to deck."),
			_line("", "On the round white roof alongside, five figures in teal shells drop two planks across the gap."),
			_line("Pumpoo", "Knock knock! The Snow Turtles, come to call. Don't get up. We'll come to you."),
			_line("Veki", "(From the hatch.) They scratched my paint. Somebody hit them for me."),
			_line("Shelly", "Five of us, four of you. Pumpoo, you said it would be fair."),
			_line("Pumpoo", "It is fair. They have a ship. Turtles, over the planks!"),
		])
	else:
		lines.append_array([
			_line("Pumpoo", "Again! From the top. Mind the ice this time."),
		])
	_hold_turtle_fight(true)
	_scene(lines, func() -> void:
		_hold_turtle_fight(false)
		if first:
			GameState.notify("The Snow Turtles board the Lasta. Each power shows a warning first and leaves the Turtle open after. Ice is slippery for everyone."))

func _companions() -> Array[RaidSoldier]:
	var out: Array[RaidSoldier] = []
	for companion in [party_donat, party_davor, party_opto]:
		if is_instance_valid(companion):
			out.append(companion)
	return out

## Stops or starts the fight while a scene plays.
func _hold_turtle_fight(on: bool) -> void:
	var nodes: Array = []
	nodes.append_array(turtles)
	nodes.append_array(_companions())
	for node in actors_root.get_children():
		if node is SnowTurtle.Snowman or node is SnowTurtle.Snowball or node is SnowTurtle.IcePatch or node is SnowTurtle.SnowCloud or node is Projectile or node is OptoFighter.OptoShield:
			nodes.append(node)
	for node in nodes:
		if is_instance_valid(node):
			node.set_physics_process(not on)
			if node is CharacterBody2D:
				(node as CharacterBody2D).velocity = Vector2.ZERO

## Takes the Turtles and everything their powers left off the map.
func _end_turtle_fight() -> void:
	for turtle in turtles:
		if is_instance_valid(turtle):
			turtle.queue_free()
	turtles.clear()
	for node in actors_root.get_children():
		if node is SnowTurtle or node is SnowTurtle.Snowman or node is SnowTurtle.Snowball or node is SnowTurtle.IcePatch or node is SnowTurtle.SnowCloud or node is OptoFighter.OptoShield or node is SlashArc or (node is Projectile and not (node as Projectile).from_player):
			node.queue_free()
	if is_instance_valid(party_opto):
		party_opto.cancel_cast()
	for companion in _companions():
		companion.end_charm()
		companion.set_physics_process(true)
		var paint := companion.get_node_or_null("TurtlePaint")
		if paint != null:
			paint.queue_free()
		if companion.order == "attack":
			companion.set_order("follow")
	if player != null and player.get_node_or_null("TurtlePaint") != null:
		player.get_node("TurtlePaint").queue_free()
	_ice_drift.clear()
	turtle_turn.clear()
	turtle_turn_time = 0.0
	turtle_fight_active = false
	_turtles_ending = false

func _on_turtle_beaten(_turtle: SnowTurtle) -> void:
	_refresh_status()
	if not turtle_fight_active or _turtles_ending:
		return
	for turtle in turtles:
		if is_instance_valid(turtle) and not turtle.sitting:
			return
	_turtles_ending = true
	_turtles_won.call_deferred()

## All five sit on the roofs. It was a test; then the hard part.
func _turtles_won() -> void:
	_hold_turtle_fight(true)
	for node in actors_root.get_children():
		if node is SnowTurtle.Snowball or node is SnowTurtle.SnowCloud or (node is Projectile and not (node as Projectile).from_player):
			node.queue_free()
	for companion in _companions():
		companion.end_charm()
		companion.revive(maxi(companion.health, companion.max_health / 2))
	_scene([
		_line("", "The last Turtle sits down hard on the ice, and the roofs go quiet but for the chain creaking between the ships."),
		_line("Pumpoo", "(He gets up, rubbing his jaw, and laughs.) Ow. Fair. Good. Very good. Better than we heard."),
		_line("Davor", "Heard from whom?"),
		_line("Pumpoo", "From everyone. The face on the Republic's posters, the one who beat Martin, and the Kiwis on Skamp. We had to see for ourselves. It was a test."),
		_line("Shelly", "A test you passed. Mostly. That one (she points at Donat) is mean."),
		_line("Donat", "Thank you."),
		_line("Sandro", "And sorry about the paint. It comes off. Mostly."),
	], _turtles_confess)

func _turtles_confess() -> void:
	_scene([
		_line("Pumpoo", "Now the hard part. You should hear it from us before you hear it from anyone else."),
		_line("Pumpoo", "Chvarak. The diplomats' ship, on the pad. That was us. Julius paid us, and we took the job."),
		_line("", "For a moment nobody moves. The chain creaks."),
		_line("You", "There were people on that ship. I walked them to it. I'm still carrying what they were carrying."),
		_line("Davor", "(His hand is on his sword.) Give me one reason not to cut your chain and let you drift."),
		_line("Fidger", "(He stops tapping his foot, for once.) We didn't know who they were. Julius said cargo. It wasn't cargo."),
		_line("Mr. CarrotNose", "We found out after. We've been finding out ever since. Brrr. Not from the cold."),
		_line("Pumpoo", "No reason. Only that Julius is behind Chvarak and a lot more, Paprika included, and we know his house. We're going to hit him. We'd rather do it with you."),
		_line("Opto", "He came to Skamp. He offered us gold like it was nothing."),
		_line("Davor", "(A long breath. The hand comes off the sword.) Then we settle Chvarak after Julius. Not before. Not instead."),
		_line("Pumpoo", "Fair."),
	], _turtles_warn)

func _turtles_warn() -> void:
	_scene([
		_line("Shelly", "One more thing, before you fly into it. We passed Smokva on the way here."),
		_line("Shelly", "There's a Republic ship on the pad by Krešo's bar. Navy and gold, big. Elite markings."),
		_line("Davor", "Dvornik."),
		_line("Pumpoo", "Probably. The bar was dark. Your Krešo is either hiding or he isn't free to come out."),
		_line("Veki", "(From the hatch.) Then I'm not putting her down on that pad until we know which."),
		_line("Pumpoo", "An Istrator ship won't sit still for your barrels. Fidger! Take the spare hook off the shell and bolt it to her side."),
		_line("", "Fidger and Mr. CarrotNose carry a grappling hook and a coil of chain across the planks and bolt it under the Lasta's rail."),
		_line("Pumpoo", "R throws it. It flies straight, so aim it yourself. When it catches, he's on the chain for a few seconds and can't run. Try not to hook a moon."),
		_line("Veki", "If that thing scratches my paint..."),
		_line("Pumpoo", "We'll keep out of Smokva; Dvornik knows our shell. Send word when you're ready for Julius. Turtles, home!"),
		_line("", "The Turtles pick up their planks. The hook lets go with a clank, and the round white ship drops away into the current."),
	], _turtles_gone)

func _turtles_gone() -> void:
	set_skamp_flight_flag("hook")
	set_skamp_flight_flag("turtles_done")
	_end_turtle_fight()
	_sync_party_holds()
	move_player(marker("deck_entry"))
	refresh_camera()
	_refresh_status()
	GameState.notify("The Snow Turtles are allies now, and the Lasta has their hook: R in ship battles. Dvornik's ship is on Smokva.")

## Knocked out: Pumpoo helps everyone up and the fight starts again.
func _turtle_fight_lost() -> void:
	if not turtle_fight_active:
		return
	_hold_turtle_fight(true)
	_scene([
		_line("", "Your feet go out from under you on the ice, and a Turtle's blow puts you flat on the deck."),
		_line("Pumpoo", "(He offers you a big teal hand and pulls you up.) Again! You were almost interesting."),
	], func() -> void:
		GameState.restore_health()
		start_turtle_fight())

const TURTLE_ATTACKERS := 2
const TURTLE_TURN_SECONDS := 6.0

## How the Turtles fight as a team. TURTLE_ATTACKERS of them have the turn
## and go for the party member with the least health left; the turn passes
## every TURTLE_TURN_SECONDS to those who waited longest, and at once to
## someone else when one of them is left open. Turtles standing guard or low
## on health get the turn only when nobody else can take it. Pumpoo calls
## each new turn. Every open Turtle gets one waiting Turtle to stand guard in
## front of it.
func _direct_turtles(delta: float) -> void:
	var standing: Array[SnowTurtle] = []
	for turtle in turtles:
		if is_instance_valid(turtle) and not turtle.sitting:
			standing.append(turtle)
	if standing.is_empty():
		return
	turtle_turn_time -= delta
	turtle_turn = turtle_turn.filter(func(turtle: SnowTurtle) -> bool: return turtle in standing and not turtle.is_open())
	var ready := standing.filter(func(turtle: SnowTurtle) -> bool: return not turtle.is_open())
	var wanted := mini(TURTLE_ATTACKERS, ready.size())
	var new_turn := turtle_turn_time <= 0.0
	if new_turn or turtle_turn.size() < wanted:
		if new_turn:
			turtle_turn.clear()
			turtle_turn_time = TURTLE_TURN_SECONDS
		var waiting := ready.filter(func(turtle: SnowTurtle) -> bool: return not (turtle in turtle_turn))
		waiting.sort_custom(func(a: SnowTurtle, b: SnowTurtle) -> bool: return _turn_claim(a) > _turn_claim(b))
		var called: Array[SnowTurtle] = []
		while turtle_turn.size() < wanted and not waiting.is_empty():
			var next: SnowTurtle = waiting.pop_front()
			turtle_turn.append(next)
			called.append(next)
		_call_turtle_turn(called, standing)
	var everyone := standing.size() <= TURTLE_ATTACKERS
	for turtle in standing:
		turtle.on_turn = everyone or turtle in turtle_turn
		turtle.waited = 0.0 if turtle.on_turn else turtle.waited + delta
		turtle.focus_target = _weakest_party_member(turtle) if turtle.on_turn else null
	_post_turtle_guards(standing)

## How strongly a waiting Turtle is owed the turn: the longer it waited the
## more, but one standing guard or low on health only when nobody else is free.
func _turn_claim(turtle: SnowTurtle) -> float:
	var claim := turtle.waited
	if is_instance_valid(turtle.guarding):
		claim -= 100.0
	if turtle.low_health():
		claim -= 200.0
	return claim

## Pumpoo calls out who goes in, if he is standing to do it.
func _call_turtle_turn(called: Array[SnowTurtle], standing: Array[SnowTurtle]) -> void:
	if called.is_empty() or standing.size() <= TURTLE_ATTACKERS:
		return
	var pumpoo: SnowTurtle
	for turtle in standing:
		if turtle.kind() == "pumpoo":
			pumpoo = turtle
	if pumpoo == null or pumpoo.is_open():
		return
	var names := []
	for turtle in called:
		if turtle != pumpoo:
			names.append(String(turtle.definition.get("name", turtle.kind())))
	if names.is_empty():
		return
	pumpoo.shout(("%s, with me!" if pumpoo in called else "%s, go!") % " and ".join(names))

## The party member `turtle` should go for: the one with the smallest share
## of health left that it can see, the player on a tie. Charmed companions are
## on the Turtles' side for now and are left alone.
func _weakest_party_member(turtle: SnowTurtle) -> Node2D:
	var best: Node2D
	var best_share := INF
	for body in turtle._visible_party():
		var share := 1.0
		if body == player:
			share = float(GameState.health) / maxf(1.0, float(GameState.max_health)) - 0.01
		elif body is RaidSoldier:
			share = float((body as RaidSoldier).health) / maxf(1.0, float((body as RaidSoldier).max_health))
		if share < best_share:
			best = body
			best_share = share
	return best

## One waiting Turtle stands in front of each open one; guards whose Turtle
## is no longer open go back to waiting.
func _post_turtle_guards(standing: Array[SnowTurtle]) -> void:
	for turtle in standing:
		if is_instance_valid(turtle.guarding) and (turtle.guarding.sitting or not turtle.guarding.is_open() or turtle.on_turn or turtle.is_open()):
			turtle.guarding = null
	for open_turtle in standing:
		if not open_turtle.is_open():
			continue
		var guarded := standing.any(func(turtle: SnowTurtle) -> bool: return turtle.guarding == open_turtle)
		if guarded:
			continue
		var guard: SnowTurtle
		var best := INF
		for turtle in standing:
			if turtle == open_turtle or turtle.on_turn or turtle.is_open() or is_instance_valid(turtle.guarding):
				continue
			var distance := turtle.global_position.distance_to(open_turtle.global_position)
			if distance < best:
				guard = turtle
				best = distance
		if guard != null:
			guard.guarding = open_turtle
			guard.shout("I've got you, %s!" % String(open_turtle.definition.get("name", open_turtle.kind())))

## Sandro's paint slows whoever wears it.
func movement_factor(_at: Vector2, mover: Node = null) -> float:
	return SnowTurtle.Paint.SLOW if turtle_fight_active and SnowTurtle.Paint.on(mover) else 1.0

## In the boarding fight nobody's attack looks for Sandro in disguise, and a
## Turtle in a snow cloud can be picked out only from close by.
func nearest_hostile(origin: Vector2, radius: float) -> Enemy:
	if not turtle_fight_active:
		return super.nearest_hostile(origin, radius)
	var nearest: Enemy
	var best := radius
	for node in get_tree().get_nodes_in_group("damageable"):
		if not node is Enemy or not node.visible or node.is_queued_for_deletion() or node.is_in_group("turtle_disguised"):
			continue
		if SnowTurtle.SnowCloud.hides(get_tree(), (node as Node2D).global_position, origin):
			continue
		var distance := origin.distance_to((node as Node2D).global_position)
		if distance < best:
			nearest = node
			best = distance
	return nearest

## On Pumpoo's ice everyone keeps sliding the way they were going: the slide
## follows a change of direction only slowly, and goes on after they stop.
func _slide_on_ice(delta: float) -> void:
	var bodies: Array = get_tree().get_nodes_in_group("party_target") + get_tree().get_nodes_in_group("snow_turtle")
	for body in bodies:
		if not body is CharacterBody2D or not is_instance_valid(body):
			continue
		var mover := body as CharacterBody2D
		var id := mover.get_instance_id()
		if not SnowTurtle.IcePatch.under(get_tree(), mover.global_position) or (mover is SnowTurtle and (mover as SnowTurtle).sitting):
			_ice_drift.erase(id)
			continue
		var drift: Vector2 = _ice_drift.get(id, mover.velocity)
		drift = drift.lerp(mover.velocity, clampf(ICE_GRIP * delta, 0.0, 1.0))
		_ice_drift[id] = drift
		mover.move_and_collide(drift * ICE_SLIDE * delta)

# ---------- bar games ----------

func bar_game_open() -> bool:
	return bar_game != null and is_instance_valid(bar_game)

func open_darts() -> Control:
	return _open_bar_game(DartsGameScript.new())

func open_table_soccer() -> Control:
	return _open_bar_game(TableSoccerScript.new())

func _open_bar_game(game: Control) -> Control:
	close_bar_game()
	bar_game = game
	game.name = "BarGame"
	_game_layer.add_child(game)
	game.closed.connect(func() -> void: bar_game = null)
	return game

func close_bar_game() -> void:
	if bar_game_open():
		bar_game.queue_free()
	bar_game = null

# ---------- the story: Donat and the Purple Parrots ----------

func _spawn_donat() -> void:
	donat = StationStaff.new()
	donat.name = "Donat"
	donat.configure("donat", "Donat", ART + "donat.png", place("donat_seat"))
	actors_root.add_child(donat)
	donat.service_requested.connect(func(_id: String, _title: String) -> void: talk_to_donat())
	_sync_story()

## Gives Donat, Davor and Opto the health saved for them (GameState). A
## companion saved down stays down until he is fed.
func _apply_party_health() -> void:
	for pair: Array in [["donat", party_donat], ["davor", party_davor], ["opto", party_opto]]:
		if is_instance_valid(pair[1]):
			GameState.apply_companion_health(pair[0], pair[1])

## After Bavarin, Donat and Davor follow the player as a TravelParty. On a load
## everyone starts next to the player, in the player's own body, at full health
## (apply_loaded_state then gives them their saved health); after the player is
## knocked out they start again at full health too.
func _sync_party() -> void:
	if not back_from_bavarin() or player == null:
		return
	if party == null:
		party = TravelParty.new(self)
		add_child(party)
		party_donat = DonatFighter.new()
		party_donat.name = "PartyDonat"
		party_donat.configure("donat", "Donat", ART + "donat.png", _walkable(player.global_position + Vector2(-18, 14)), "sword", 0, self)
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
		party_davor.halve_when_controlled = true  # 130 with the player in his body
		party_davor.speed = 100.0
		party_davor.strike_damage = 30
		party_davor.strike_cooldown = 0.6
		party_davor.follow_sight = 140.0
		party_davor.can_leap = true
		actors_root.add_child(party_davor)
		party_davor._refresh_health_bar()
		party_davor.set_talk(talk_to_davor)
		party.add_companion(party_davor)
	# Opto, once he has joined on Skamp (SkampWorld).
	if party_opto == null and GameState.defeated_persistent_enemies.has(SkampWorld.FLAG_PREFIX + "opto_joined"):
		party_opto = OptoFighter.create(self, _walkable(player.global_position + Vector2(0, 22)), 2)
		actors_root.add_child(party_opto)
		party_opto._refresh_health_bar()
		party_opto.set_talk(talk_to_opto)
		party.add_companion(party_opto)
	elif party_opto != null and party_opto.down:
		party_opto.revive(party_opto.max_health / 2)
	party.select(0)
	for companion: RaidSoldier in [party_donat, party_davor]:
		companion.revive(companion.max_health)
		companion.global_position = _walkable(player.global_position + Vector2(-18 if companion == party_donat else 18, 14))
		companion.set_order("follow")
	if party_opto != null:
		party_opto.global_position = _walkable(player.global_position + Vector2(0, 22))
		party_opto.set_order("follow")
	party.player_order = "follow"

# ---------- the flight back from Bavarin, and the Lasta's inside ----------

func _spawn_drive() -> void:
	for phase in 4:
		_drive_frames.append(load("res://assets/art/otpornik/drive_%d.png" % phase) as Texture2D)
	drive_sprite = Sprite2D.new()
	drive_sprite.name = "Drive"
	drive_sprite.texture = _drive_frames[0]
	drive_sprite.centered = false
	drive_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	drive_sprite.scale = Vector2(2, 2)
	drive_sprite.position = marker("flight_machine")
	drive_sprite.z_index = 100 + int(drive_sprite.position.y + _drive_frames[0].get_height() * 2)
	add_child(drive_sprite)

const OLIVE_SEE_THROUGH := 0.5

func _process(delta: float) -> void:
	# The drive pumps in flight and stands still on the pad.
	if drive_sprite != null and in_flight():
		_drive_time += delta
		drive_sprite.texture = _drive_frames[int(_drive_time * 6.0) % _drive_frames.size()]
	_watch_olive(delta)

## The olive's crown is wide enough to hide a whole person, so it goes half see-through while the
## player, a companion or an enemy stands behind it.
func _watch_olive(delta: float) -> void:
	if olive_cover == null:
		return
	var sprite := olive_cover.get_child(0) as Sprite2D
	var cover := Rect2(olive_cover.position, sprite.texture.get_size() * sprite.scale)
	var hides := false
	for actor: Node in get_tree().get_nodes_in_group("party_target") + get_tree().get_nodes_in_group("damageable") + [player]:
		var body := actor as Node2D
		if body != null and cover.has_point(body.global_position - Vector2(0, 12)) and body.z_index < olive_cover.z_index:
			hides = true
			break
	olive_cover.modulate.a = move_toward(olive_cover.modulate.a, OLIVE_SEE_THROUGH if hides else 1.0, delta * 4.0)

## Veki flies the Lasta from the helm, and waits by her on the pad otherwise.
func _sync_veki() -> void:
	if veki == null:
		return
	veki.global_position = marker("flight_helm") if in_flight() else marker("veki_post")
	veki.z_index = 100 + int(veki.global_position.y)

## Up the ramp into the parked Lasta, through the airlock.
func board_lasta() -> void:
	if parrot_fight_active or duel_active or yard_standoff:
		return
	move_player(_walkable(marker("flight_airlock") + Vector2(0, -16)))

func drills_done(drills: Array) -> bool:
	for id: String in drills:
		if not drill_done(id):
			return false
	return true

func _flight_status() -> String:
	var left := []
	if flight() == "skamp":
		for teacher: String in SKAMP_FLIGHT_DRILLS:
			# Donat's drill is offered once Davor's are done.
			if not drills_done(SKAMP_FLIGHT_DRILLS[teacher]) and (teacher == "davor" or drills_done(SKAMP_FLIGHT_DRILLS["davor"])):
				left.append("Davor (Opto's powers)" if teacher == "davor" else "Donat (Repeat)")
		if left.is_empty() and skamp_flight_flag("kizaru_ship_beaten") and in_kizaru():
			return "Aboard Dvornik's Istrator ship. Find the bridge: Zvonko and Mladen have Krešo there. The hole in the coat room leads back up the chain to the Lasta."
		if left.is_empty() and skamp_flight_flag("kizaru_ship_beaten"):
			return "On the Lasta, over Smokva, with Dvornik's ship on the hook's chain. Krešo is aboard it. Talk to Veki to cross the chain."
		if left.is_empty() and skamp_flight_flag("turtles_done"):
			return "On the Lasta, flying to Smokva. The Snow Turtles say Dvornik's ship is on Smokva. Talk to Veki at the helm to go on, or to go back to Skamp and repair the Lasta first."
		if left.is_empty():
			return "On the Lasta, flying to Smokva. The training is done: talk to Veki at the helm."
		return "On the Lasta, flying to Smokva from Skamp. Train with %s on the top deck." % " and ".join(left)
	if not drills_done(DONAT_DRILLS):
		left.append("Donat (Glitching)")
	if not drills_done(DAVOR_DRILLS):
		left.append("Davor (drills)")
	if left.is_empty():
		return "On the Lasta, flying to Smokva. The training is done: talk to Veki at the helm to land."
	return "On the Lasta, flying to Smokva. Train with %s." % " and ".join(left)

## Once, when the flight starts.
func _flight_intro() -> void:
	if flight() == "skamp":
		_skamp_flight_intro()
		return
	if has_flag("flight_seen") or not in_flight():
		return
	set_flag("flight_seen")
	_scene([
		_line("", "Bavarin falls behind. The Lasta climbs into the dust current, and the drive settles into its beat."),
		_line("Veki", "A few hours to Smokva. Nobody touch anything that blinks."),
		_line("Davor", "A few hours is enough. Martin found you once; the Republic will find you again. You need quicker feet."),
		_line("Donat", "And I'm not dragging you out of every fight. Come and talk to me. I'll show you how a hacker moves."),
		_line("Davor", "Up on the top deck, both of you. There's room to swing a sword up there."),
	])

func _talk_to_veki_in_flight() -> void:
	var done := drills_done(skamp_flight_drills()) if flight() == "skamp" else (drills_done(DONAT_DRILLS) and drills_done(DAVOR_DRILLS))
	if not done:
		_tell("Veki", "Still a while to Smokva. Use it. Those two won't stop arguing until you've trained with both of them.")
		return
	if flight() == "skamp" and not skamp_flight_flag("turtles_done"):
		turtles_spotted()
		return
	if flight() == "skamp" and not skamp_flight_flag("kizaru_ship_beaten"):
		# The last chance to repair the Lasta before Dvornik's ship. The flight
		# stays open, so Veki on Skamp brings the party back to this point.
		var hull := "She's in one piece." if GameState.lasta_hull() >= GameState.lasta_max_hull() else "The hull's at %d of %d." % [GameState.lasta_hull(), GameState.lasta_max_hull()]
		_tell("Veki", "Smokva's close, and so is Dvornik's ship. %s There's a workbench in Skamp's net loft, if you want her patched up first. What'll it be?" % hull, [
			_choice("Go on to Smokva", kizaru_spotted),
			_choice("Back to Skamp for repairs", func() -> void: story_travel_requested.emit("skamp")),
			_choice("Not yet", Callable()),
		])
		return
	if flight() == "skamp" and not skamp_flight_flag("kizaru_admins_beaten"):
		_tell("Veki", "I've got them on the chain. Go across when you're ready; I'm not letting go.", [
			_choice("Cross the chain", cross_to_kizaru),
			_choice("Not yet", Callable()),
		])
		return
	if flight() == "skamp":
		_tell("Veki", "Their bridge is yours. Dvornik's still down there, waiting. Shall I lower his ship onto the pad?", [
			_choice("Lower it onto the pad", land_kizaru_ship),
			_choice("Not yet", Callable()),
		])
		return
	_tell("Veki", "Smokva's on the scope. Shall I set her down?", [
		_choice("Land on Smokva", land_on_smokva),
		_choice("Not yet", Callable()),
	])

## The end of the flight: the party walks down the ramp onto the pad.
func land_on_smokva() -> void:
	training.stop()
	if flight() == "skamp":
		set_skamp_flight_flag("done")
		_sync_veki()
		move_player(marker("arrival"))
		_refresh_status()
		_scene([
			_line("", "The Lasta settles on Smokva's pad. Krešo is in the bar door before the ramp is down."),
			_line("Krešo", "You're back! Did you bring my langoustine? And who's the new one? He looks honest. I don't trust honest."),
			_line("Opto", "Hello. I'm Opto. I brought figs."),
			_line("Veki", "They're my figs."),
		])
		return
	set_flag("flight_done")
	_sync_veki()
	move_player(marker("arrival"))
	_refresh_status()
	_welcome_back()

## Donat's lessons in the control room: the first talk teaches Glitching I,
## then he runs the Evade and Combo drills, as often as the player likes.
func _talk_to_donat_in_flight() -> void:
	if flight() == "skamp":
		if drills_done(SKAMP_FLIGHT_DRILLS["davor"]) and not training.running() and not has_flag("repeat_offered"):
			set_flag("repeat_offered")
			_scene([
				_line("Donat", "The old man's finished with the kid? Good. My turn, and this one's for you."),
				_line("Donat", "Glitching isn't only slipping through things. You can copy things. A swing, for instance."),
				_line("Donat", "Hit something, %s straight after, and walk off. A copy of you stays and does it again half a second later. Same arrow, too, and it doesn't come out of your pack." % ("tap Repeat" if TouchControls.wanted() else "press Z")),
				_line("Davor", "Two of him. The Republic has my sympathy."),
				_line("Donat", "Straw man's on the top deck. Three clean ones and it's yours."),
			], func() -> void: _talk_to_skamp_teacher("donat"))
		elif drills_done(SKAMP_FLIGHT_DRILLS["davor"]):
			_talk_to_skamp_teacher("donat")
		else:
			_tell("Donat", next_line("donat_skamp_flight", [
				"Davor's turn. I'm just here to shoot at the pilot.",
				"The kid glows when he's angry. Like a lamp. A very upset lamp.",
			]))
		return
	if training.running():
		_tell("Donat", "Done already? Fine.", [
			_choice("Stop the drill", _stop_drill),
			_choice("Keep going", Callable()),
		])
		return
	if GameState.glitch_level() < 1:
		_scene([
			_line("Donat", "Right. Glitching. Every hacker learns it first, or they don't stay hackers long."),
			_line("Donat", "The world is code under the paint. If you know where to look, you can slip out of it for a moment: half here, half nowhere."),
			_line("Donat", "Half nowhere, a blade goes through you. That's Evade. %s as it comes. It eats your glitch meter, the cyan bar, so don't waste it." % ("Tap Evade" if TouchControls.wanted() else "Press C")),
			_line("Donat", "And while you're slipping, you can hit from three places at once. That's Combo%s, and the strikes come one after another, each harder than the last." % (", the button above Hit" if TouchControls.wanted() else ": X")),
			_line("Donat", "Dash is mine. You get Evade and Combo. Show me you can use them."),
		], func() -> void:
			GameState.learn_glitch(1)
			GameState.notify("You learned Glitching I: Evade and Combo." if TouchControls.wanted() else "You learned Glitching I: Evade (C) and Combo (X).")
			_refresh_status()
			_offer_donat_drills())
		return
	_offer_donat_drills()

func _offer_donat_drills() -> void:
	_tell("Donat", "Which one? And stand in your own body for it.", [
		_choice("Evade drill" + (" (done)" if has_flag("evade_drill_done") else ""), func() -> void: _start_drill("evade")),
		_choice("Combo drill" + (" (done)" if has_flag("combo_drill_done") else ""), func() -> void: _start_drill("combo")),
		_choice("Not now", Callable()),
	])

## Davor's drills: quick feet between the rings, and striking at the right moment.
func _talk_to_davor_in_flight() -> void:
	if flight() == "skamp":
		_talk_to_skamp_teacher("davor")
		return
	if training.running():
		_tell("Davor", "Stopping? Then rest. We go again when you're ready.", [
			_choice("Stop the drill", _stop_drill),
			_choice("Keep going", Callable()),
		])
		return
	_tell("Davor", "No tricks from me. Feet and timing; that's what keeps a soldier alive. Which first?", [
		_choice("Footwork" + (" (done)" if has_flag("footwork_drill_done") else ""), func() -> void: _start_drill("footwork")),
		_choice("Timing" + (" (done)" if has_flag("timing_drill_done") else ""), func() -> void: _start_drill("timing")),
		_choice("Not now", Callable()),
	])

## A teacher's drills on the flight from Skamp (SKAMP_FLIGHT_DRILLS), as often
## as the player likes.
func _talk_to_skamp_teacher(teacher: String) -> void:
	var speaker := "Davor" if teacher == "davor" else "Donat"
	if training.running():
		_tell(speaker, "Stopping? Rest, then. We go again when you're ready.", [
			_choice("Stop the drill", _stop_drill),
			_choice("Keep going", Callable()),
		])
		return
	var choices := []
	for id: String in SKAMP_FLIGHT_DRILLS[teacher]:
		choices.append(_choice(String(DRILL_NAMES.get(id, id)) + (" (done)" if drill_done(id) else ""), func() -> void: _start_drill(id)))
	choices.append(_choice("Not now", Callable()))
	var line := "Opto. Your powers, done properly. You'll be in his body for these. Which first?" if teacher == "davor" else "Three clean ones, copy doing the work. Ready?"
	_tell(speaker, line, choices)

## Once, when the flight from Skamp starts.
func _skamp_flight_intro() -> void:
	if skamp_flight_flag("seen") or flight() != "skamp":
		return
	set_skamp_flight_flag("seen")
	_scene([
		_line("", "Skamp drops away behind the Lasta: red roofs, then a red smudge on the sea, then nothing."),
		_line("Veki", "A few hours to Smokva. And the figs are mine. Dalibor said so."),
		_line("Davor", "Opto. Those powers of yours are strong, and you use them like a hammer. One ring for everything, and a shield that stays where you drop it."),
		_line("Opto", "A week ago I didn't know I had them."),
		_line("Davor", "Then we use the hours. Up on the top deck. Veki, I'll need you up there too, for a little while."),
		_line("Veki", "Me? I fly the ship."),
		_line("Davor", "In the current she flies herself. You told me so."),
		_line("Donat", "And I get to shoot at the pilot? Best flight ever."),
	])

## The drills are on the top deck: the party goes up the ladder first.
func _start_drill(id: String) -> void:
	if area() != "deck":
		move_player(marker("deck_entry"))
	training.start(id)
	var lines := {
		"evade": "I'll swing at you. When the red arc shows, press C and let it go through you.",
		"combo": "Stand at the dummy and press X. All three strikes have to land.",
		"footwork": "Rings, one after another. Get to each before it goes out.",
		"timing": "Watch the dummy. When it glows, strike. Not before.",
		"moving_shield": "Shift for the shield. It walks with you now. Take Veki to the far ring; Donat will be shooting at her.",
		"two_rings": "One straw man close: the Small Ring, Space. Three further out: the Large Ring, X.",
		"golden_armor": "I'll swing at you. When the red arc shows, C, and your armor turns gold. Not before.",
		"repeat": "Hit the dummy, Z, then walk off. Let the copy land it.",
	}
	var teacher: Node2D = party_donat if teacher_of(id) == "donat" else party_davor
	_bark(teacher, lines[id])

func _stop_drill() -> void:
	training.stop()
	_sync_party_holds()
	_refresh_status()

## After a drill the teachers follow the player again.
func _sync_party_holds() -> void:
	for companion: RaidSoldier in [party_donat, party_davor, party_opto]:
		if is_instance_valid(companion):
			companion.set_order("follow")

func _on_drill_finished(id: String) -> void:
	if not drill_done(id):
		GameState.defeated_persistent_enemies.append(drill_flag(id))
		GameState.military_changed.emit()
	_sync_party_holds()
	if id in skamp_flight_drills():
		party.select(0)
		_refresh_status()
		_skamp_drill_finished(id)
		return
	_refresh_status()
	if id in DONAT_DRILLS and drills_done(DONAT_DRILLS) and not has_flag("donat_lessons_done"):
		set_flag("donat_lessons_done")
		_scene([
			_line("Donat", "Evade and Combo. That's Glitching I. Don't let it go to your head."),
			_line("Donat", "Level twelve, near enough. A month ago you couldn't hit a Parrot."),
		])
	elif id in DAVOR_DRILLS and drills_done(DAVOR_DRILLS) and GameState.complete_davor_drills():
		_scene([
			_line("Davor", "That's it. Your feet are quicker, and your blade comes back faster."),
			_line("Davor", "And you'll last longer when it goes wrong. It always goes wrong."),
		], func() -> void: GameState.notify("Davor's drills: +%d max health, %d%% faster on your feet, %d%% quicker attacks." % [GameData.DAVOR_DRILL_HEALTH, roundi((GameData.DAVOR_DRILL_SPEED_SCALE - 1.0) * 100.0), roundi((GameData.DAVOR_DRILL_ATTACK_SPEED_SCALE - 1.0) * 100.0)]))
	else:
		_tell("Donat" if id in DONAT_DRILLS else "Davor", "Done. Another, or rest?")

## After a drill on the flight from Skamp. The last of Davor's gives Opto his
## trained powers; Donat's teaches the MC Repeat.
func _skamp_drill_finished(id: String) -> void:
	if id == "repeat":
		GameState.learn_glitch_move("repeat")
		_scene([
			_line("Donat", "That's Repeat. Hit, Z, walk away. It's rude and it works."),
			_line("Davor", "Don't let him teach you anything else today. One of him is plenty."),
		], func() -> void: GameState.notify("You learned Repeat (Z): right after an attack, a copy of you makes it again %.1f s later. Costs %d glitch." % [float(GameData.GLITCH.repeat_delay), int(GameData.GLITCH.repeat_cost)]))
		return
	if drills_done(SKAMP_FLIGHT_DRILLS["davor"]) and not OptoFighter.trained():
		GameState.defeated_persistent_enemies.append(OptoFighter.TRAINED_FLAG)
		GameState.military_changed.emit()
		var lines := [
			_line("Davor", "That's enough for one flight. Small ring for one, large for a crowd, the shield goes where you go, and the gold when the blade comes."),
			_line("Opto", "My arms feel like wet rope."),
			_line("Davor", "They will for a day. Then they won't."),
		]
		if GameState.defeated_persistent_enemies.has(LastaTraining.FATHER_FLAG):
			lines.append_array([
				_line("Opto", "You said my father did the same thing. With the armor."),
				_line("Davor", "I did. Go and get some sleep, Opto."),
			])
		_scene(lines, func() -> void:
			GameState.notify("Opto's training: Space Small Ring, X Large Ring, Shift a shield that moves with him, C Golden Armor."))
		return
	_tell("Donat" if teacher_of(id) == "donat" else "Davor", "Done. Another, or rest?")

## The first time the Lasta is back from Bavarin.
func _welcome_back() -> void:
	if has_flag("back_seen"):
		return
	set_flag("back_seen")
	_scene([
		_line("", "The Lasta settles on the pad in front of Krešo's bar, still smoking a little from Bavarin."),
		_line("Veki", "Home. Well, Krešo's. Close enough."),
		_line("Davor", "Smokva. I haven't been here in years. Is Krešo still pouring the same terrible wine?"),
		_line("Donat", "Worse. And I'll drink it anyway, after the week I've had."),
		_line("", "In the bar door, Krešo is waving at you with both arms, then looking over his shoulder, then waving again."),
	])

func talk_to_davor() -> void:
	if in_flight():
		_talk_to_davor_in_flight()
		return
	_tell("Davor", next_line("davor", [
		"Martin will lick his wounds and come back. Let him. We'll be here.",
		"Krešo still has that photo up? He never could throw anything away.",
		"Thank you for coming for me. I mean it. Don't make it a habit, though.",
	]))

## Puts Donat and the Parrots where the finished story steps leave them.
func _sync_story() -> void:
	if donat != null:
		donat.visible = true
		donat.global_position = marker("veki_post") + Vector2(40, 8) if has_flag("donat_joined") else place("donat_seat")
		donat.z_index = 100 + int(donat.global_position.y)
	if donat != null:
		# Back from Bavarin, Donat walks with the party (party_donat) instead.
		var away := back_from_bavarin()
		donat.visible = not away
		if away and donat.is_in_group("interactable"):
			donat.remove_from_group("interactable")
		elif not away and not donat.is_in_group("interactable"):
			donat.add_to_group("interactable")
	for id: String in PARROTS:
		if has_flag("parrots_beaten") and hackers.has(id):
			hackers[id].queue_free()
			hackers.erase(id)
	for id: String in hackers:
		hackers[id].visible = true
		if hackers[id].held:
			hackers[id].release()

func talk_to_opto() -> void:
	if flight() == "skamp":
		_tell("Opto", next_line("opto_flight", [
			"I've never been off Skamp. The sea looks the same from up here. Bigger.",
			"Dad packed six jars of figs. Veki has found all six.",
			"Davor says I fight like a hammer. I mend nets. Nets don't fight back.",
		]))
		return
	_tell("Opto", next_line("opto", [
		"So this is Krešo's bar. Dad said never to drink anything here that's blue.",
		"Everything is purple here. Even the floor. Is that the Parrots' doing?",
		"I promised Dad I'd write. Does Smokva have a post office? Does anywhere?",
	]))

func talk_to_donat() -> void:
	if in_flight():
		_talk_to_donat_in_flight()
	elif back_from_bavarin():
		_tell("Donat", next_line("donat_back", [
			"Your friend Davor snores. Did you know that? The whole flight.",
			"Martin's ships are scrap and his face was worth the trip. Now leave me alone with my drink.",
		]))
	elif has_flag("donat_joined"):
		_tell("Donat", "Bavarin. Tell your pilot to hurry. And don't stand so close to me.")
	elif has_flag("parrots_beaten"):
		_tell("Donat", "You owe me a duel. In the yard, in my own body, so it's fair. Ready?", [
			_choice("Ready", start_duel),
			_choice("Not yet", Callable()),
		])
	elif has_flag("asked_ship"):
		confront_parrots()
	else:
		_tell("Donat", next_line("donat", DONAT_LINES))

## Fivecap stops the player on the way, then the Parrots step in.
func confront_parrots() -> void:
	_gather_at_donat()
	var lines := []
	if not has_flag("fivecap_met"):
		set_flag("fivecap_met")
		lines.append_array([
			_line("Fivecap", "Hold on. Who are you? Never seen you around."),
			_line("You", "Just passing through."),
			_line("Fivecap", "Nobody passes through Smokva. There's nothing to pass through to. (He whistles at the next table.) Luster! Look who's here."),
		])
	lines.append_array([
		_line("You", "Krešo says you ran into a Republic ship."),
		_line("Donat", "Republic ship? Maybe. Why would I tell you?"),
		_line("", "Three hackers come over and stand round the table. Each wears a purple feather: in Puffa's spikes, in Luster's chandelier, on Ruff's collar."),
	])
	var choices := []
	if killed_roko():
		lines.append_array([
			_line("Luster", "I know that face. Are you the guy who killed Roko?"),
			_line("Ruff", "It is, darling. Look at the eyes. Nobody forgets those eyes."),
			_line("Luster", "Julius wants to talk to you. Now."),
		])
		choices = [
			_choice("I'm not going anywhere with you.", _parrots_refused),
			_choice("Fine. Take me to Julius.", _parrots_trap),
		]
	else:
		lines.append_array([
			_line("Luster", "Easy, Donat. This one's ours. We're the Purple Parrots; we work for Julius."),
			_line("Luster", "And Julius has a proposition for you."),
			_line("Puffa", "Mmf."),
		])
		choices = [
			_choice("I don't work for Julius.", _parrots_refused),
			_choice("What kind of proposition?", _parrots_trap),
		]
	_scene(lines, Callable(), choices)

func _parrots_refused() -> void:
	_scene([
		_line("Luster", "Wrong answer. Julius said to bring you either way."),
		_line("Ruff", "He did say either way, darling."),
	], _donat_stays_out)

func _parrots_trap() -> void:
	_scene([
		_line("Luster", "The kind where you come with us, and Julius decides whether you come back."),
		_line("Ruff", "Hands where we can see them, darling."),
		_line("Puffa", "(He zips his jacket all the way up and cracks his knuckles.) Mmmf."),
	], _donat_stays_out)

## Donat wants no part of it; he goes out only to watch.
func _donat_stays_out() -> void:
	_scene([
		_line("Luster", "Stay out of it, Donat. This is Julius's business."),
		_line("Donat", "Not my table, not my problem. (He doesn't get up.) Don't bleed on my chips."),
		_line("Krešo", "Not in my bar! Outside! All of you! Who pays for the chairs? Not me!"),
		_line("", "Everyone spills out into the yard. Donat comes too, only to watch, with his bag of chips."),
	], start_parrot_fight)

## The Parrots, Donat and the player who have been at his table.
func _gather_at_donat() -> void:
	var seat := place("donat_seat")
	var around := [Vector2(-28, 22), Vector2(0, 30), Vector2(28, 22), Vector2(-44, 4)]
	var ids := ["big_puffer", "chandelier", "fur_ruff", "cap_stack"]
	for i in ids.size():
		if hackers.has(ids[i]):
			hackers[ids[i]].hold_at(_walkable(seat + around[i]))

func _walkable(at: Vector2) -> Vector2:
	var spot := tiled_loader.nearest_walkable_position(at)
	return spot if spot.is_finite() else at

## Everyone goes out to the yard: the player across from the Parrots, Donat
## among the five watchers. The player and Donat switch bodies, and once the
## scene is over the Parrots attack (_parrots_enter).
func start_parrot_fight() -> bool:
	if parrot_fight_active or yard_standoff or has_flag("parrots_beaten"):
		return false
	_end_fights()
	yard_standoff = true
	_fight_ending = false
	var door := marker("bar_door")
	move_player(_walkable(door + FIGHT_PLAYER))
	donat.visible = false
	donat_fighter = DonatFighter.new()
	donat_fighter.name = "DonatFighter"
	donat_fighter.configure("donat", "Donat", ART + "donat.png", _walkable(door + FIGHT_DONAT_WATCH), "sword", 1, self)
	donat_fighter.max_health = 320
	donat_fighter.health = 320
	donat_fighter.armor = 3
	donat_fighter.speed = 92.0
	donat_fighter.strike_damage = int(GameData.enemy("donat_duel").get("damage", 28))
	donat_fighter.strike_cooldown = 1.1
	donat_fighter.get_up_seconds = 5.0
	actors_root.add_child(donat_fighter)
	donat_fighter.set_order("attack")
	donat_fighter.facing = (player.global_position - donat_fighter.global_position).normalized()
	var i := 0
	for id: String in PARROTS:
		if hackers.has(id):
			hackers[id].visible = true
			hackers[id].hold_at(_walkable(door + FIGHT_PARROTS[i]))
		i += 1
	var watch := 0
	for id: String in hackers:
		if PARROTS.has(id):
			continue
		hackers[id].hold_at(place(WATCH_PLACES[watch % WATCH_PLACES.size()]))
		watch += 1
	_set_switched(true)
	screen_flash(Color(1, 1, 1, 0.9), 0.7, 0.15)
	var lines := []
	if not has_flag("switched_once"):
		set_flag("switched_once")
		lines = [
			_line("", "Luster raises his hand. Something in you snaps. A white flash."),
			_line("", "You are standing among the watchers, holding a bag of chips. Over there, your own body stares back at you."),
			_line("Donat", "...Why am I over there? Why do my arms feel like wet bread?"),
			_line("You", "I didn't do anything!"),
			_line("Luster", "Don't care. Julius wants that face. Get the face."),
			_line("Donat", "That's MY— no. That's your face. Ugh. Fine! If you get a scratch on my body, you're dead."),
		]
	else:
		lines = [
			_line("", "Another white flash. You're holding the chips again."),
			_line("Donat", "Whose fault was that? Don't answer. Again."),
		]
	_scene(lines, _parrots_enter)
	_refresh_status()
	return true

## The Parrots step forward from where they stood in the scene and the fight begins.
func _parrots_enter() -> void:
	if not yard_standoff or not is_instance_valid(donat_fighter):
		return
	yard_standoff = false
	parrot_fight_active = true
	var door := marker("bar_door")
	var i := 0
	for id: String in PARROTS:
		var at := _walkable(door + FIGHT_PARROTS[i])
		if hackers.has(id):
			at = hackers[id].global_position
			hackers[id].visible = false
		var enemy := SmokvaBrawler.new()
		var stable_id := "story_smokva_" + String(PARROTS[id]["enemy"])
		enemy.name = stable_id
		enemy.configure(String(PARROTS[id]["enemy"]), ART + String(PARROTS[id]["art"]), at, stable_id)
		enemy.relentless = true
		actors_root.add_child(enemy)
		_parrots.append(enemy)
		i += 1
	switch_time = SWITCH_SECONDS
	GameState.notify("Fight the Purple Parrots in Donat's body. Watch for their tricks.")
	_refresh_status()

# ---------- the body switch ----------

## Puts the player in Donat's body (`on`) or back in their own. Both bodies
## stop where they are, the camera follows the player, and the next switch is
## SWITCH_SECONDS away.
func _set_switched(on: bool) -> void:
	bodies_switched = on and is_instance_valid(donat_fighter)
	_stop_flicker()
	if is_instance_valid(donat_fighter):
		donat_fighter.controlled = bodies_switched
		donat_fighter.velocity = Vector2.ZERO
	if player != null:
		player.velocity = Vector2.ZERO
	_camera_on(donat_fighter if bodies_switched else player)
	switch_time = SWITCH_SECONDS
	_body_path = PackedVector2Array()
	_body_repath = 0.0
	_refresh_status()

## A switch in the middle of the fight: a white flash, and Donat complains
## from whichever body he is in now.
func switch_bodies() -> void:
	_set_switched(not bodies_switched)
	_switch_count += 1
	screen_flash(Color(1, 1, 1, 0.8), 0.4)
	_bark(player if bodies_switched else donat_fighter, String(SWITCH_BARKS[(_switch_count - 1) % SWITCH_BARKS.size()]))

## Counts down to the next switch. Both bodies flicker for the last
## SWITCH_WARN_SECONDS, and the switch waits while Donat's body is down.
func _tick_body_switch(delta: float) -> void:
	if not is_instance_valid(donat_fighter):
		return
	switch_time = maxf(0.0, switch_time - delta)
	if switch_time <= SWITCH_WARN_SECONDS and _flicker == null:
		_flicker = create_tween().set_loops()
		var bright := Color(1.9, 1.9, 2.2)
		_flicker.tween_property(player, "modulate", bright, 0.12)
		_flicker.parallel().tween_property(donat_fighter, "modulate", bright, 0.12)
		_flicker.tween_property(player, "modulate", Color.WHITE, 0.12)
		_flicker.parallel().tween_property(donat_fighter, "modulate", Color.WHITE, 0.12)
	if switch_time <= 0.0 and not donat_fighter.down:
		switch_bodies()

func _stop_flicker() -> void:
	if _flicker != null:
		_flicker.kill()
		_flicker = null
	for body: Node2D in [player, donat_fighter]:
		if is_instance_valid(body):
			body.modulate = Color.WHITE

func _camera_on(body: Node2D) -> void:
	if _camera == null or not is_instance_valid(body) or _camera.get_parent() == body:
		return
	_camera.reparent(body)
	_camera.position = Vector2(0, -24)
	_camera.make_current()
	refresh_camera()

## A line Donat shouts over `body`, rising and fading.
func _bark(body: Node2D, text: String) -> Label:
	if not is_instance_valid(body):
		return null
	var old := body.get_node_or_null("Bark")
	if old != null:
		old.free()
	var label := Label.new()
	label.name = "Bark"
	label.text = text
	label.position = Vector2(-60, -48)
	label.size = Vector2(120, 14)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.z_index = 50
	label.add_theme_font_size_override("font_size", 8)
	label.add_theme_color_override("font_color", Color("ffe680"))
	label.add_theme_color_override("font_shadow_color", Color("1c1730"))
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 1)
	body.add_child(label)
	var tween := label.create_tween()
	tween.tween_property(label, "position:y", -60.0, 1.6)
	tween.parallel().tween_property(label, "modulate:a", 0.0, 1.6).set_delay(0.8)
	tween.tween_callback(label.queue_free)
	return label

## While the bodies are switched the player's movement keys and attack move
## Donat's body (DonatFighter.controlled), and Donat drives the player's body.
func controlled_actor() -> CharacterBody2D:
	if bodies_switched and is_instance_valid(donat_fighter):
		return donat_fighter
	if party != null:
		return party.controlled_actor()
	return super.controlled_actor()

func party_leader() -> Node2D:
	return party.controlled_actor() if party != null else player

func attack_as(actor: CharacterBody2D) -> void:
	if actor == donat_fighter and is_instance_valid(donat_fighter):
		donat_fighter._strike(null)
		return
	if party != null and party.attack_as(actor):
		return
	super.attack_as(actor)

## 1, 2, 3 and Q, R, T for the party after Bavarin (TravelParty).
func _unhandled_input(event: InputEvent) -> void:
	if party != null and player != null and not player.ui_is_open() and not get_tree().paused and not bar_game_open():
		if party.handle_input(event):
			get_viewport().set_input_as_handled()
			_refresh_status()
			return
	super._unhandled_input(event)

## Donat in the player's body: he walks to the nearest Parrot and hits it with
## the player's weapon. With a bow he lines up with it first, since arrows fly
## straight along the way the body faces.
func drive_player_body(body: Player, delta: float) -> bool:
	if not bodies_switched:
		return party != null and party.drive_player_body(body, delta)
	body.velocity = Vector2.ZERO
	if body.ui_is_open() or get_tree().paused:
		return true
	var target := nearest_hostile(body.global_position, INF)
	if target == null:
		return true
	var weapon := GameState.weapon_definition()
	var reach := float(weapon.get("reach", 24.0))
	var ranged := bool(weapon.get("ranged", false))
	var offset := target.global_position - body.global_position
	var goal := target.global_position
	if ranged:
		var line := _cardinal(offset)
		var across := absf(offset.dot(line.orthogonal()))
		if offset.length() <= reach * 0.8 and across <= 6.0:
			face_actor(body, offset)
			body._attack(target)
			return true
		goal = target.global_position - line * minf(offset.length(), reach * 0.6)
	elif offset.length() <= reach * 0.9:
		face_actor(body, offset)
		body._attack(target)
		return true
	_body_repath -= delta
	if _body_repath <= 0.0 or _body_path_index >= _body_path.size():
		_body_path = tiled_loader.get_walk_path(body.global_position, goal)
		_body_path_index = 1 if _body_path.size() > 1 else 0
		_body_repath = BODY_REPATH_SECONDS
	while _body_path_index < _body_path.size() and body.global_position.distance_to(_body_path[_body_path_index]) < 4.0:
		_body_path_index += 1
	var next := _body_path[_body_path_index] if _body_path_index < _body_path.size() else goal
	var direction := next - body.global_position
	if direction.length() < 1.0:
		return true
	face_actor(body, direction)
	body.velocity = direction.normalized() * Player.SPEED
	body.move_and_slide()
	return true

## Shows the story text again, for a count of Parrots or seconds that changed.
func _refresh_status() -> void:
	var ui := _ui()
	if ui != null:
		ui.refresh_location()

func _physics_process(delta: float) -> void:
	_watch_kizaru_fog()
	_watch_kizaru_bridge()
	_watch_dvornik_yard()
	if turtle_fight_active and not get_tree().paused:
		var ui := _ui()
		if ui == null or not ui.scene_playing():
			_slide_on_ice(delta)
			_direct_turtles(delta)
	if parrot_fight_active and not _fight_ending:
		var standing := _parrots.size()
		_parrots = _parrots.filter(func(enemy) -> bool: return is_instance_valid(enemy) and (enemy as Enemy).health > 0)
		if _parrots.is_empty():
			parrots_beaten()
		else:
			if _parrots.size() != standing:
				_refresh_status()
			_pass_parrot_turns(delta)
			_tick_body_switch(delta)
	if duel_active and not _fight_ending:
		if is_instance_valid(donat_duel) and donat_duel.health <= int(donat_duel.max_health * DUEL_GUARD_SHARE):
			end_duel("guard")

## One Parrot at a time goes for the player; the other two fight Donat, or,
## while he is down, circle the player and wait. The turn goes round every
## PARROT_TURN_SECONDS, or at once when the Parrot whose turn it is goes down.
## Luster calls the turns while he is standing; the last Parrot left always
## goes for the player. Ruff's decoy does what Ruff does.
func _pass_parrot_turns(delta: float) -> void:
	_parrot_turn_time -= delta
	var current := _parrots.find(parrot_turn) if is_instance_valid(parrot_turn) else -1
	if _parrot_turn_time <= 0.0 or current == -1:
		var next: SmokvaBrawler = _parrots[(current + 1) % _parrots.size()]
		parrot_turn = next
		_parrot_turn_time = PARROT_TURN_SECONDS
		if _parrots.size() > 1:
			var caller: SmokvaBrawler = next
			for enemy: SmokvaBrawler in _parrots:
				if enemy.enemy_id == "parrot_luster":
					caller = enemy
			caller.shout("My turn!" if caller == next else "%s, now!" % next.definition.get("name", ""))
	var standing_donat: Node2D = donat_fighter if is_instance_valid(donat_fighter) and donat_fighter.is_in_group("party_target") else null
	for enemy: SmokvaBrawler in _parrots:
		var turn := enemy == parrot_turn
		var target: Node2D = player if turn else standing_donat
		enemy.focus_target = target
		enemy.pressing = target != null
		if is_instance_valid(enemy.decoy):
			enemy.decoy.focus_target = target
			enemy.decoy.pressing = enemy.pressing

## A hit that would knock the player out ends the round instead: in the fight
## with the Parrots Krešo wakes them and they go again; in the duel Donat wins.
func _on_health_changed(health: int, max_health: int) -> void:
	if dvornik_duel_active and not _dvornik_ending and health <= 0:
		GameState.health = 1
		GameState.health_changed.emit.call_deferred(1, max_health)
		_dvornik_ending = true
		_dvornik_duel_lost.call_deferred()
		return
	if kizaru_fight_active and not _kizaru_ending and health <= 0:
		GameState.health = 1
		GameState.health_changed.emit.call_deferred(1, max_health)
		_kizaru_ending = true
		_kizaru_fight_lost.call_deferred()
		return
	if turtle_fight_active and not _turtles_ending and health <= 0:
		GameState.health = 1
		GameState.health_changed.emit.call_deferred(1, max_health)
		_turtles_ending = true
		_turtle_fight_lost.call_deferred()
		return
	if (not parrot_fight_active and not duel_active) or _fight_ending or health > 0:
		return
	GameState.health = 1
	GameState.health_changed.emit.call_deferred(1, max_health)
	_fight_ending = true
	if parrot_fight_active:
		call_deferred("_parrots_win")
	else:
		call_deferred("end_duel", "down")

func _parrots_win() -> void:
	_end_fights()
	_scene([
		_line("", "The yard spins and goes dark. Then a bucket of cold water hits you in the face."),
		_line("Krešo", "Up! Up! I've got money on you. Not much. Some."),
		_line("", "You are back in your own body, soaking wet. Across the yard the Parrots are catching their breath."),
	], func() -> void:
		GameState.restore_health()
		start_parrot_fight())

func parrots_beaten() -> void:
	set_flag("parrots_beaten")
	var at := donat_fighter.global_position if is_instance_valid(donat_fighter) else marker("bar_door") + FIGHT_DONAT
	_end_fights()
	screen_flash(Color(1, 1, 1, 0.8), 0.5)
	_sync_story()
	donat.visible = true
	donat.global_position = at
	_scene([
		_line("", "Luster pulls himself up by the fence, his chandelier hanging off one ear."),
		_line("Luster", "Julius will hear about this. Julius hears about everything."),
		_line("", "The three Parrots limp over the bridge to the landing pad. A minute later a little purple ship lifts off the far side of the rock."),
		_line("", "A last white flash, and you are back in your own body. This time it stays that way."),
		_line("Donat", "Never. Do that. Again."),
		_line("Donat", "(He checks his hands, front and back.) You owe me. Duel. Now. In my own body, so it's fair."),
	], Callable(), [
		_choice("Let's go", start_duel),
		_choice("Not yet", func() -> void:
			_sync_story()
			GameState.notify("Talk to Donat at his table when you're ready for the duel.")),
	])

## Donat against the player in the yard. Losing does not stop the story.
func start_duel() -> bool:
	if duel_active or not has_flag("parrots_beaten") or has_flag("donat_joined"):
		return false
	_end_fights()
	duel_active = true
	_fight_ending = false
	var door := marker("bar_door")
	move_player(_walkable(door + FIGHT_PLAYER + Vector2(0, 40)))
	donat.visible = false
	donat_duel = SmokvaBrawler.new()
	donat_duel.name = "story_smokva_donat_duel"
	donat_duel.configure("donat_duel", ART + "donat.png", _walkable(door + FIGHT_PARROTS[1]), "story_smokva_donat_duel")
	donat_duel.relentless = true
	actors_root.add_child(donat_duel)
	GameState.notify("Duel with Donat. Bring him down to half of his health.")
	_refresh_status()
	return true

## Ends the duel: "guard" when the player broke Donat's guard, "down" when Donat won. He joins either way.
func end_duel(how: String) -> void:
	if not duel_active:
		return
	var at := donat_duel.global_position if is_instance_valid(donat_duel) else marker("bar_door")
	_end_fights()
	set_flag("donat_joined")
	donat.visible = true
	donat.global_position = at
	var lines := []
	match how:
		"guard":
			lines = [
				_line("", "Your blow knocks Donat's blade wide, and for a moment he is wide open."),
				_line("Donat", "(He stares at his blade.) Lucky. That was luck. ...Fine. It wasn't luck."),
			]
		_:
			GameState.restore_health()
			lines = [
				_line("", "You land on your back in the grass. Donat's blade stops a finger's width from your nose."),
				_line("Donat", "Got you. In my own body, the way it should be."),
			]
	lines.append_array([
		_line("You", "The Republic ship."),
		_line("Donat", "(He sighs.) Navy hull, gold stripe, guns on the nose. I flew up for a closer look and they nearly shot my wing off."),
		_line("Donat", "It went to Bavarin. A Republic base. Nobody goes there on purpose."),
		_line("You", "I'm going there. They took someone from me."),
		_line("Donat", "Then I'm coming."),
		_line("Donat", "Not because I like you. If that happens again, I want to be close enough to punch you. In your own face."),
	])
	_scene(lines, func() -> void:
		_sync_story()
		GameState.notify("Donat joined you. He waits by the Lasta."))

## Clears both fights away without deciding anything; used between rounds and on load.
func _end_fights() -> void:
	# The camera goes back to the player's body before Donat's is freed.
	_set_switched(false)
	yard_standoff = false
	for enemy in _parrots:
		if is_instance_valid(enemy):
			if is_instance_valid(enemy.decoy):
				enemy.decoy.queue_free()
			enemy.queue_free()
	_parrots.clear()
	parrot_turn = null
	_parrot_turn_time = 0.0
	for node in [donat_fighter, donat_duel]:
		if is_instance_valid(node):
			node.queue_free()
	donat_fighter = null
	donat_duel = null
	for node in actors_root.get_children():
		if node is Projectile or node is SlashArc:
			node.queue_free()
	parrot_fight_active = false
	duel_active = false
	_refresh_status()

# ---------- the landing and the duel with Dvornik ----------

## Where the damaged Istrator ship stands on the pad (the Lasta's usual place),
## and how far above her place the Lasta hovers while it is there.
const KIZARU_PAD_AT := Vector2(34, 266)
const LASTA_HOVER := Vector2(0, -92)
## Where the companions and Krešo stand on the hovering Lasta's top deck, in
## the Lasta sprite's pixels, by the bottom middle of each figure.
const LASTA_WATCHERS := {"donat": Vector2(56, 17), "davor": Vector2(78, 17), "opto": Vector2(100, 17), "kreso": Vector2(120, 17)}
## The duel in the yard: Dvornik, the MC, the mud and the soldiers who watch.
const DVORNIK_AT := Vector2(650, 420)
const DVORNIK_MC_AT := Vector2(500, 400)
const DVORNIK_MUD := [Vector2(560, 470), Vector2(730, 440), Vector2(610, 340)]
const DVORNIK_MUD_RADIUS := 16.0
## In the duel, before the MC knows Phase Strike, the blow after this many
## turned by Dvornik's plate glitches through it (Dvornik.phase_through_after).
const PHASE_FOUND_AFTER := 3
const DVORNIK_SOLDIERS := [Vector2(440, 300), Vector2(436, 470), Vector2(560, 530), Vector2(700, 520), Vector2(850, 430), Vector2(770, 270)]
## Where his launch comes down at the end: the rock south of the bridge.
const DVORNIK_LAUNCH_AT := Vector2(250, 470)

var dvornik: Dvornik
var dvornik_duel_active := false
var _dvornik_ending := false
var kizaru_pad_sprite: Sprite2D
var _dvornik_idle: Sprite2D
var _yard_soldiers: Array[Sprite2D] = []
var _lasta_watchers: Node2D
var _hover_tween: Tween
## True while the companions are up on the hovering Lasta, out of play.
var _companions_aboard := false
## The tweens and figures of the end (Dvornik leaving, the Lasta landing),
## which a load takes away.
var _dvornik_end_tweens: Array[Tween] = []
var _dvornik_end_nodes: Array[Node] = []

## True from the landing until Dvornik is beaten: the Istrator ship stands on
## the pad, the Lasta hovers over it, and Dvornik waits in the yard.
func dvornik_waiting() -> bool:
	return has_flag("kizaru_landed") and not has_flag("dvornik_beaten")

## Veki lowers the Istrator ship onto the pad on the hook's chain. The Lasta
## stays in the air, and the MC jumps down alone; the others watch from her.
## The flight from Skamp ends here.
func land_kizaru_ship() -> void:
	if has_flag("kizaru_landed") or not skamp_flight_flag("kizaru_admins_beaten"):
		return
	training.stop()
	_end_kizaru_fight()
	for admin in kizaru_admins:
		if is_instance_valid(admin):
			admin.queue_free()
	kizaru_admins.clear()
	set_skamp_flight_flag("done")
	set_flag("kizaru_landed")
	if party != null:
		party.select(0)
	move_player(_walkable(marker("arrival")))
	_sync_veki()
	_sync_landing()
	_sync_kizaru_hostage()
	refresh_camera()
	_refresh_status()
	var lines := [
		_line("", "Veki lets the chain out a link at a time. The Istrator ship sinks onto Smokva's pad with a long groan, smoke rolling from its stern and gold plates hanging loose."),
		_line("", "The chain drops free. The Lasta stays in the air over the pad, her drive humming, her ramp hanging down."),
		_line("Veki", "I'm not landing next to that. If it goes up, I want to be up here."),
		_line("Davor", "Dvornik is in the yard. He'll want you alone; that's how the Istrators fight. Go on. We'll be watching."),
		_line("Donat", "If you lose, I'm telling everyone."),
		_line("Opto", "I'll keep a ring ready. Up here. Where it's no use at all."),
		_line("Krešo", "Mind my tables! Each one is worth more than your ship!"),
		_line("", "You jump from the ramp and land on the rock beside the wrecked ship. Across the bridge, in the middle of Krešo's yard, a man in gold armor is wiping a crossbow bolt with a white cloth."),
		_line("Dvornik", "(Without looking up.) Just you? How economical."),
	]
	if not is_instance_valid(party_opto):
		lines.remove_at(5)
	_scene(lines, func() -> void:
		GameState.notify("Cross the bridge into the yard. Dvornik is waiting there, and you fight him alone."))

## The pad, the Lasta, Veki, Krešo, the companions and the yard for the step
## of the story: the wreck on the pad and the Lasta hovering over it from the
## landing until Dvornik leaves.
func _sync_landing() -> void:
	var waiting := dvornik_waiting()
	if waiting and not is_instance_valid(kizaru_pad_sprite):
		kizaru_pad_sprite = _sprite_at(ART + "kizaru_ship_side_damaged.png", KIZARU_PAD_AT, 1.0, KIZARU_PAD_AT.y + 108.0)
		kizaru_pad_sprite.name = "KizaruShipOnPad"
	elif not waiting and is_instance_valid(kizaru_pad_sprite):
		kizaru_pad_sprite.queue_free()
		kizaru_pad_sprite = null
	if _hover_tween != null:
		_hover_tween.kill()
		_hover_tween = null
	lasta_sprite.position = LASTA_AT + (LASTA_HOVER if waiting else Vector2.ZERO)
	# Over the wreck, she is drawn in front of it.
	lasta_sprite.z_index = 100 + int(LASTA_AT.y + 112.0) + (2 if waiting else 0)
	if waiting:
		_hover_tween = lasta_sprite.create_tween().set_loops()
		_hover_tween.tween_property(lasta_sprite, "position:y", LASTA_AT.y + LASTA_HOVER.y - 2.0, 0.9).set_trans(Tween.TRANS_SINE)
		_hover_tween.tween_property(lasta_sprite, "position:y", LASTA_AT.y + LASTA_HOVER.y + 2.0, 0.9).set_trans(Tween.TRANS_SINE)
	_sync_lasta_watchers(waiting)
	if veki != null:
		veki.visible = not waiting
		if waiting and veki.is_in_group("interactable"):
			veki.remove_from_group("interactable")
		elif not waiting and not veki.is_in_group("interactable"):
			veki.add_to_group("interactable")
	if kreso_sprite != null:
		kreso_sprite.visible = not waiting
	_sync_companions_aboard(waiting)
	var idle := waiting and not dvornik_duel_active
	if idle and not is_instance_valid(_dvornik_idle):
		var at := _walkable(DVORNIK_AT)
		_dvornik_idle = _sprite_at(Dvornik.ART + "dvornik.png", at - Vector2(12, 34), 1.0, at.y)
		_dvornik_idle.name = "DvornikWaiting"
	elif not idle and is_instance_valid(_dvornik_idle):
		_dvornik_idle.queue_free()
		_dvornik_idle = null
	if waiting and _yard_soldiers.is_empty():
		for i in DVORNIK_SOLDIERS.size():
			var at: Vector2 = DVORNIK_SOLDIERS[i]
			var texture := "res://assets/art/artichoke/objects/republic_soldier%s.png" % ("" if i % 4 == 0 else "_%d" % (i % 4 + 1))
			var soldier := _sprite_at(texture, at - Vector2(8, 22), 1.0, at.y)
			soldier.name = "YardSoldier%d" % i
			# They face the middle of the yard.
			soldier.flip_h = at.x > DVORNIK_AT.x
			_yard_soldiers.append(soldier)
	elif not waiting:
		for soldier in _yard_soldiers:
			if is_instance_valid(soldier):
				soldier.queue_free()
		_yard_soldiers.clear()

## Donat, Davor, Opto and Krešo on the hovering Lasta's top deck.
func _sync_lasta_watchers(on: bool) -> void:
	if not on:
		if is_instance_valid(_lasta_watchers):
			_lasta_watchers.queue_free()
		_lasta_watchers = null
		return
	if is_instance_valid(_lasta_watchers):
		return
	_lasta_watchers = Node2D.new()
	_lasta_watchers.name = "LastaWatchers"
	lasta_sprite.add_child(_lasta_watchers)
	var art := {"donat": ART + "donat.png", "davor": "res://assets/art/engineeria/davor.png", "opto": "res://assets/art/skamp/opto.png", "kreso": ART + "kreso.png"}
	for id: String in LASTA_WATCHERS:
		if id == "opto" and not is_instance_valid(party_opto):
			continue
		var figure := Sprite2D.new()
		figure.texture = load(String(art[id])) as Texture2D
		figure.centered = false
		figure.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var foot: Vector2 = LASTA_WATCHERS[id]
		figure.position = foot - Vector2(figure.texture.get_width() / 2.0, figure.texture.get_height())
		figure.name = id.capitalize()
		_lasta_watchers.add_child(figure)

## While the Lasta hovers, the companions are aboard her: out of the world
## and out of play. Afterwards they come back down beside the player.
func _sync_companions_aboard(aboard: bool) -> void:
	if aboard == _companions_aboard or party == null:
		return
	_companions_aboard = aboard
	for companion in _companions():
		party.set_playable(companion, not aboard)
		companion.end_charm()
		companion.velocity = Vector2.ZERO
		companion.visible = not aboard
		companion.process_mode = Node.PROCESS_MODE_DISABLED if aboard else Node.PROCESS_MODE_INHERIT
		if not aboard:
			companion.revive(companion.max_health)
			companion.global_position = _walkable(player.global_position + Vector2(-18 if companion == party_donat else (18 if companion == party_davor else 0), 14 if companion != party_opto else 22))
			companion.set_order("follow")
	if aboard:
		party.select(0)

## The duel starts when the player walks into the yard past the gate.
func _watch_dvornik_yard() -> void:
	if dvornik_duel_active or not dvornik_waiting() or player == null or get_tree().paused:
		return
	var ui := _ui()
	if (ui != null and ui.scene_playing()) or area() != "yard" or controlled_actor().global_position.x < marker("gate").x:
		return
	start_dvornik_duel(not has_flag("dvornik_met"))

## The MC alone against Dvornik in the yard, with the soldiers watching from
## the fence and mud on the ground. A knockout or a load starts it again.
func start_dvornik_duel(first: bool = false) -> void:
	if not dvornik_waiting() or player == null:
		return
	_end_dvornik_duel()
	training.stop()
	dvornik_duel_active = true
	_dvornik_ending = false
	set_flag("dvornik_met")
	if party != null:
		party.select(0)
	move_player(_walkable(DVORNIK_MC_AT))
	player.glitch_meter = player.glitch_meter_max()
	dvornik = Dvornik.create(_walkable(DVORNIK_AT))
	actors_root.add_child(dvornik)
	dvornik.beaten.connect(_on_dvornik_beaten)
	if not GameState.knows_glitch_move("phase_strike"):
		dvornik.phase_through_after = PHASE_FOUND_AFTER
		dvornik.phased_through.connect(_on_phase_strike_found)
	for at: Vector2 in DVORNIK_MUD:
		Dvornik.Puddle.make(actors_root, _walkable(at), "mud", DVORNIK_MUD_RADIUS, INF)
	_sync_landing()
	refresh_camera()
	_refresh_status()
	var lines := []
	if first:
		lines = [
			_line("", "Republic soldiers stand round the yard by the fence, spears grounded. None of them moves to help him, and none of them moves to stop you."),
			_line("Dvornik", "Dvornik, Istrator of the Republic. You've met my Admins. I apologise for them. For Zvonko especially."),
			_line("Dvornik", "And look at you. Brine eyes and a tunic somebody's grandmother was buried in."),
			_line("Dvornik", "Krešo calls this yard a terrace. I'd call it a reason to wash."),
			_line("", "He loads the bolt, holds it up to the light, and wipes it once more."),
			_line("Dvornik", "My husband Ivo expects me home on Blockovia by the end of the week. Let's not keep him waiting."),
		]
	else:
		lines = [
			_line("Dvornik", "Up again? Good. I hate an unfinished job."),
			_line("", "He rests the crossbow on his shoulder and flicks a speck of dust off his gauntlet."),
		]
	_hold_dvornik_duel(true)
	_scene(lines, func() -> void:
		_hold_dvornik_duel(false)
		if first:
			GameState.notify("Each of Dvornik's powers shows a warning: a red ring where a barrel, a table or an exploding bolt lands, a gold line before his dash, five faint lines before a volley, a dotted line for the bolt that turns. Beer and mud make him stop to wipe his armor."))

## Stops or starts the duel while a scene plays.
func _hold_dvornik_duel(on: bool) -> void:
	Dvornik.hold(actors_root, on)
	for node in actors_root.get_children():
		if node is Projectile:
			node.set_physics_process(not on)

## Takes Dvornik, his rings, bolts and puddles off the map without deciding anything.
func _end_dvornik_duel() -> void:
	if is_instance_valid(dvornik):
		dvornik.queue_free()
	dvornik = null
	if actors_root != null:
		Dvornik.clear_effects(actors_root)
		for node in actors_root.get_children():
			if node is Projectile and not (node as Projectile).from_player:
				node.queue_free()
	for tween in _dvornik_end_tweens:
		if tween.is_valid():
			tween.kill()
	_dvornik_end_tweens.clear()
	for node in _dvornik_end_nodes:
		if is_instance_valid(node):
			node.queue_free()
	_dvornik_end_nodes.clear()
	dvornik_duel_active = false
	_dvornik_ending = false

## The MC's blow went through Dvornik's plate: Phase Strike is learned at once
## (a knockout or a load keeps it), then Donat shouts from the Lasta's rail.
func _on_phase_strike_found() -> void:
	if not GameState.learn_glitch_move("phase_strike"):
		return
	_phase_strike_scene.call_deferred()

func _phase_strike_scene() -> void:
	if not dvornik_duel_active or _dvornik_ending:
		GameState.notify("You learned Phase Strike: slide from Phase onto Hit." if TouchControls.wanted() else "You learned Phase Strike (G).")
		return
	_hold_dvornik_duel(true)
	_scene([
		_line("", "The blade blurs cyan for a moment and goes through the gold plate as if it weren't there."),
		_line("Donat", "(from the Lasta's rail) You went through it! Do that again!"),
		_line("Dvornik", "That... was polished this morning."),
		_line("Donat", "Put your thumb on Phase and slide it onto Hit! Don't lift it on the way. A quick tap on Phase still dodges. It eats meter, so pick your moment!" if TouchControls.wanted() else "G! Glitch the blade before the blow. It eats meter, so pick your moment!"),
	], func() -> void:
		_hold_dvornik_duel(false)
		GameState.notify(("You learned Phase Strike: slide from Phase onto Hit to strike through armor and shields; tap Phase to evade. " if TouchControls.wanted() else "You learned Phase Strike (G): the next blow in %.1f s goes through armor and shields. " % float(GameData.GLITCH.phase_seconds)) + ("Glitching II complete." if GameState.glitch_level() >= 2 else "")))

func _on_dvornik_beaten(_who: Dvornik) -> void:
	if not dvornik_duel_active or _dvornik_ending:
		return
	_dvornik_ending = true
	_dvornik_won.call_deferred()

## A knockout: the soldiers put the MC back on his feet and the duel starts again.
func _dvornik_duel_lost() -> void:
	if not dvornik_duel_active:
		return
	_hold_dvornik_duel(true)
	_scene([
		_line("", "The yard tips over and the gravel comes up to meet you."),
		_line("Dvornik", "Down. Naturally. (He steps back so nothing gets on his boots.) Somebody pick it up. I'm not touching it."),
		_line("", "Two soldiers haul you to your feet and walk you back into the yard."),
	], func() -> void:
		GameState.restore_health()
		start_dvornik_duel())

## Dvornik sits down in the gravel. The MC takes his Elite Armor, and he leaves
## in a Republic launch in his navy underclothes and white gloves. Then Veki
## drags the wreck off the pad and lands the Lasta in her usual place.
func _dvornik_won() -> void:
	_hold_dvornik_duel(true)
	set_flag("dvornik_beaten")
	GameState.add_item("elite_armor")
	# Opto's power-up after Dvornik: more health, longer shields.
	if is_instance_valid(party_opto):
		party_opto.grow_to_full_health()
		GameState.notify("Opto: +%d health while controlled (+%d autonomous); his shields last longer." % [OptoFighter.DVORNIK_HEALTH_BONUS / 2, OptoFighter.DVORNIK_HEALTH_BONUS])
	var at := dvornik.global_position if is_instance_valid(dvornik) else _walkable(DVORNIK_AT)
	_end_dvornik_duel()
	dvornik_duel_active = true
	# His figure for the end: sitting first, then standing in his underclothes.
	var figure := _sprite_at(Dvornik.ART + "dvornik_cracked_3.png", at - Vector2(12, 30), 1.0, at.y)
	figure.name = "DvornikBeaten"
	_dvornik_end_nodes.append(figure)
	figure.scale = Vector2(1.0, 0.85)
	_refresh_status()
	_scene([
		_line("", "Dvornik sits down hard in the gravel. A last gold plate slides off his shoulder and rings on the stones."),
		_line("Dvornik", "Not the face. ...You've scratched every plate I own."),
		_line("", "The soldiers by the fence look at each other, then at the sky. None of them moves."),
		_line("You", "The armor. Take it off."),
		_line("Dvornik", "It was made for me. Fitted. It will hang off you like a tent."),
		_line("", "He unbuckles it plate by plate, without hurrying, and lays each piece on a clean cloth. Underneath he wears navy underclothes. He keeps his white gloves on."),
		_line("Dvornik", "Polish it. Weekly. If Ivo hears I lost it to someone who doesn't polish, I'll never hear the end of it."),
	], func() -> void:
		figure.texture = load(Dvornik.ART + "dvornik_under.png") as Texture2D
		figure.scale = Vector2.ONE
		figure.position = at - Vector2(12, 34)
		GameState.notify("You took Dvornik's Elite Armor. Equip it from your pack.")
		_dvornik_leaves(figure, at))

func _dvornik_leaves(figure: Sprite2D, at: Vector2) -> void:
	var launch := _sprite_at(Dvornik.ART + "launch.png", DVORNIK_LAUNCH_AT - Vector2(28, 30) + Vector2(0, -120), 1.0, DVORNIK_LAUNCH_AT.y)
	launch.name = "DvornikLaunch"
	launch.modulate.a = 0.0
	_dvornik_end_nodes.append(launch)
	var tween := create_tween()
	_dvornik_end_tweens.append(tween)
	tween.tween_property(launch, "position:y", launch.position.y + 120.0, 1.2).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(launch, "modulate:a", 1.0, 0.6)
	# Through the gate, over the bridge, down to the launch.
	var route: Array[Vector2] = [marker("gate"), marker("bridge"), DVORNIK_LAUNCH_AT + Vector2(10, 0)]
	var from := at
	for point in route:
		tween.tween_property(figure, "position", point - Vector2(12, 34), from.distance_to(point) / 70.0)
		from = point
	for soldier in _yard_soldiers:
		if is_instance_valid(soldier):
			tween.parallel().tween_property(soldier, "modulate:a", 0.0, 1.0)
	tween.tween_callback(figure.queue_free)
	tween.tween_property(launch, "position", launch.position + Vector2(-60, -160), 1.4).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(launch, "modulate:a", 0.0, 1.4)
	tween.tween_callback(launch.queue_free)
	_scene([
		_line("Dvornik", "(He straightens his collar and walks out of the yard.) Soldiers. We're leaving."),
		_line("", "A small Republic launch drops out of the dust and settles on the rock past the bridge. The soldiers file out after him."),
		_line("Dvornik", "(From the hatch.) This isn't over, Brine. Next time I'll bring a bigger cloth."),
	], func() -> void:
		if tween.is_valid() and tween.is_running():
			await tween.finished
		_lasta_lands())

func _lasta_lands() -> void:
	var tween := create_tween()
	_dvornik_end_tweens.append(tween)
	if is_instance_valid(kizaru_pad_sprite):
		tween.tween_property(kizaru_pad_sprite, "position", KIZARU_PAD_AT + Vector2(-260, 30), 2.0).set_ease(Tween.EASE_IN)
		tween.parallel().tween_property(kizaru_pad_sprite, "modulate:a", 0.0, 2.0)
	if _hover_tween != null:
		_hover_tween.kill()
		_hover_tween = null
	tween.tween_property(lasta_sprite, "position", LASTA_AT, 1.5).set_ease(Tween.EASE_OUT)
	_scene([
		_line("Veki", "(Over the yard, from the Lasta.) Is he gone? Good. Hold on, I'm clearing my pad."),
		_line("", "Veki hooks the wrecked Istrator ship again and drags it off the edge of the pad. It slides away into the dust current, trailing smoke."),
		_line("", "The Lasta settles onto the pad in her usual place, and her ramp comes down."),
	], func() -> void:
		if tween.is_valid() and tween.is_running():
			await tween.finished
		_end_dvornik_duel()
		_sync_veki()
		_sync_landing()
		_refresh_status()
		var lines := [
			_line("Krešo", "My yard! Look at my yard! Who's paying for the tables? He threw my tables!"),
			_line("Davor", "Alone against an Istrator. Well fought. He had a lot to say about my age. He's not wrong, but he's not getting the last word."),
			_line("Donat", "Lucky. ...Fine. Not lucky."),
			_line("Opto", "Can I polish the armor? I'd like to see my face in it."),
		]
		if not is_instance_valid(party_opto):
			lines.remove_at(3)
		_scene(lines, _give_davor_armor))

## The MC gives Dvornik's Elite Armor to Davor, who leapt the hole that opened
## the bridge. Davor refuses at first. From then on he wears it everywhere
## (GameState.dress_davor): 6 armor, +200 health and +15 attack.
func _give_davor_armor() -> void:
	if GameState.davor_armored() or not is_instance_valid(party_davor):
		GameState.notify("Smokva is free. What comes after Dvornik is not in the game yet.")
		return
	_scene([
		_line("", "You carry the folded gold plates over to Davor and set them down at his feet."),
		_line("You", "This is yours."),
		_line("Davor", "Mine? You beat him. You took it off him. Wear it."),
		_line("You", "You leapt that hole when nobody else could, and that opened the bridge. You held the Admins while I was stuck in the brig. You deserve it more than I do."),
		_line("Davor", "I'm an old man. Gold on an old man is a waste of gold. Give it to Donat, he'd at least enjoy being looked at."),
		_line("Donat", "I would. But he's right, it's yours."),
		_line("You", "I'm not taking it back. Put it on."),
		_line("", "Davor looks at the plates for a long time. Then he picks up the breastplate and turns it over in his hands."),
		_line("Davor", "...Fine. Over my own clothes, though. I'm not dressing up like him."),
		_line("", "He buckles the breastplate on over his shirt, then the shoulder plates, the knee guards and the boots. The gold catches the light from the yard."),
		_line("Davor", "Heavier than a plank. I'll get used to it."),
	], func() -> void:
		if GameState.equipment.get("armor", "") == "elite_armor":
			GameState.equipment["armor"] = ""
			GameState.equipment_changed.emit()
		GameState.remove_item("elite_armor")
		set_flag("davor_armored")
		GameState.dress_davor(party_davor)
		GameState.notify("Davor wears the Elite Armor: 6 armor, +200 health, +15 attack.")
		GameState.notify("Smokva is free. Talk to Veki to fly to Ambar."))

