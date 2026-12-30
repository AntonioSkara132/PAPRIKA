class_name FlagshipWorld
extends GameWorld

## The boarding of Sevina's flagship, after the fleet battle over Phoenix
## (PhoenixFleetHome). The Lasta and Bojko's warship hook the crippled flagship
## and tear her hull open; the party comes in through the Lasta's breach, the
## Breecians (Malko, Štipki, Bojko, their soldiers and Dvornik, who left the
## Republic after Sevina abandoned him on Krpa) through their warship's.
##
## The map is maps/flagship.tmj (tools/build_flagship_world.py), one area per
## room, each drawn by its approved concept script. Like LastaFlightWorld this
## is a world of its own while GameState.current_planet stays "phoenix": the
## fleet battle's win sets FLAG_PREFIX + HOOKED_FLAG and asks Main for this
## world (PhoenixWorld.flagship_requested), and Main opens it for a Phoenix
## save that has the hook but not DONE_FLAG (Main.world_area). Saves keep the
## party's place in Phoenix (capture_player_position); where the boarding is
## comes from the flags.
##
## The fights are in the Ambar style (AmbarWorld): the party and its allies are
## team 0 and the Republic team 1 (AmbarTeams); a fight comes in waves; the
## allies fight on their own, but only team 1 decides a wave; a knockout never
## reloads: the fight starts again from the wave it was on; each fight won
## sets its flag and saves.
##
## The rooms (the approved flow, tools/create_flagship_interior_concept.py,
## and the user's changes of 2026-12-20):
##  1. hooked: the hook scene, then the hangar.
##  2. hangar: three waves of the flagship's crew, everyone together
##     (HANGAR_FLAG, saved). Then the squad splits (SPLIT_LINES): the KUD go
##     to wait in the armoury, the Lastans stay in the hangar.
##  The map is open from there: the hangar's two step-ladders go up to the gun
##  deck and the armoury, a door joins those two, and the armoury's blast door
##  leads to the Brain (DOORS). A room's fight starts when the party goes in,
##  and its ways out stay shut until it is won.
##  3. gun_deck: the Lastans alone: a wave of the crew, then the Gunner, the
##     Samurai and the Bosun (FlagshipAdmin) with two more. Each Admin runs
##     out of the far door at a third of his health; with them gone and the
##     crew down the deck is won (GUN_DECK_FLAG, saved).
##  4. armoury: with the KUD (Malko, Štipki, Bojko, Dvornik): its guard, then
##     the Shieldmaiden, the warden and the Fencing Master, who run likewise
##     (ARMOURY_FLAG, saved).
##  5. brain: through the blast door once both are won. Dvornik tells what the
##     Brain is (it runs the ship and her turrets); Sevina, at the top of the
##     stairs to the bridge, only talks; Dvornik turns on the Breecians (Krpa
##     was a show: he led them into her trap) and fights for her with every
##     Admin she has (Zvonko and Mladen and the six) against the Lastans and the
##     KUD at once, to the end, while
##     Miško fights too, healing her side and venting steam through the
##     grates from a hand-lever (the steam stops when he is down); Sevina
##     herself strikes through the lamp screen (CameraSpear). Won, the Brain is wrecked, the
##     guns fall silent, it saves (BRAIN_FLAG), and Sevina goes up to the bridge.
##  6. bridge: up the Brain's stairs, the MC alone (the others hold the stairs)
##     against Sevina (SevinaBoss: spear ring, phalanx, camera strike through
##     the two big screens, and from half her health the rippling spear field).
##     At a third of her health she runs to the escape pod and launches; that
##     wins it (BRIDGE_FLAG, saved), and the others come up.

const FLAGSHIP_MAP := "res://maps/flagship.tmj"
const FLAG_PREFIX := PhoenixWorld.FLAG_PREFIX
const HOOKED_FLAG := "flagship_hooked"
const HANGAR_FLAG := "flagship_hangar_won"
const GUN_DECK_FLAG := "flagship_gun_deck_won"
const ARMOURY_FLAG := "flagship_armoury_won"
const BRAIN_FLAG := "flagship_brain_won"
const BRIDGE_FLAG := "flagship_bridge_won"
## The bridge's two big screens (Sevina's camera strike) and its pod hatch, in
## the bridge's own pixels (tools/create_bridge_gpt_concept.py).
const BRIDGE_SCREENS := [Vector2(56, 118), Vector2(504, 118)]
const BRIDGE_HATCH := Vector2(480, 262)
const POD_ART := "res://assets/art/flagship/sevina/escape_pod.png"
const POD_LAUNCH_ART := "res://assets/art/flagship/sevina/escape_pod_launch.png"
const SEVINA_ART := "res://assets/art/republic/sevina.png"
const MISKO_ART := "res://assets/art/republic/clerk_admin.png"
## Miško at the lever bank, in the Brain's own pixels (he cannot be reached).
const MISKO_AT := Vector2(280, 104)
## The Brain's steam: every STEAM_EVERY seconds Miško vents two of its grates
## (GRATES, the Brain's own pixels, as tools/create_brain_gpt_concept.py has them): a ring for STEAM_WARN, then the burst
## hurts the boarders within STEAM_RADIUS.
const GRATES := [Vector2(154, 136), Vector2(154, 238), Vector2(406, 136), Vector2(406, 238)]
const STEAM_EVERY := 5.0
const STEAM_WARN := 1.0
const STEAM_RADIUS := 22.0
const STEAM_DAMAGE := 24
## Sevina's camera strike in the Brain (as at Krpa, she aims through the
## ship's eyes): every CAMERA_EVERY seconds a red line from the Brain's lamp
## screen (CAMERA_AT, the Brain's own pixels) through one of the boarders for
## CAMERA_WARN, then a spear down it that hits the first boarder it meets
## within CAMERA_HIT of its point for CAMERA_DAMAGE. Step off the line.
const CAMERA_EVERY := 7.0
const CAMERA_WARN := 1.2
const CAMERA_AT := Vector2(280, 70)
const CAMERA_REACH := 320.0
const CAMERA_SPEED := 360.0
const CAMERA_HIT := 9.0
const CAMERA_DAMAGE := 32
## The ways between rooms, an open map: marker -> [the marker it leads to,
## the prompt, where one comes out, from that marker]. The hangar's two
## step-ladders go up to the stairwells of the gun deck and the armoury, and
## the gun deck's far door is the armoury's near door.
const DOORS := {
	"hangar_ladder_gg_at": ["gg_hatch_at", "Climb up to the gun deck", Vector2(0, -16)],
	"hangar_ladder_arm_at": ["arm_hatch_at", "Climb up to the armoury", Vector2(0, -16)],
	"gg_hatch_at": ["hangar_ladder_gg_at", "Climb down to the hangar", Vector2(0, 14)],
	"arm_hatch_at": ["hangar_ladder_arm_at", "Climb down to the hangar", Vector2(0, -14)],
	"gg_exit_at": ["arm_door_at", "Go through to the armoury", Vector2(30, 0)],
	"arm_door_at": ["gg_exit_at", "Go through to the gun deck", Vector2(-30, 0)],
	"arm_exit_at": ["brain_entry_at", "Through the blast door, to the Brain", Vector2(0, -10)],
	"brain_entry_at": ["arm_exit_at", "Back through the blast door", Vector2(0, 16)],
	"brain_stairs_at": ["bridge_entry_at", "Up the stairs, to the bridge", Vector2(0, -16)],
	"bridge_entry_at": ["brain_stairs_at", "Down the stairs, to the Brain", Vector2(-16, 0)],
}
const SPLIT_HINT := "Two step-ladders lead up from the hangar: the left one to the gun deck, the right one to the armoury, where the KUD wait for you. A room's fight starts when you go in, and its doors stay shut until it is won."
const ADMIN_ART := "res://assets/art/flagship/admins/%s.png"
## The Admins' sprites and what each shouts as he runs off.
const ADMINS := {
	"admin_gunner": ["gunner", "Out of shot! I'll reload at the Brain!"],
	"admin_samurai": ["samurai", "This is not defeat. It is a withdrawal."],
	"admin_bosun": ["bosun", "Keep your knives close, Lastans. I'll want them back."],
	"admin_shieldmaiden": ["shieldmaiden", "Hold the line at the Brain! Fall back!"],
	"admin_warden": ["warden", "The net will find you again."],
	"admin_fencer": ["fencer", "A draw, Malko. We finish this at the Brain."],
	"admin_misko": ["res://assets/art/republic/clerk_admin.png", "This will all be in my report!"],
}
## Set when the boarding is over (after the bridge) and the story goes back to
## Phoenix (PhoenixAftermath); Main stops opening the flagship.
const DONE_FLAG := "flagship_done"
const AREAS := {"hangar": "FLAGSHIP · HANGAR", "gun_gallery": "FLAGSHIP · GUN DECK", "armoury": "FLAGSHIP · ARMOURY", "brain": "FLAGSHIP · THE BRAIN", "bridge": "FLAGSHIP · THE BRIDGE"}
const SOLDIER_ART := "res://assets/art/artichoke/objects/"
## The flagship's crew (GameData "flagship_*") and the art each wears.
const FOE_ART := {
	"flagship_marine": SOLDIER_ART + "republic_soldier_3.png",
	"flagship_lancer": SOLDIER_ART + "republic_soldier_2.png",
	"flagship_rifleman": SOLDIER_ART + "republic_soldier.png",
	"flagship_sergeant": SOLDIER_ART + "republic_guardsman.png",
	"flagship_deckhand": SOLDIER_ART + "republic_battery_soldier_2.png",
}
const RANGED := ["flagship_rifleman"]
## Each fight: its flag, and its waves of [enemy id, marker].
const FIGHTS := {
	"bridge": {"flag": BRIDGE_FLAG, "area": "bridge", "prefix": "bridge_", "allies": [], "solo": true, "waves": [
		[["boss_sevina", "bridge_sevina_at"]],
	]},
	"brain": {"flag": BRAIN_FLAG, "area": "brain", "prefix": "brain_", "allies": ["malko", "stipki", "bojko"], "waves": [
		[["dvornik_turned", "brain_dvornik_at"], ["admin_misko", "brain_misko_at"], ["admin_zvonko", "brain_a7_at"], ["admin_mladen", "brain_a8_at"], ["admin_gunner", "brain_a1_at"], ["admin_samurai", "brain_a3_at"],
			["admin_bosun", "brain_a5_at"], ["admin_shieldmaiden", "brain_a4_at"], ["admin_warden", "brain_a2_at"], ["admin_fencer", "brain_a6_at"]],
	]},
	"armoury": {"flag": ARMOURY_FLAG, "area": "armoury", "prefix": "arm_", "allies": ["malko", "stipki", "bojko", "dvornik"], "waves": [
		[["flagship_marine", "arm_w1_at"], ["flagship_marine", "arm_w1_at"], ["flagship_lancer", "arm_w2_at"],
			["flagship_lancer", "arm_w2_at"], ["flagship_sergeant", "arm_w1_at"], ["flagship_rifleman", "arm_w2_at"]],
		[["admin_shieldmaiden", "arm_maiden_at"], ["admin_warden", "arm_warden_at"], ["admin_fencer", "arm_fencer_at"],
			["flagship_marine", "arm_w1_at"], ["flagship_lancer", "arm_w2_at"]],
	]},
	"gun_deck": {"flag": GUN_DECK_FLAG, "area": "gun_gallery", "prefix": "gg_", "allies": [], "waves": [
		[["flagship_marine", "gg_w1_at"], ["flagship_marine", "gg_w1_at"], ["flagship_lancer", "gg_w2_at"],
			["flagship_lancer", "gg_w2_at"], ["flagship_rifleman", "gg_w2_at"], ["flagship_deckhand", "gg_w1_at"]],
		[["admin_gunner", "gg_gunner_at"], ["admin_samurai", "gg_samurai_at"], ["admin_bosun", "gg_bosun_at"],
			["flagship_marine", "gg_w2_at"], ["flagship_rifleman", "gg_w1_at"]],
	]},
	"hangar": {"flag": HANGAR_FLAG, "area": "hangar", "prefix": "hangar_", "allies": ["malko", "stipki", "bojko", "dvornik", "breecian_1", "breecian_2", "breecian_3", "breecian_4"], "waves": [
		[["flagship_marine", "hangar_w1_at"], ["flagship_marine", "hangar_w1_at"], ["flagship_lancer", "hangar_w1_at"],
			["flagship_lancer", "hangar_w1_at"], ["flagship_deckhand", "hangar_w1b_at"], ["flagship_deckhand", "hangar_w1b_at"],
			["flagship_deckhand", "hangar_w1b_at"], ["flagship_rifleman", "hangar_w2b_at"], ["flagship_rifleman", "hangar_w2b_at"]],
		[["flagship_sergeant", "hangar_w2_at"], ["flagship_marine", "hangar_w2_at"], ["flagship_marine", "hangar_w2_at"],
			["flagship_lancer", "hangar_w2_at"], ["flagship_lancer", "hangar_w2_at"], ["flagship_marine", "hangar_w2_at"],
			["flagship_rifleman", "hangar_w2b_at"], ["flagship_rifleman", "hangar_w2b_at"], ["flagship_rifleman", "hangar_w2b_at"]],
		[["flagship_sergeant", "hangar_w3_at"], ["flagship_sergeant", "hangar_w1_at"], ["flagship_marine", "hangar_w3_at"],
			["flagship_marine", "hangar_w3_at"], ["flagship_lancer", "hangar_w3_at"], ["flagship_lancer", "hangar_w3_at"],
			["flagship_marine", "hangar_w1_at"], ["flagship_lancer", "hangar_w1_at"], ["flagship_rifleman", "hangar_w3b_at"],
			["flagship_rifleman", "hangar_w3b_at"]],
	]},
}
## The Breecians who board with the party: id -> [name, marker, kind]. "kud"
## kinds are the KUD's own fighters (KudFighter); the rest are plain Enemies
## on team 0 (GameData "flagship_breecian", "flagship_dvornik").
const ALLIES := {
	"malko": ["Malko", "hangar_malko_at", "kud"],
	"stipki": ["Štipki", "hangar_stipki_at", "kud"],
	"bojko": ["Bojko", "hangar_bojko_at", "kud"],
	"dvornik": ["Dvornik", "hangar_dvornik_at", "flagship_dvornik"],
	"breecian_1": ["Breecian Soldier", "hangar_breecian_1_at", "flagship_breecian"],
	"breecian_2": ["Breecian Soldier", "hangar_breecian_2_at", "flagship_breecian"],
	"breecian_3": ["Breecian Soldier", "hangar_breecian_3_at", "flagship_breecian"],
	"breecian_4": ["Breecian Soldier", "hangar_breecian_4_at", "flagship_breecian"],
}
const ALLY_ART := {
	"flagship_dvornik": "res://assets/art/dvornik/dvornik_plain.png",
	"flagship_breecian": "res://assets/art/phoenix/soldier_cossack.png",
}

const HOOK_LINES := [
	["", "The Lasta's hooks bite into the flagship's flank. Metal screams, the hull tears open, and a gangway slams down into the light of a hangar."],
	["Veki", "(On the radio.) Hooks holding! I'll keep her steady. The rest is yours. Don't make me come in after you."],
	["", "Across the hangar a second breach bursts open: Bojko's warship has hooked her too. Breecian soldiers pour through it."],
	["Malko", "Breecia! With me!"],
	["Dvornik", "(In his plain coat, among the Breecians.) Sevina left me on a burning dock. I know this ship: the bridge is at the top, past the guns and the Brain."],
	["Donat", "Dvornik, on our side. Today's full of surprises."],
	["Republic Officer", "Boarders in the hangar! Marines, form up! Push them back into the hole they came from!"],
]
const WAVE_LINES := [
	[],
	[["", "Doors bang open behind the escorts on the left. A sergeant leads his squad out, and riflemen climb onto the crane gantry by the launch bay."],
		["Bojko", "Left side! Štipki, take the gantry."]],
	[["", "The last of the hangar's crew come from the right and from the launch bay at once, two sergeants in front."],
		["Malko", "Last of them! Hold together!"]],
]
const WON_LINES := [
	["", "The last marine drops his rifle and runs for the launch bay. The hangar is quiet but for the hiss of the torn hull."],
	["Malko", "Hangar's ours. Breecia, hold this deck."],
	["Dvornik", "The gun deck is above us. Sevina will have heard the hooks. She'll be waiting on the bridge, and she won't be alone."],
	["Donat", "Then let's not keep her waiting."],
]
## After the hangar: the squad splits.
const SPLIT_LINES := [
	["Malko", "Two ways up from here: the armoury and the gun deck. The KUD takes the armoury."],
	["Bojko", "Dvornik, with us. You know where they keep the good locks."],
	["Malko", "Lastans, the gun deck is yours, and the armoury is ours together: we wait for you there. Do them in whatever order you like."],
	["", "Malko, Štipki, Bojko and Dvornik climb the right-hand ladder to wait in the armoury."],
]
const GUN_DECK_INTRO := [
	["", "The gun deck: five cannons at their ports, the battle flashing outside. Crew turn from the guns as the Lastans climb in."],
	["Donat", "Gunners. They'll have someone better than gunners up here."],
]
const GUN_DECK_WAVE_LINES := [
	[],
	[["", "A bell rings along the deck. Three Admins in navy coats step out between the cannons."],
		["Gunner", "(Hefting a cannonball.) Boarders on my deck? I'll load you myself."],
		["Samurai", "Three of them. One each, then."],
		["Bosun", "(Turning a violet knife in his fingers.) Hackers, two of them. I brought something for hackers."],
		["Opto", "That knife's wrong. Keep away from the purple one!"]],
]
const GUN_DECK_WON_LINES := [
	["", "The last of the gun crew goes down. The three Admins are gone through the far door, towards the heart of the ship."],
	["Donat", "They ran. Admins don't run unless someone tells them to."],
	["Opto", "(On the radio.) Malko says the armoury's theirs. He says the Brain is next, and that it's very quiet."],
	["Donat", "Quiet. Lovely."],
]
## The gun deck won before the KUD have the armoury.
const GUN_DECK_WON_EARLY := [
	["", "The last of the gun crew goes down. The three Admins are gone through the far door, towards the armoury."],
	["Donat", "They ran. Admins don't run unless someone tells them to."],
	["Opto", "(On the radio.) The KUD are still at it in the armoury, through that door. Three Admins in there with them."],
]
const ARMOURY_WAVE_LINES := [
	[],
	[["", "The blast door at the back of the armoury grinds open. The Shieldmaiden, the Net & Trident warden and the Fencing Master step through, a squad behind them."],
		["Malko", "Admins. Finally, someone worth the climb."],
		["Fencing Master", "Malko of the KUD. I've read about you. I expected someone taller."]],
]
const ARMOURY_WON_LINES := [
	["", "The last of the armoury's guard goes down. The three Admins are gone through the blast door at the back."],
	["Malko", "That's the armoury. The Brain is through that door, and their Admins ran straight for it."],
	["Bojko", "All of them, the same way. Someone is calling them in."],
]
## The Lastans come into the armoury, where the KUD wait for them.
const ARMOURY_INTRO := [
	["", "The Lastans climb into the armoury. The KUD are waiting among the racks, weapons out."],
	["Malko", "There you are. We go in together, as promised."],
	["", "Boots on the deck: the armoury's guard comes running from the back."],
]
## The Brain: Dvornik tells what it is; Sevina, at the top of the stairs to
## the bridge, only talks.
const BRAIN_INTRO := [
	["", "The Brain: a platform over a pit full of turning gears, pistons and cables, lit by a wall of lamp blocks. At the lever bank Miško stands with his hands on the levers."],
	["Dvornik", "This is the Brain, the most important room on the flagship. Every order she gives runs through it: the helm, the engines, her turrets. Wreck it, and the whole ship goes deaf and her guns go quiet."],
	["Malko", "Then we wreck it."],
	["Sevina", "(At the top of the stairs to the bridge.) Lastans. Malko. Bojko. And Dvornik. Right on time."],
	["", "Dvornik walks out to the middle of the deck, and turns round to face the Breecians."],
	["Dvornik", "As agreed, Istrator. All of them, in one room."],
	["Bojko", "You snake."],
	["Dvornik", "Krpa was a show, Bojko. A shell, a dock, a sad face in a plain coat. You took me in, and I walked you up here."],
	["Sevina", "I left him on that dock so you'd find him. You did. Admins. All of you."],
	["", "From every catwalk they come: Zvonko and Mladen, and the six who ran: the Gunner, the Samurai, the Bosun, the Shieldmaiden, the warden and the Fencing Master."],
	["Zvonko", "And the crowd goes wild! Eight Admins, folks, EIGHT!"],
	["Mladen", "Article 31: boarders are to be repelled. Article 31 is now in force."],
	["Sevina", "Miško. The steam. And then go down and keep them standing. I'll be watching through the screen."],
	["Miško", "(He clips a hand-lever on a long cable to his belt, and comes down from the lever bank with his briefcase and a stack of forms.) Venting authorised, sub-clause four. And first aid, form 12-B."],
	["Malko", "All of them at once. Good. Saves time."],
]
const BRAIN_WON_LINES := [
	["", "The last Admin goes down on the deck plates, Miško among them, his forms all over the floor."],
	["Dvornik", "(On his knees.) Istrator! Istrator, I did what you..."],
	["Sevina", "(Not looking down.) You did. Thank you, Dvornik."],
	["Sevina", "(From the stairs.) Hm. Expensive. (She turns and climbs out of sight, towards the bridge.)"],
	["Bojko", "The Brain, then."],
	["", "Bojko drives his lance into the lever bank, Malko tears the cables out by the armful, and Štipki puts an arrow into every lamp block still lit. The wall goes dark one block at a time; the great gears slow, shudder, and stop."],
	["", "Far off, through the hull, the flagship's turrets fall silent."],
	["Bojko", "That's her ship deaf and her guns quiet. She's got the bridge and nothing to steer. (He looks at Dvornik.) And she's left you on the floor twice now."],
	["Malko", "She's going for the bridge. Lastan, after her. This one is yours."],
	["Donat", "Go. We'll hold the stairs. Nobody follows you up."],
]
## The bridge: the MC alone with Sevina.
const BRIDGE_INTRO := [
	["", "The bridge. Through the great window the battle burns over Phoenix, and every console is dark. Sevina stands at her command table with her back to the stairs."],
	["Sevina", "The Brine. Alone. They sent up the one I can't banish."],
	["", "She turns. Gold spears slide out of the racks along the walls and hang in the air round her."],
	["Sevina", "Gregorio kept one like you. On a leash. Let's see who holds yours."],
]
const BRIDGE_ESCAPE_LINES := [
	["Sevina", "(She staggers back against the command table and looks at the dead screens.) Deaf, blind and boarded. My ship."],
	["Sevina", "Keep her, Brine. I'll be back for her, and for you."],
	["", "She runs for the hatch in the corner. Before you can reach her the escape pod's lid slams shut."],
]
const BRIDGE_WON_LINES := [
	["", "The pod drops out of the flagship's belly and streaks away towards the Republic's fleeing ships."],
	["Veki", "(On the radio.) Pod away! I can't go after it, not with both hooks in her. She's gone."],
	["", "Boots on the stairs: Malko, Bojko and Štipki come up onto the bridge, Donat and Opto behind them."],
	["Malko", "She ran."],
	["Bojko", "She ran, and left us her flagship. (He runs a hand along the command table.) Gregorio always wanted one of these."],
	["Donat", "(To you.) Still standing? ...Of course you are."],
]
const LOST_LINES := [
	["", "A rifle butt catches you on the jaw and the hangar spins round you."],
	["Donat", "Up! Get up! If we lose this deck they'll cut the hooks and we'll all be floating home."],
]

var markers: Dictionary = {}
var area_rects: Dictionary = {}
var teams: AmbarTeams
var party: TravelParty
var party_donat: DonatFighter
var party_opto: OptoFighter
## The fight on ("" between fights) and the wave it is on.
var fight := ""
var wave := 0
var foes: Array[Enemy] = []
var allies: Dictionary = {}

var _fight_held := false
var _fight_ending := false
var _saved_bodies: Dictionary = {}
## Companions banished in the fight on (FlagshipAdmin's Banishing knife): out until it ends.
var banished: Array[RaidSoldier] = []
var _spawned := 0
## The party's place in Phoenix (at the Lasta's door), kept for saves made aboard.
var _phoenix_position := Vector2.ZERO
var _camera_area := ""
## Sevina and Miško in the Brain while its fight is on (they only watch and talk).
var sevina_figure: Sprite2D
var misko_figure: Sprite2D
var _steam_left := STEAM_EVERY
var _camera_left := CAMERA_EVERY

func _ready() -> void:
	add_to_group("game_world")
	_phoenix_position = GameState.player_position
	actors_root = Node2D.new()
	actors_root.name = "Actors"
	add_child(actors_root)
	tiled_loader = TiledLoader.new()
	tiled_loader.name = "TiledWorld"
	add_child(tiled_loader)
	if not tiled_loader.load_map(FLAGSHIP_MAP):
		push_error("Flagship map could not be loaded.")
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
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FLAGSHIP_MAP))
	for layer: Dictionary in data["layers"]:
		if layer["name"] == "Markers":
			for point: Dictionary in layer["objects"]:
				markers[point["name"]] = Vector2(point["x"], point["y"])
	for id: String in AREAS:
		area_rects[id] = Rect2(marker(id + "_rect_origin"), marker(id + "_rect_end") - marker(id + "_rect_origin"))
	teams = AmbarTeams.new(self)
	add_child(teams)
	process_physics_priority = ArenaTeams.SLOT_START - 50
	_spawn_player(marker("hangar_mc_at"), "res://art/concepts/source/player.png")
	player.respawn_position = marker("hangar_mc_at")
	player.respawn_location_name = "the hangar"
	teams.mc = player
	_sync_party()
	_build_doors()
	GameState.health_changed.connect(_on_health_changed)
	# Main calls apply_loaded_state.

func marker(id: String) -> Vector2:
	return Vector2(markers.get(id, Vector2(320, 240)))

func _walkable(at: Vector2) -> Vector2:
	var spot := tiled_loader.nearest_walkable_position(at)
	return spot if spot.is_finite() else at

func has_flag(id: String) -> bool:
	return GameState.defeated_persistent_enemies.has(FLAG_PREFIX + id)

func set_flag(id: String) -> void:
	if not has_flag(id):
		GameState.defeated_persistent_enemies.append(FLAG_PREFIX + id)
		GameState.military_changed.emit()

# ---------- the party ----------


func _sync_party() -> void:
	if party != null:
		return
	party = TravelParty.new(self)
	add_child(party)
	party_donat = DonatFighter.new()
	party_donat.name = "PartyDonat"
	party_donat.configure("donat", "Donat", "res://assets/art/smokva/donat.png", _walkable(marker("hangar_donat_at")), "sword", 0, self)
	party_donat.max_health = 320
	party_donat.health = 320
	party_donat.armor = 3
	party_donat.speed = 92.0
	party_donat.strike_damage = int(GameData.enemy("donat_duel").get("damage", 28))
	party_donat.apply_ledomat_reward()
	party_donat.strike_cooldown = 1.1
	actors_root.add_child(party_donat)
	party_donat._refresh_health_bar()
	party_donat.set_talk(func() -> void: _tell("Donat", "Keep your head down and your sword up. Sevina's somewhere above us."))
	party.add_companion(party_donat)
	party_opto = OptoFighter.create(self, _walkable(marker("hangar_opto_at")), 1)
	actors_root.add_child(party_opto)
	party_opto._refresh_health_bar()
	party_opto.set_talk(func() -> void: _tell("Opto", "I'll keep the shield up. You keep them off it."))
	party_opto.add_to_group("opto")
	party_opto.return_point = marker("hangar_mc_at")
	party.add_companion(party_opto)
	GameState.apply_companion_health("donat", party_donat)
	party.select(0)
	party.player_order = "follow"

func _companions() -> Array[RaidSoldier]:
	var out: Array[RaidSoldier] = []
	for companion in [party_donat, party_opto]:
		if is_instance_valid(companion):
			out.append(companion)
	return out

## Puts the party where a room's fight starts (`prefix` + mc_at, donat_at,
## opto_at), on its feet.
func _place_party(prefix: String = "hangar_", with_mc: bool = true) -> void:
	if with_mc:
		party.select(0)
		move_player(_walkable(marker(prefix + "mc_at")))
	for pair: Array in [[party_donat, prefix + "donat_at"], [party_opto, prefix + "opto_at"]]:
		var companion := pair[0] as RaidSoldier
		if is_instance_valid(companion):
			companion.revive(companion.max_health)
			companion.place(_walkable(marker(String(pair[1]))))
			companion.set_order("follow")

func _camera_on(body: Node2D) -> void:
	if _camera == null or not is_instance_valid(body) or _camera.get_parent() == body:
		return
	_camera.reparent(body)
	_camera.position = Vector2(0, -24)
	_camera.make_current()
	refresh_camera()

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

## A bot that plays the MC (ArenaMcAi), for simulations; null in play.
var bot: ArenaMcAi

func drive_player_body(body: Player, delta: float) -> bool:
	if bot != null and body == player and (party == null or party.controlled_actor() == player):
		bot.step(body, self, delta)
		return true
	return party != null and party.drive_player_body(body, delta)

func _unhandled_input(event: InputEvent) -> void:
	if party != null and player != null and not player.ui_is_open() and not get_tree().paused:
		if party.handle_input(event):
			get_viewport().set_input_as_handled()
			var ui := _ui()
			if ui != null:
				ui.refresh_location()
			return
	super._unhandled_input(event)

# ---------- places, camera, saves ----------


func move_player(to: Vector2) -> void:
	if party != null:
		party.move_all(to)
	else:
		player.global_position = to
		player.velocity = Vector2.ZERO
	refresh_camera()

## Which room `at` is in (the controlled body by default), or "".
func area(at: Vector2 = Vector2.INF) -> String:
	var spot := controlled_actor().global_position if at == Vector2.INF and player != null else at
	for id: String in area_rects:
		if (area_rects[id] as Rect2).grow(32.0).has_point(spot):
			return id
	return ""

func refresh_camera() -> void:
	if _camera == null:
		return
	var id := area()
	var rect: Rect2 = area_rects.get(id, area_rects.get("hangar", Rect2()))
	var view := get_viewport_rect().size / _camera.zoom
	var grow := Vector2(maxf(0.0, view.x - rect.size.x), maxf(0.0, view.y - rect.size.y)) / 2.0
	_camera.limit_left = int(rect.position.x - grow.x)
	_camera.limit_right = int(rect.end.x + grow.x)
	_camera.limit_top = int(rect.position.y - grow.y)
	_camera.limit_bottom = int(rect.end.y + grow.y)
	_camera.reset_smoothing()

func location_title() -> String:
	return String(AREAS.get(area(), "SEVINA'S FLAGSHIP"))

func story_status_text() -> String:
	if fight == "hangar":
		return "Boarding Sevina's flagship. Clear the hangar with the Breecians: wave %d of %d." % [wave + 1, (FIGHTS["hangar"]["waves"] as Array).size()]
	if fight == "gun_deck":
		return story_deck_text()
	if fight == "bridge":
		return "Sevina, one on one. Gold ring under you: step out. Gold lane: leave it. Red line: step off it. From half her health spears ripple out of the floor round her; take the clear paths in."
	if has_flag(BRIDGE_FLAG):
		return "Sevina escaped in her pod, and her flagship is Breecia's. The story goes on in Phoenix; that part is not built yet."
	if fight == "brain":
		return "The Brain: Dvornik, every Admin Sevina has, and Miško healing them and venting the steam. Bring Miško down first: hit him while he writes his green form. Step off Sevina's red lines."
	if has_flag(BRAIN_FLAG):
		return "The Brain is wrecked and the flagship's guns are silent. Sevina went up the stairs to the bridge: go after her, alone."
	if fight == "armoury":
		return "Fighting beside the KUD in the armoury (wave %d of %d). Its doors open once it is won." % [wave + 1, (FIGHTS["armoury"]["waves"] as Array).size()]
	if has_flag(GUN_DECK_FLAG) and not has_flag(ARMOURY_FLAG):
		return "The gun deck is clear. The KUD wait for you in the armoury, through the far door."
	if has_flag(ARMOURY_FLAG) and not has_flag(GUN_DECK_FLAG) and has_flag(HANGAR_FLAG):
		return "The armoury is won. The gun deck is still the Republic's: through the armoury's left door, or up the left ladder in the hangar."
	if has_flag(GUN_DECK_FLAG) and has_flag(ARMOURY_FLAG):
		return "The gun deck and the armoury are won. The Brain is through the armoury's blast door, at the back."
	if has_flag(HANGAR_FLAG):
		return "The hangar is taken. " + SPLIT_HINT
	return "Boarding Sevina's flagship."

func story_deck_text() -> String:
	return "The gun deck, the Lastans alone. Watch the Gunner's red rings, and keep Donat and Opto away from the Bosun's violet knife." if wave > 0 else "The gun deck, the Lastans alone. Clear the gun crew."

## Saves made aboard keep the party's place in Phoenix; the flags say where the boarding is.
func capture_player_position() -> void:
	GameState.player_position = _phoenix_position
	for id: String in GameState.COMPANIONS:
		GameState.capture_companion_health(id)

## A knockout in a fight never reloads: the fight starts again from its wave.
func fight_blocks_reload() -> bool:
	return fight != ""

func apply_loaded_state() -> void:
	_end_fight()
	_place_party()
	# Main cancels any scene after this call when it leaves the old world, so
	# the opening waits until the switch is over.
	_open.call_deferred()

func _open() -> void:
	if not has_flag(HANGAR_FLAG):
		_hold_party(true)
		_scene(_lines(HOOK_LINES), func() -> void:
			_hold_party(false)
			start_fight("hangar"))
		return
	# A load between the rooms: the party in the hangar (on the gun deck if it
	# is won); a room's fight starts when they go in.
	if has_flag(BRAIN_FLAG):
		_place_party("brain_")
	elif has_flag(GUN_DECK_FLAG):
		_place_party("gg_")
	_refresh_status()
	GameState.notify(story_status_text())

## Keeps the party still while a scene plays before any fight has begun.
func _hold_party(on: bool) -> void:
	for companion in _companions():
		companion.set_physics_process(not on)
		companion.velocity = Vector2.ZERO

# ---------- fights ----------


func start_fight(id: String) -> void:
	if not FIGHTS.has(id) or party == null or has_flag(String(FIGHTS[id]["flag"])):
		return
	var again := fight == id
	_end_fight(false)
	fight = id
	if not again:
		wave = 0
	_fight_ending = false
	teams.mc = player
	teams.mc_beaten = false
	_join_team(player)
	var info: Dictionary = FIGHTS[id]
	var solo := bool(info.get("solo", false))
	if not solo:
		for companion in _companions():
			companion.revive(companion.max_health)
			_join_team(companion)
			companion.set_order("attack")
	if again and solo:
		_move_mc(_walkable(marker(String(info["prefix"]) + "mc_at")))
	elif again:
		_place_party(String(info["prefix"]))
		for companion in _companions():
			companion.set_order("attack")
	allies = _spawn_allies(info["allies"], String(info["prefix"]))
	foes = _spawn_foes(id, wave)
	_hold_fight(true)
	if id == "bridge" and not again:
		_hold_fight(false)
		_refresh_status()
		return
	var lines := [_line("", "Back on your feet. The fight goes on.")] if again else [_line("", "Wave %d. The marines come on." % (wave + 1))]
	if not again and wave > 0 and wave < _wave_lines(id).size():
		lines = _lines(_wave_lines(id)[wave])
	_scene(lines, func() -> void:
		_hold_fight(false)
		_refresh_status())

## The Breecians who fight beside the party, on team 0, each at `prefix` + id +
## "_at". Their kills help, but only the fight's own foes decide a wave.
func _spawn_allies(ids: Array, prefix: String) -> Dictionary:
	if ids.has("malko"):
		KudFighter.reset_shared()
	var out := {}
	for id: String in ids:
		var entry: Array = ALLIES[id]
		var at := _walkable(marker(prefix + id + "_at"))
		var ally: Enemy
		match id:
			"malko":
				ally = KudMalko.create(at)
			"stipki":
				ally = KudStipki.create(at)
			"bojko":
				ally = KudBojko.create(at)
			_:
				_spawned += 1
				ally = Enemy.new()
				ally.configure(String(entry[2]), String(ALLY_ART[entry[2]]), at, "story_flagship_ally_%s_%d" % [id, _spawned])
				ally.relentless = true
		ally.name = "Ally_" + id
		teams.register(ally, 0, false, String(entry[0]), id)
		actors_root.add_child(ally)
		out[id] = ally
	return out

## The foes of fight `id`'s wave `at_wave`, on team 1.
func _spawn_foes(id: String, at_wave: int) -> Array[Enemy]:
	var out: Array[Enemy] = []
	var waves: Array = FIGHTS[id]["waves"]
	var from_spot: Dictionary = {}
	for pair: Array in waves[at_wave]:
		var spot := String(pair[1])
		var count := int(from_spot.get(spot, 0))
		from_spot[spot] = count + 1
		var at := _walkable(marker(spot) + Vector2(-24 + 16 * (count % 4), -8 + 14 * (count / 4)))
		var foe := _make_foe(String(pair[0]), at, id)
		teams.register(foe, 1, true, String(foe.definition.get("name", foe.enemy_id)), foe.enemy_id)
		actors_root.add_child(foe)
		out.append(foe)
	# Zvonko and Mladen fight as a pair (KizaruAdmin), with no Krešo here.
	var pair_of := {}
	for foe in out:
		if foe is KizaruAdmin:
			pair_of[foe.enemy_id] = foe
	if pair_of.has("admin_zvonko") and pair_of.has("admin_mladen"):
		KizaruAdmin.pair(pair_of["admin_zvonko"], pair_of["admin_mladen"], Vector2.INF)
	_refresh_status()
	return out

func _make_foe(enemy_id: String, at: Vector2, id: String) -> Enemy:
	_spawned += 1
	if enemy_id == "boss_sevina":
		var sevina := SevinaBoss.new()
		# A solo entrance, not the first slot of a wave formation.
		sevina.configure(enemy_id, SevinaBoss.ART, _walkable(marker("bridge_sevina_at")), "story_flagship_sevina_%d" % _spawned)
		for screen: Vector2 in BRIDGE_SCREENS:
			sevina.screens.append(marker("bridge_rect_origin") + screen)
		sevina.escaped.connect(_sevina_escapes.bind(sevina))
		return sevina
	# Dvornik turns on the Breecians in the Brain: his fighter from Krpa, in his
	# plain coat, at the arena's stats for it (ArenaRoster.DVORNIK_PLAIN_STATS).
	if enemy_id == "dvornik_turned":
		var turned := KrpaFoes.dvornik(self, at, "story_flagship_dvornik_%d" % _spawned)
		turned.definition.merge(ArenaRoster.DVORNIK_PLAIN_STATS, true)
		turned.max_health = int(ArenaRoster.DVORNIK_PLAIN_STATS["max_health"])
		turned.health = turned.max_health
		turned.relentless = true
		return turned
	if enemy_id in ["admin_zvonko", "admin_mladen"]:
		var old := KizaruAdmin.create(enemy_id.trim_prefix("admin_"), at, "story_flagship_%s_%d" % [enemy_id, _spawned])
		old.relentless = true
		return old
	if ADMINS.has(enemy_id):
		var admin := FlagshipAdmin.new()
		var art := String(ADMINS[enemy_id][0])
		admin.configure(enemy_id, art if art.begins_with("res://") else ADMIN_ART % art, at, "story_flagship_%s_%d" % [enemy_id, _spawned])
		admin.escape_line = String(ADMINS[enemy_id][1])
		admin.exit_point = _walkable(marker(String(FIGHTS[id]["prefix"]) + "exit_at"))
		# In the Brain nobody runs: Sevina is watching.
		if id == "brain":
			admin.escape_share = 0.0
		return admin
	var foe := Enemy.new()
	foe.configure(enemy_id, String(FOE_ART[enemy_id]), at, "story_flagship_%s_%d" % [enemy_id, _spawned])
	foe.relentless = true
	if enemy_id in RANGED:
		foe.hold_ground = true
	return foe

func _join_team(body: Node2D) -> void:
	if not is_instance_valid(body) or not teams.entry_of(body).is_empty():
		return
	var collider := body as CollisionObject2D
	_saved_bodies[body.get_instance_id()] = {"node": body, "layer": collider.collision_layer, "mask": collider.collision_mask, "priority": body.process_physics_priority}
	teams.register(body, 0, false, String(body.name), String(body.name))

## Stops or starts everyone in the fight while a scene plays.
func _hold_fight(on: bool) -> void:
	_fight_held = on
	var nodes: Array = []
	for entry in teams.fighters:
		var node: Node = entry["node"]
		if is_instance_valid(node) and node != player:
			nodes.append(node)
	for node in actors_root.get_children():
		if node is Projectile or node is OptoFighter.OptoShield:
			nodes.append(node)
	for node in nodes:
		if is_instance_valid(node):
			node.set_physics_process(not on)
			if node is CharacterBody2D:
				(node as CharacterBody2D).velocity = Vector2.ZERO
	Dvornik.hold(actors_root, on)

## The Banishing knife landed on a hacker of the party: out of the rest of this
## fight (down, unseen, still). The fight's end or a new try brings them back.
func banish(body: RaidSoldier) -> void:
	if banished.has(body) or not is_instance_valid(body):
		return
	banished.append(body)
	body.knock_down()
	body.visible = false
	body.set_physics_process(false)
	body.remove_from_group("party_target")
	if party != null and party.controlled_actor() == body:
		party.select(0)
	GameState.notify("%s is banished: out of this fight." % ("Donat" if body == party_donat else "Opto"))

func _unbanish() -> void:
	for body in banished:
		if is_instance_valid(body):
			body.visible = true
			body.set_physics_process(true)
			body.revive(body.max_health)
	banished.clear()

## Takes both teams' fighters off the map (the allies come back with the next
## try), puts the party's bodies back as they were; `all` also forgets the
## fight and its wave.
func _end_fight(all: bool = true) -> void:
	Dvornik.clear_effects(actors_root)
	for node in actors_root.get_children():
		if node is Enemy or node is Projectile or node is OptoFighter.OptoShield or node is SlashArc or node.is_in_group(FlagshipAdmin.FX_GROUP):
			node.queue_free()
	foes.clear()
	allies.clear()
	_unbanish()
	if is_instance_valid(party_opto):
		party_opto.cancel_cast()
	teams.clear()
	teams.mc = player
	for id: int in _saved_bodies:
		var saved: Dictionary = _saved_bodies[id]
		var body: Node2D = saved["node"]
		if not is_instance_valid(body):
			continue
		var collider := body as CollisionObject2D
		if not (body is RaidSoldier and (body as RaidSoldier).down):
			collider.collision_layer = int(saved["layer"])
		collider.collision_mask = int(saved["mask"])
		body.process_physics_priority = int(saved["priority"])
	_saved_bodies.clear()
	for node in [player, party_donat, party_opto]:
		if is_instance_valid(node) and node.is_in_group("damageable") and not node is Enemy:
			node.remove_from_group("damageable")
		if is_instance_valid(node) and not node.is_in_group("party_target") and not (node is RaidSoldier and (node as RaidSoldier).down):
			node.add_to_group("party_target")
	_fight_held = false
	_fight_ending = false
	for companion in _companions():
		companion.set_physics_process(true)
		if companion.order == "attack":
			companion.set_order("follow")
	if all:
		fight = ""
		wave = 0

## Team 1 beaten: the next wave, or the fight is won.
func _check_wave() -> void:
	if fight == "" or _fight_held or _fight_ending:
		return
	teams._drop_freed()
	if _standing(foes) > 0:
		return
	var waves: Array = FIGHTS[fight]["waves"]
	if wave + 1 < waves.size():
		wave += 1
		for foe in foes:
			if is_instance_valid(foe):
				foe.queue_free()
		foes = _spawn_foes(fight, wave)
		_hold_fight(true)
		_scene(_lines(_wave_lines(fight)[wave]), func() -> void:
			_hold_fight(false)
			_refresh_status())
		return
	_fight_ending = true
	_fight_won.call_deferred(fight)

func _fight_won(id: String) -> void:
	set_flag(String(FIGHTS[id]["flag"]))
	_hold_fight(true)
	capture_player_position()
	GameState.save_game(false)
	if id == "hangar":
		_scene(_lines(WON_LINES + SPLIT_LINES), func() -> void:
			_end_fight()
			_split())
		return
	var won_lines: Array = ARMOURY_WON_LINES if id == "armoury" else (GUN_DECK_WON_LINES if has_flag(ARMOURY_FLAG) else GUN_DECK_WON_EARLY)
	if id == "brain":
		won_lines = BRAIN_WON_LINES
	elif id == "bridge":
		won_lines = BRIDGE_WON_LINES
	_scene(_lines(won_lines), func() -> void:
		_end_fight()
		_show_brain_watchers(false)
		if id == "bridge":
			_home_to_phoenix()
			return
		_refresh_status()
		GameState.notify(story_status_text()))

## The boarding is over: the flag, a save, and the story goes back to Phoenix
## with the fleet and its prize (PhoenixAftermath).
func _home_to_phoenix() -> void:
	set_flag(DONE_FLAG)
	capture_player_position()
	GameState.save_game(false)
	story_travel_requested.emit("phoenix")

func _wave_lines(id: String) -> Array:
	match id:
		"gun_deck":
			return GUN_DECK_WAVE_LINES
		"armoury":
			return ARMOURY_WAVE_LINES
		"brain", "bridge":
			return []
	return WAVE_LINES

## Up to the bridge, the MC alone: Sevina, then the fight.
func _to_bridge() -> void:
	player.respawn_position = marker("bridge_mc_at")
	player.respawn_location_name = "the bridge"
	_scene(_lines(BRIDGE_INTRO), func() -> void: start_fight("bridge"))

## Moves the MC alone (Donat, Opto and the KUD hold the stairs below).
func _move_mc(to: Vector2) -> void:
	if party != null:
		party.select(0)
	player.global_position = to
	player.velocity = Vector2.ZERO
	refresh_camera()

## A third of her health left: her last words, the run to the pod, the launch.
func _sevina_escapes(sevina: SevinaBoss) -> void:
	if fight != "bridge" or _fight_ending:
		return
	_fight_ending = true
	_hold_fight(true)
	for fx in actors_root.get_children():
		if fx.is_in_group(FlagshipAdmin.FX_GROUP):
			fx.queue_free()
	_scene(_lines(BRIDGE_ESCAPE_LINES), func() -> void: _launch_pod(sevina))

func _launch_pod(sevina: SevinaBoss) -> void:
	var hatch := marker("bridge_rect_origin") + BRIDGE_HATCH
	var pod := _figure(POD_ART, hatch + Vector2(0, 4))
	pod.z_index = 100 + int(hatch.y)
	var run := create_tween()
	if is_instance_valid(sevina):
		run.tween_property(sevina, "global_position", _walkable(marker("bridge_pod_at")), 0.9)
		run.tween_callback(func() -> void:
			if is_instance_valid(sevina):
				sevina.visible = false)
	run.tween_callback(func() -> void: pod.texture = load(POD_LAUNCH_ART) as Texture2D)
	run.tween_interval(0.4)
	run.tween_property(pod, "position:y", pod.position.y - 70.0, 1.2)
	run.parallel().tween_property(pod, "modulate:a", 0.0, 1.2)
	run.tween_callback(func() -> void:
		pod.queue_free()
		_fight_won("bridge"))

## Into the Brain: Dvornik, Sevina's words, Miško's steam, her Admins.
func _to_brain() -> void:
	player.respawn_position = marker("brain_mc_at")
	player.respawn_location_name = "the Brain"
	_show_brain_watchers(true)
	_hold_party(true)
	_scene(_lines(BRAIN_INTRO), func() -> void:
		_hold_party(false)
		_steam_left = STEAM_EVERY
		_camera_left = CAMERA_EVERY * 0.5
		start_fight("brain"))

## Sevina at the top of the stairs and Miško at the lever bank.
func _show_brain_watchers(on: bool) -> void:
	if on and not is_instance_valid(sevina_figure):
		sevina_figure = _figure(SEVINA_ART, marker("brain_stairs_at") + Vector2(6, -6))
	for figure in [sevina_figure]:
		if is_instance_valid(figure):
			figure.visible = on

func _figure(art: String, at: Vector2) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = load(art) as Texture2D
	sprite.centered = false
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.position = at - Vector2(sprite.texture.get_width() * 0.5, sprite.texture.get_height() - 2)
	sprite.z_index = 100 + int(at.y)
	actors_root.add_child(sprite)
	return sprite

## Sevina's camera strike in the Brain fight.
func _step_camera(delta: float) -> void:
	if fight != "brain" or _fight_held or _fight_ending:
		return
	_camera_left -= delta
	if _camera_left > 0.0:
		return
	_camera_left = CAMERA_EVERY
	var targets := SmokvaBrawler._hostiles_of(get_tree(), teams, 1).filter(func(n: Node2D) -> bool: return n.visible and area(n.global_position) == "brain")
	if targets.is_empty():
		return
	var target: Node2D = targets[randi() % targets.size()]
	var shot := CameraSpear.new(self, marker("brain_rect_origin") + CAMERA_AT, target.global_position + Vector2(0, -8))
	shot.add_to_group(FlagshipAdmin.FX_GROUP)
	actors_root.add_child(shot)

## The camera strike: the red line for CAMERA_WARN, then the spear down it.
## It waits while the fight is held for a scene.
class CameraSpear extends Node2D:
	var world: GameWorld
	## Her side in the world's teams (SevinaBoss sets it in the arena).
	var team := 1
	var from := Vector2.ZERO
	var dir := Vector2.DOWN
	var warn := FlagshipWorld.CAMERA_WARN
	var damage := FlagshipWorld.CAMERA_DAMAGE
	# The far screen on the bridge needs to reach across the whole room.
	var reach := FlagshipWorld.CAMERA_REACH
	var travelled := 0.0
	var spear: Sprite2D

	func _init(owner_world: GameWorld, start: Vector2, aim: Vector2) -> void:
		world = owner_world
		from = start
		dir = (aim - start).normalized()
		z_index = 899

	func _ready() -> void:
		spear = Sprite2D.new()
		spear.texture = load("res://assets/art/republic/spear.png") as Texture2D
		spear.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		spear.rotation = dir.angle() + PI / 2.0
		spear.visible = false
		add_child(spear)

	func _physics_process(delta: float) -> void:
		if not is_instance_valid(world) or world.get("_fight_held") == true:
			return
		if warn > 0.0:
			warn -= delta
			queue_redraw()
			return
		spear.visible = true
		travelled += FlagshipWorld.CAMERA_SPEED * delta
		var point := from + dir * travelled
		spear.position = point - dir * 13.0
		for body in SmokvaBrawler._hostiles_of(get_tree(), world.get("teams"), team):
			if (body.global_position + Vector2(0, -8)).distance_to(point) <= FlagshipWorld.CAMERA_HIT:
				body.take_damage(damage, point)
				queue_free()
				return
		if travelled >= reach:
			queue_free()
		queue_redraw()

	func _draw() -> void:
		if warn <= 0.0:
			return
		var to := from + dir * reach
		# Dashed, as at Krpa; it brightens as the strike comes.
		var a := 0.35 + 0.5 * (1.0 - warn / FlagshipWorld.CAMERA_WARN)
		var n := 24
		for i in n:
			if i % 2 == 0:
				draw_line(from.lerp(to, float(i) / n), from.lerp(to, float(i + 1) / n), Color(0.95, 0.2, 0.2, a), 2.0)

## Miško's steam in the Brain fight: two grates at a time.
func _step_steam(delta: float) -> void:
	if fight != "brain" or _fight_held or _fight_ending:
		return
	# The steam comes from Miško's hand-lever: with him down it stops.
	if not foes.any(func(f) -> bool: return is_instance_valid(f) and (f as Enemy).enemy_id == "admin_misko" and (f as Enemy).health > 0):
		return
	_steam_left -= delta
	if _steam_left > 0.0:
		return
	_steam_left = STEAM_EVERY
	var picks := GRATES.duplicate()
	picks.shuffle()
	for g: Vector2 in picks.slice(0, 2):
		var at := marker("brain_rect_origin") + g
		var ring := FlagshipAdmin.Ring.new(at, STEAM_RADIUS, Color(0.95, 0.95, 1.0, 0.55), self)
		ring.add_to_group(FlagshipAdmin.FX_GROUP)
		actors_root.add_child(ring)
		get_tree().create_timer(STEAM_WARN, false, true).timeout.connect(_vent.bind(at, ring))

func _vent(at: Vector2, ring: Node2D) -> void:
	if is_instance_valid(ring):
		ring.queue_free()
	if fight != "brain" or _fight_held:
		return
	for body in SmokvaBrawler._hostiles_of(get_tree(), teams, 1):
		if body.global_position.distance_to(at) <= STEAM_RADIUS:
			body.take_damage(STEAM_DAMAGE, at)

## Into the armoury: the KUD are there; the scene, then its guard.
func _to_armoury() -> void:
	player.respawn_position = marker("arm_door_at")
	player.respawn_location_name = "the armoury"
	_hold_party(true)
	_scene(_lines(ARMOURY_INTRO), func() -> void:
		_hold_party(false)
		start_fight("armoury"))

## After the hangar: the KUD go to wait in the armoury; the Lastans may go
## up either ladder.
func _split() -> void:
	_refresh_status()
	GameState.notify(SPLIT_HINT)

## Onto the gun deck for its fight: the scene, then the crew.
func _to_gun_deck() -> void:
	player.respawn_position = marker("gg_mc_at")
	player.respawn_location_name = "the gun deck"
	_hold_party(true)
	_scene(_lines(GUN_DECK_INTRO), func() -> void:
		_hold_party(false)
		start_fight("gun_deck"))

func _on_health_changed(health: int, max_health: int) -> void:
	if health > 0:
		return
	if fight == "" or _fight_ending:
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
	_scene(_lines(LOST_LINES), func() -> void:
		GameState.restore_health()
		start_fight(id))

func _standing(list: Array) -> int:
	var count := 0
	for f in list:
		# Freed foes stay in the list; check before treating one as an Enemy.
		if is_instance_valid(f) and not (f as Node).is_queued_for_deletion() and (f as Enemy).health > 0:
			count += 1
	return count

# ---------- doors ----------


## A door between rooms (E). The gun deck must be won before its far door
## opens (the user's call): the party fights its own room first, then may go
## and help the KUD, whose armoury fight has gone on all along.
class Door extends Node2D:
	var title := ""
	var action: Callable

	func _init(id: String, prompt: String, at: Vector2, on_use: Callable) -> void:
		name = id
		title = prompt
		action = on_use
		position = at

	func _ready() -> void:
		add_to_group("interactable")

	func get_interaction_text() -> String:
		return title

	func get_interaction_position() -> Vector2:
		return global_position

	func interact(_actor: Node) -> void:
		if action.is_valid():
			action.call()

func _build_doors() -> void:
	for id: String in DOORS:
		var entry: Array = DOORS[id]
		if markers.has(id) and (String(entry[0]) == "" or markers.has(String(entry[0]))):
			actors_root.add_child(Door.new("Door_" + id, String(entry[1]), marker(id), go_through.bind(id)))

## True while the room the party is in has its fight on: its doors stay shut.
func room_fight_on() -> bool:
	var room := area()
	return fight != "" and room == String(FIGHTS[fight]["area"])

func go_through(id: String) -> void:
	if room_fight_on():
		GameState.notify("Not while this room's fight is on. Finish it first.")
		return
	if id == "arm_exit_at" and not (has_flag(GUN_DECK_FLAG) and has_flag(ARMOURY_FLAG)):
		GameState.notify("The blast door to the Brain stays shut until both the gun deck and the armoury are won.")
		return
	if id == "brain_stairs_at" and not has_flag(BRAIN_FLAG):
		GameState.notify("Not with her Admins between you and the stairs.")
		return
	var entry: Array = DOORS[id]
	var to := _walkable(marker(String(entry[0])) + (entry[2] as Vector2))
	# Up to the bridge the MC goes alone; the others hold the stairs.
	if id == "brain_stairs_at" and not has_flag(BRIDGE_FLAG):
		_move_mc(to)
		_refresh_status()
		_to_bridge()
		return
	move_player(to)
	_refresh_status()
	var room := area()
	# Into a room not yet won: its fight starts.
	if fight == "" and room == "gun_gallery" and not has_flag(GUN_DECK_FLAG):
		_to_gun_deck()
	elif fight == "" and room == "armoury" and not has_flag(ARMOURY_FLAG):
		_to_armoury()
	elif fight == "" and room == "brain" and not has_flag(BRAIN_FLAG):
		_to_brain()

## The warden's net holds whom it lands on.
func movement_factor(_at: Vector2, mover: Node = null) -> float:
	return 0.0 if FlagshipAdmin.netted(mover) else 1.0

## During a fight a fighter never picks someone of its own team.
func nearest_hostile(origin: Vector2, radius: float) -> Enemy:
	var nearest: Enemy
	var best := radius
	for node in get_tree().get_nodes_in_group("damageable"):
		if not node is Enemy or not node.visible or node.is_queued_for_deletion():
			continue
		if fight != "" and teams.team_of(node) == 0:
			continue
		if area((node as Node2D).global_position) != area(origin):
			continue
		var distance := origin.distance_to((node as Node2D).global_position)
		if distance < best:
			nearest = node
			best = distance
	return nearest

func _physics_process(delta: float) -> void:
	if player != null and not get_tree().paused:
		_check_wave()
		_step_steam(delta)
		_step_camera(delta)
	if fight != "":
		teams.step_shields(delta)
	if _camera != null and player != null:
		var id := area()
		if id != _camera_area:
			_camera_area = id
			refresh_camera()
			_refresh_status()

# ---------- scenes ----------


func _ui() -> GameUI:
	return get_tree().get_first_node_in_group("game_ui") as GameUI

func _refresh_status() -> void:
	var ui := _ui()
	if ui != null:
		ui.refresh_location()

func _line(speaker: String, text: String) -> Dictionary:
	var focus: Node2D = null
	match speaker:
		"You":
			focus = player
		"Donat":
			focus = party_donat
		"Opto":
			focus = party_opto
		_:
			for id: String in ALLIES:
				if ALLIES[id][0] == speaker and allies.has(id) and is_instance_valid(allies[id]):
					focus = allies[id]
			for foe in foes:
				if is_instance_valid(foe) and String(foe.definition.get("name", "")) == speaker:
					focus = foe
	return {"speaker": speaker, "text": text, "focus": focus}

func _lines(pairs: Array) -> Array:
	return pairs.map(func(pair: Array) -> Dictionary: return _line(pair[0], pair[1]))

func _scene(lines: Array, finished: Callable = Callable()) -> void:
	var ui := _ui()
	if ui != null:
		ui.play_scene(lines, finished)
	else:
		for line: Dictionary in lines:
			GameState.notify(String(line["text"]))
		if finished.is_valid():
			finished.call()

func _tell(speaker: String, text: String) -> void:
	_scene([_line(speaker, text)])
