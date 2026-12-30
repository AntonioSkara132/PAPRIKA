class_name KalafatWorld
extends GameWorld

## Kalafat, Breecia's main shipyard and the home port of the flagship, held by
## the rebel Bojko. Built by tools/build_kalafat_world.py from the approved
## concept (tools/create_kalafat_concept.py).
##
## Outside: the landing pads with the Lasta and two parked escorts, the control
## tower and the arsenal in the north-west, the fleet berths with the cruiser,
## two battleships and two escorts in the west, the Admiralty on the north side
## of the emerald square, the crane yard and the three building berths in the
## south, the great dock with the flagship in the north-east, and the civil
## harbour on the sea.
##
## The separate areas lie below the outside on the same map and are joined to
## it and to each other by the numbered connections of the levels sheet
## (LINKS). The townspeople, workers, sentries and the newspaper seller are
## there (PEOPLE, SENTRIES). Bojko and his six hackers stand on the square's
## sq_ markers (the story below); the map's older markers hacker_h1 ...
## hacker_h6 and bojko, from the overview sheet, are not used.
##
## The story so far, each step a flag with FLAG_PREFIX (the Lasta comes here
## from Phoenix after PhoenixCouncil's "war_news"):
##  - "arrived": the Lasta lands on the pads with the MC, Donat, Opto, Olgra
##    and Malko; Sergeant Dragan and two sentries wait there and take Olgra and
##    Malko to Bojko on the square (arrival_scene). From here on the party is
##    the MC with Donat and Opto; Olgra and Malko walk ahead of them. Pero,
##    the newspaper seller, falls quiet while Olgra passes him.
##  - The meeting on the square (square_scene): Bojko at Gregorio's statue in
##    a black mourning coat, with six hackers behind him, calls Olgra and Malko
##    the ones who took the Protector's life; Bojko offers a duel of champions
##    and Malko takes it. The duel follows at once (KalafatDuel): Malko and
##    Bojko fight on their own while the party watches, and halfway through
##    Bojko opens his coat over Gregorio's Istrator armour.
##  - "square_met" with "duel_lost" (Malko beaten) or "duel_malko_won", and
##    "duel_at_<x>_<y>_<x>_<y>" (where Malko and Bojko stood at the end) are
##    set together when the duel ends; the meeting and the duel are not saved
##    before that, so a save from during them loads before the meeting.
##    Afterwards the beaten one kneels where he fell; Bojko, the hackers, Olgra
##    and Malko stay where they are.
##  - Malko beaten: the scene after the duel follows at once (after_duel_scene;
##    a load before the choice plays it again). The MC offers to fight Bojko once
##    more, and the player chooses who fights Bojko: the MC or Olgra.
##    The choice sets "second_choice_mc" or "second_choice_olgra" and saves.
##  - The second fight (KalafatSecondFight, start_second_fight): the player
##    controls the chosen fighter against Bojko in the Istrator armour; nobody
##    else joins. A defeat loads the save made at the choice, so the fight
##    starts again. A win sets "second_won_mc" or "second_won_olgra" and
##    "second_at_<x>_<y>" (where Bojko knelt), and saves. Malko beating Bojko
##    is not designed yet.
##  - "fleet_launched": the scene after the win follows at once, the same in
##    both versions (yield_scene): Bojko yields, a messenger brings the watch
##    on Krpa's signal that Sevina's fleet is off Krpa, and Olgra sends every
##    ship to Phoenix. The flag is set and saved when it ends; a load before
##    that plays it again.
##  - After "fleet_launched" the Lasta's ramp on the pads ("lasta_ramp",
##    board_lasta) takes the party aboard for the flight back to Phoenix
##    (LastaFlightWorld with `home` on; Main's lasta_flight_requested).

signal lasta_flight_requested

const MAP := "res://maps/kalafat.tmj"
const OUTSIDE_RECT := Rect2(0, 0, 1500, 896)

## Titles of the separate areas, by the area ids of the map's rect markers.
const AREAS := {
	"tower_ground": "CONTROL TOWER · KALAFAT",
	"tower_signal": "SIGNAL ROOM · KALAFAT",
	"arsenal": "ARSENAL · KALAFAT",
	"adm_hall": "ADMIRALTY · OFFICERS' HALL",
	"adm_gallery": "ADMIRALTY · PORTRAIT GALLERY",
	"adm_maproom": "ADMIRALTY · MAP ROOM",
	"skeleton": "THE SKELETON SHIP · KALAFAT",
	"cradle": "THE CRADLE FLOOR · GREAT DOCK",
	"drain": "SERVICE DRAIN · KALAFAT",
}

## Each place to use, and the marker its other end puts the party on. The
## numbers are the connections of the levels sheet.
const LINKS := {
	"tower_entrance": "tower_door_at",            # 1
	"tower_door": "tower_entrance_at",
	"tower_stairs": "signal_stairs_at",           # 2
	"signal_stairs": "tower_stairs_at",
	"arsenal_entrance": "arsenal_door_at",        # 3
	"arsenal_door": "arsenal_entrance_at",
	"adm_west_entrance": "gallery_west_door_at",  # 4
	"gallery_west_door": "adm_west_entrance_at",
	"adm_front_entrance": "hall_front_door_at",   # 5
	"hall_front_door": "adm_front_entrance_at",
	"hall_stairs": "gallery_stairs_down_at",      # 6
	"gallery_stairs_down": "hall_stairs_at",
	"gallery_stairs_up": "maproom_stairs_at",     # 7
	"maproom_stairs": "gallery_stairs_up_at",
	"adm_east_entrance": "hall_east_door_at",     # 8
	"hall_east_door": "adm_east_entrance_at",
	"skeleton_ladder": "deck_ladder_at",          # 9
	"deck_ladder": "skeleton_ladder_at",
	"rim_ladder_w": "cradle_ladder_w_at",         # 10
	"cradle_ladder_w": "rim_ladder_w_at",
	"rim_ladder_e": "cradle_ladder_e_at",         # 11
	"cradle_ladder_e": "rim_ladder_e_at",
	"drain_grate_entrance": "drain_grate_at",     # 12
	"drain_grate": "drain_grate_entrance_at",
	"drain_hatch": "cradle_hatch_at",             # 13
	"cradle_hatch": "drain_hatch_at",
}

## The connection number of each link, for the smoke test and the report.
const LINK_NUMBERS := {
	1: ["tower_entrance", "tower_door"], 2: ["tower_stairs", "signal_stairs"],
	3: ["arsenal_entrance", "arsenal_door"], 4: ["adm_west_entrance", "gallery_west_door"],
	5: ["adm_front_entrance", "hall_front_door"], 6: ["hall_stairs", "gallery_stairs_down"],
	7: ["gallery_stairs_up", "maproom_stairs"], 8: ["adm_east_entrance", "hall_east_door"],
	9: ["skeleton_ladder", "deck_ladder"], 10: ["rim_ladder_w", "cradle_ladder_w"],
	11: ["rim_ladder_e", "cradle_ladder_e"], 12: ["drain_grate_entrance", "drain_grate"],
	13: ["drain_hatch", "cradle_hatch"],
}

const LINK_TEXT := {
	"tower_entrance": "Enter the control tower", "tower_door": "Go out to the pads",
	"tower_stairs": "Climb to the signal room", "signal_stairs": "Go down to the ground room",
	"arsenal_entrance": "Enter the arsenal", "arsenal_door": "Go out to the fleet berths",
	"adm_west_entrance": "Climb the back stair to the gallery", "gallery_west_door": "Go down the back stair",
	"adm_front_entrance": "Enter the Admiralty", "hall_front_door": "Go out to the square",
	"hall_stairs": "Climb to the portrait gallery", "gallery_stairs_down": "Go down to the officers' hall",
	"gallery_stairs_up": "Climb to the map room", "maproom_stairs": "Go down to the gallery",
	"adm_east_entrance": "Enter by the east door", "hall_east_door": "Go out by the east door",
	"skeleton_ladder": "Climb onto the skeleton's deck", "deck_ladder": "Climb down to the berth",
	"rim_ladder_w": "Climb down into the dock", "cradle_ladder_w": "Climb up to the dock rim",
	"rim_ladder_e": "Climb down into the dock", "cradle_ladder_e": "Climb up to the dock rim",
	"drain_grate_entrance": "Lift the grate and climb down", "drain_grate": "Climb up through the grate",
	"drain_hatch": "Climb up through the hatch", "cradle_hatch": "Open the hatch and climb down",
}

## Things to look at, by marker.
const LOOKS := {
	"look_statue": "Gregorio in obsidian, draped in black cloth. Someone has tied the cloth with a sailor's knot.",
	"look_notice_board": "Notices of the rebel command: 'The yard is shut. The fleet stays in Kalafat. — Bojko.'",
	"look_fountain_w": "A fountain of red stone. Coins of three republics lie at the bottom.",
	"look_fountain_e": "The east fountain. The water is warm from the pipes under the square.",
	"look_flagship": "The flagship on its cradle, three times the length of the Lasta. Its guns point at the sky.",
	"look_cruiser": "A cruiser on its landing legs. The crew sit on the ramp and watch the square.",
	"look_cargo_quay": "The civil quay: crates of fish, timber and lamp oil. The sea is for traders only.",
	"look_duty_desk": "The duty ledger: arrivals, departures, and since last week only one word, 'held'.",
	"look_signal_flags": "Signal flags in their pigeonholes, red, white and black.",
	"look_signal_lamp": "The great signal lamp. Its shutters are tied shut.",
	"look_telescope": "A brass telescope pointed at the sky lanes to the Republic.",
	"look_log": "The signal log. The last entry: 'No answer to Phoenix.'",
	"look_racks": "Racks of swords and spears, oiled and counted.",
	"look_bows": "Bows hung on pegs, and quivers full of red-fletched arrows.",
	"look_arrows": "Crates of arrows, stamped with the fleet's anchor.",
	"look_grindstone": "The armourers' grindstone, still wet.",
	"look_long_table": "The officers' long table. Twenty places, and maps weighed down with cups.",
	"look_hearth": "The hearth. Burnt orders lie in the ash.",
	"look_guard_rack": "The guardroom's weapon rack. Two spears are missing.",
	"look_orderlies": "Orderlies' desks with bundles of dispatches, all unsent.",
	"look_portraits": "The admirals of Breecia, two hundred years of them.",
	"look_admiral": "The first admiral, in obsidian, with one hand on a ship's wheel.",
	"look_chart_chest": "The captains' chart chest. It is locked.",
	"look_clerks": "Clerks' desks, ink dry in the pots.",
	"look_map_table": "The map of Breecia with ship models. Every ship of the fleet stands on Kalafat.",
	"look_telescope_bay": "From the bay window you can see the whole square.",
	"look_clock_ladder": "A ladder up into the clock works.",
	"look_charts": "Charts of the sky lanes, rolled in pigeonholes.",
	"look_engine_mounts": "Three empty engine mounts. The engines were never fitted.",
	"look_gaps": "Between the beams you look straight down to the berth bed.",
	"look_bow": "The planked bow section, the only part of the hull with a floor.",
	"look_hull": "The flagship's hull over your head, held up by the cradle and the shores.",
	"look_shores": "Timber shores as thick as a man, wedged against the hull.",
	"look_pump": "The dock pump. It keeps the cradle floor dry.",
	"look_tool_store": "The tool store: crates, a bench, hoses and cable drums.",
	"look_door_drive": "The drive of the hangar doors. Its brake is chained.",
	"look_trench": "The cable trench along the keel line.",
	"look_sump": "The sump. Water drips into it from the crane yard above.",
	"look_valves": "Valve wheels painted red. One is chained.",
	"look_props": "Timber props holding up the tunnel roof.",
}

const LASTA_TEXTURE := "res://assets/art/otpornik/lasta.png"
const LASTA_SCALE := 0.75

## Kalafat's people, a few days after Gregorio's death. The town has heard
## that traitors murdered the Protector and that Bojko vows revenge; everyone
## wears a black armband. Loyal shipwrights and officers believe Bojko, some
## dock workers are quietly unsure, the older Lenovijan workers say little, and
## the merchants want the harbour open. The NPC markers (npc_*) and the bench
## seats (seat_*) are placed by tools/build_kalafat_world.py; the art is from
## tools/create_kalafat_people.py.
##
## Each person: "art" (a PNG in PEOPLE_ART), "name" (empty for figures nobody
## can talk to), "lines" taken in turn, "olgra" (the line instead of the turn's
## line while Olgra stands near), "seat" (drawn seated on the bench at the
## seat_<id without npc_> marker), "stops" (a walker's further stops
## <id>_1 ... <id>_N).
const PEOPLE_ART := "res://assets/art/kalafat/people/"
const OLGRA_NEAR := 100.0
const PEOPLE := {
	# the square
	"npc_ruza": {"name": "Widow Ruža", "art": "candle_woman", "lines": [
		"One candle for the Protector, one for my husband. He served on the flagship for twenty years.",
		"Bojko says traitors did it. Traitors or not, the candles cost the same.",
		"The Second Fleet is coming, they say. I've buried one sailor. I don't want to bury the rest."],
		"olgra": "You're the new President. My husband would have saluted you. I'll light another candle instead."},
	"npc_candles": {"art": "citizen_3"},
	"npc_lovro": {"name": "Lovro", "art": "student", "lines": [
		"The notice says the yard is shut. Last week's notice said it was open. Same seal on both.",
		"At the academy they say the Second Fleet left Papus five days ago. Others say three. Nobody here knows.",
		"I copy every notice into my book. Someone should remember what they said."],
		"olgra": "Madam President! Is it true, what the board says? ...Sorry. I shouldn't ask."},
	"npc_vesna": {"name": "Gospa Vesna", "art": "citizen_6_seated", "seat": true, "lines": [
		"Black armbands on every sleeve. My grandson asked whose funeral it is. I told him: everyone's.",
		"The harbour's shut and fish cost twice what they did. Mourning is dear."]},
	"npc_bench_nw": {"art": "citizen_0_seated", "seat": true},
	"npc_bench_s": {"art": "citizen_2_seated", "seat": true},
	"npc_bench_se": {"art": "merchant_seated", "seat": true},
	"npc_bench_sw": {"art": "student_seated", "seat": true},
	"npc_fountain_w": {"art": "citizen_1"},
	"npc_marin": {"name": "Marin", "art": "citizen_5", "lines": [
		"I carried stone for that statue when I was young. Now they've wrapped it in black.",
		"Bojko vows revenge, the paper says. On whom, it doesn't say."]},
	"npc_stroll_a": {"name": "Townswoman", "art": "citizen_7", "stops": 2, "lines": [
		"They hung black cloth over every door. I had to borrow mine.",
		"My husband says Bojko will save us. I asked him from what. He didn't answer."]},
	"npc_stroll_b": {"name": "Townsman", "art": "citizen_4", "stops": 2, "lines": [
		"The sailors say the Republic's Second Fleet left Papus. Under Sevina, they say.",
		"Bojko's men hold every gate. For our safety, they say."]},
	# the fleet berths
	"npc_niksa": {"name": "Bosun Nikša", "art": "dock_hand_1", "lines": [
		"The crews sleep by their ships. Orders are to be ready to lift at one word. Nobody has said the word.",
		"Bojko came down to the berths himself and shook every hand. He was the Protector's man to the end.",
		"Whoever killed the Protector, the fleet will make them answer for it."],
		"olgra": "Madam President. The crews are at their ships, as ordered."},
	"npc_zarko": {"name": "Žarko", "art": "fuel_man", "lines": [
		"Fuel for a whole fleet, and orders to burn none of it.",
		"The Second Fleet? Let them come. Our tanks are full.",
		"Don't smoke near me. That's not advice."]},
	"npc_crew_1": {"art": "dock_hand_0"},
	"npc_crew_2": {"art": "worker"},
	"npc_fuel_2": {"art": "fuel_man"},
	"npc_crew_3": {"art": "dock_hand_1"},
	"npc_crew_4": {"art": "worker"},
	# the crane yard
	"npc_tonci": {"name": "Tonči", "art": "crane_man", "lines": [
		"From the crane cab you can see the whole yard. Lately there's not much to see.",
		"Traitors, the paper says. Which traitors? Nobody gives a name. That bothers me.",
		"Keep that to yourself. Bojko's sentries have good ears."],
		"olgra": "Madam President... I've nothing to say. I lift plates."},
	"npc_emil": {"name": "Old Emil", "art": "lenovijan_worker", "lines": [
		"...",
		"I worked this yard in the war. I don't talk about the war.",
		"Mourning. Yes. We mourned in Lenovija too. Nobody draped any statues for us."],
		"olgra": "Hm. A President on foot in the yard. That's new."},
	"npc_plates_1": {"art": "plate_carrier"},
	"npc_plates_2": {"art": "plate_carrier"},
	"npc_crane_2": {"art": "crane_man"},
	# the building berths
	"npc_ante": {"name": "Master Ante", "art": "shipwright", "lines": [
		"The flagship's refit is half done. Bojko wants her ready before the Second Fleet arrives. She'll be ready.",
		"Traitors killed the Protector. Bojko will find them, and I'd lend him my best caulking iron for it.",
		"Mind the plates. They're still hot from the forge.",
		"That patched thing on the landing pad is yours? I have plates over. Bring gold and I'll make her decent."],
		"olgra": "Madam President. The yard works for the fleet, and the fleet answers to Bojko now."},
	"npc_wright_2": {"art": "shipwright"},
	"npc_rivet_2": {"art": "riveter"},
	"npc_plates_3": {"art": "plate_carrier"},
	# the great dock's rim
	"npc_mirko": {"name": "Mirko", "art": "dock_hand_0", "lines": [
		"Keep your voice down on the rim. The sentries hear everything.",
		"The Protector died, and the same night Bojko had the flagship. Quick work, for a man in mourning.",
		"A refit, they call it. We're fitting her for war."],
		"olgra": "...Madam President. I didn't say anything. Did I?"},
	"npc_rim_1": {"art": "dock_hand_1"},
	"npc_rim_2": {"art": "worker"},
	"npc_rim_3": {"art": "dock_hand_0"},
	"npc_rim_4": {"art": "worker"},
	# the civil harbour
	"npc_frane": {"name": "Barba Frane", "art": "fisherman", "lines": [
		"The fish don't wear armbands. I tied one on the boat anyway.",
		"Forty years I've fished off Kalafat. Protectors come and go. The fish stay."]},
	"npc_fisher_2": {"art": "fisherman"},
	"npc_kata": {"name": "Kata", "art": "fish_seller", "lines": [
		"Fresh fish! Well, yesterday's. The harbour's shut, so it's all yesterday's now.",
		"Bojko this, the Republic that. Open the harbour and let me sell."],
		"olgra": "Madam President, if you've come to open the harbour, I'll give you a fish for free."},
	"npc_luksic": {"name": "Mr. Lukšić", "art": "merchant", "lines": [
		"Three ships of lamp oil wait out at sea. They can't land, and I pay for every day.",
		"Black cloth is sold out in all of Kalafat. Nothing else sells at all.",
		"Whoever holds the harbour, I only ask that it's open."]},
	"npc_porter_1": {"art": "porter"},
	"npc_porter_2": {"art": "porter"},
	"npc_duje": {"name": "Duje", "art": "ferryman", "lines": [
		"My ferry ran to the outer islands. Bojko's sentries turned me back twice.",
		"The fleet waits in Kalafat and my ferry waits at the pier. We're all waiting for somebody."]},
	# the Admiralty
	"npc_vranic": {"name": "Captain Vranić", "art": "officer_0", "lines": [
		"The Protector was murdered by traitors. Commander Bojko will see that they answer for it.",
		"The flagship will be out of the cradle within days. The Second Fleet will find us ready.",
		"Civilians are rare in the officers' hall. Mind the maps."],
		"olgra": "Madam President. The hall is at your disposal. The commander is not here."},
	"npc_officer_2": {"art": "officer_1"},
	"npc_officer_3": {"art": "officer_2"},
	"npc_orderly": {"art": "clerk_1"},
	"npc_ivica": {"name": "Clerk Ivica", "art": "clerk_0", "lines": [
		"Three hundred dispatches since the Protector died, and none of them sent.",
		"I write what the Admiralty tells me to. I'm a clerk, not a judge."]},
	"npc_clerk_2": {"art": "clerk_0"},
	"npc_nada": {"name": "Nada", "art": "clerk_1", "lines": [
		"These are the captains' charts. The lanes from Papus are on the top shelf, and they've been well used this week.",
		"The chest is locked. Captain's orders. I only have the key to the ink."]},
	"npc_rukavina": {"name": "Commander Rukavina", "art": "officer_2", "lines": [
		"The Second Fleet left Papus under Sevina. By my count they're a week out, if they don't hurry.",
		"Every ship of ours is on this table, and every one stands in Kalafat. That's how Bojko wants it."],
		"olgra": "Madam President. Look at the table, if you like. Touch nothing."},
	"npc_officer_4": {"art": "officer_0"},
	# the control tower and the arsenal
	"npc_josko": {"name": "Signalman Joško", "art": "signalman", "lines": [
		"The lamp's shutters are tied. No signals in or out, except Bojko's.",
		"Phoenix has signalled twice. I'm not allowed to answer.",
		"From up here you can see the sky lanes. Nothing on them yet."]},
	"npc_mate": {"name": "Armourer Mate", "art": "armourer", "lines": [
		"Every sword oiled and counted, every bow strung. We've never been this ready, and I don't like it.",
		"The armbands came from this room too. We cut them from old banners."]},
	"npc_grgo": {"name": "Smith Grgo", "art": "smith", "lines": [
		"Edges for the whole fleet, one at a time. The stone never gets dry.",
		"Bojko says traitors. I sharpen. Asking questions isn't a smith's job."]},
	# the skeleton ship and the cradle floor
	"npc_sime": {"name": "Šime", "art": "riveter", "lines": [
		"Watch the gaps between the beams. It's a long way down to the bed.",
		"Bojko took the best riveters off this hull for the flagship. I'm what's left."]},
	"npc_rivet_3": {"art": "riveter"},
	"npc_rivet_4": {"art": "shipwright"},
	"npc_stipe": {"name": "Stipe", "art": "dock_hand_1", "lines": [
		"The pump keeps the cradle floor dry. If it stops, we swim.",
		"The flagship's hull is right above us. Don't look up too long, you'll get dizzy.",
		"Bojko comes down here himself to check the shores. He trusts nobody else with the flagship."]},
	"npc_cradle_2": {"art": "worker"},
	"npc_cradle_3": {"art": "dock_hand_0"},
}

## The sentries on the sentry_* posts, all in black armbands. They don't fight
## and have no collision. The ones with lines can be talked to, and with Olgra
## near they greet her stiffly and correctly (their "olgra" line, or
## SENTRY_OLGRA).
const SENTRY_OLGRA := "Madam President."
const SENTRIES := {
	"sentry_adm_front_w": {"name": "Sergeant Dragan", "art": "sentry_sergeant", "lines": [
		"The Admiralty is open. Keep to the halls and touch nothing.",
		"We wear black for the Protector. Bojko ordered it. We'd have worn it anyway."],
		"olgra": "Madam President. You may pass."},
	"sentry_adm_front_e": {"art": "sentry_guard"},
	"sentry_adm_east": {"art": "sentry_cossack"},
	"sentry_adm_west": {"art": "sentry_guard"},
	"sentry_square_ne": {"art": "sentry_cossack"},
	"sentry_square_sw": {"name": "Sentry", "art": "sentry_guard", "lines": [
		"Move along, please.",
		"Black armband or not, I'm on duty."]},
	"sentry_pad_lane": {"art": "sentry_cossack"},
	"sentry_pad_tower": {"art": "sentry_guard"},
	"sentry_berths_w": {"art": "sentry_cossack"},
	"sentry_berths_e": {"name": "Archer", "art": "sentry_archer", "lines": [
		"From here I can see every berth. Nothing moves without the commander knowing.",
		"No shooting in the yard. Unless ordered."]},
	"sentry_rim_n": {"name": "Sentry", "art": "sentry_cossack", "lines": [
		"Stay back from the edge. It's a long drop to the cradle floor.",
		"The flagship is under guard day and night."]},
	"sentry_rim_ne": {"art": "sentry_guard"},
	"sentry_rim_s": {"art": "sentry_archer"},
	"sentry_rim_sw": {"art": "sentry_cossack"},
}

## Pero, the newspaper seller on the pad lane. He shouts the headline every
## SHOUT_EVERY seconds, and stops while Olgra is near him.
const SELLER_NAME := "Pero"
const HEADLINE := "Breaking news! The Protector murdered by traitors! KUD hero Bojko vows revenge!"
const SELLER_LINES := [
	"One coin for the paper. Same front page as yesterday, but the black edge is wider.",
	"Everybody buys it. Nobody reads past the headline.",
	"Who were the traitors? It doesn't say. Page two is the fish prices."]
const SELLER_OLGRA := "Madam President... I only sell what they print. For you the paper's free."
const SHOUT_EVERY := 7.0
const SHOUT_HOLD := 3.0
const SHOUT_COLOR := Color("ffe680")

const FLAG_PREFIX := "kalafat_"
const STORY_ART := "res://assets/art/phoenix/"
## The six hackers behind Bojko, on sq_h1 ... sq_h6: the former KinderYouth
## pupils the squad beat on the crater galleries in the storm (KyHackers).
## Olgra fought Hutsul and Csikós there, Donat fought Ie, Kapa and Sukman, and
## the MC fought Valach, their leader. Each has a picture (hacker_<id>), a
## name and two lines that take turns when the MC talks to them.
const HACKERS := ["hacker_csikos", "hacker_hutsul", "hacker_ie", "hacker_kapa", "hacker_sukman", "hacker_valach"]
const HACKER_TALK := {
	"hacker_valach": {"name": "Valach", "lines": [
		"You again. Last time you had the storm on your side.",
		"This time the Commander stands with us."]},
	"hacker_hutsul": {"name": "Hutsul", "lines": [
		"My axe still comes back to my hand. Remember that.",
		"Olgra knocked me off the gallery once. There's no gallery here."]},
	"hacker_kapa": {"name": "Kapa", "lines": [
		"Three knives. Your friend Donat only ever saw two of them coming.",
		"We were children when Gregorio took us. Bojko at least asks."]},
	"hacker_ie": {"name": "Ie", "lines": [
		"Tell Donat I still owe him for the teachers' floor.",
		"Olgra was a pupil like us. Now she's President. Funny how that goes."]},
	"hacker_csikos": {"name": "Csikós", "lines": [
		"Don't laugh. I've practised with the whip since the storm.",
		"If this goes badly, I was never here."]},
	"hacker_sukman": {"name": "Sukman", "lines": [
		"I sang the anthem while Donat fought us. He didn't like it.",
		"Bojko says we'll sing it in Phoenix again. I hope he's right."]},
}
## The townspeople watching from the square's edges, on sq_crowd_1 ... sq_crowd_8.
const CROWD := ["citizen_0", "citizen_2", "dock_hand_0", "citizen_5", "worker", "citizen_6", "student", "lenovijan_worker"]
## The square's people who stand at its edges (<id>_edge) while Bojko holds the statue.
const EDGE_PEOPLE := ["npc_ruza", "npc_candles", "npc_stroll_a", "npc_stroll_b", "npc_lovro", "npc_fountain_w"]
## How fast Dragan, Olgra and Malko walk to the square, in px per second.
const ESCORT_SPEED := 42.0
## The square scene starts when the controlled body comes this close to the
## point between Olgra and Malko.
const SQUARE_TRIGGER := 110.0
## What Olgra and Malko say when talked to before the meeting.
const BEFORE_LINES := {
	"Olgra": "Stay close behind us. Let Bojko do the talking first.",
	"Malko": "Whatever Bojko says, keep your hands still.",
}
## Bojko on the square in his mourning coat, and the beaten fighter on one knee.
const BOJKO_MOURNING := "res://assets/art/kalafat/people/bojko_mourning.png"
const MALKO_KNEELING := "res://assets/art/kalafat/people/malko_kneeling.png"
const BOJKO_KNEELING := "res://assets/art/kalafat/people/bojko_kizaru_kneeling.png"
const DUEL_AT := "duel_at_"

var markers: Dictionary = {}
var area_rects: Dictionary = {}
var party: TravelParty
var party_donat: DonatFighter
var party_opto: OptoFighter
var lasta_sprite: Sprite2D
var _spots: Dictionary = {}
## Every person by marker id (PEOPLE, SENTRIES and "newspaper_seller").
var people: Dictionary = {}
var seller: StationStaff
## The seller's last shout, for the smoke test.
var last_shout := ""
var _talks: Dictionary = {}
var _shout_label: Label
var _shout_left := 1.0
## The story's people: Olgra and Malko (who came on the Lasta) and Bojko,
## with the hackers and the crowd on the square.
var olgra: StationStaff
var malko: StationStaff
var bojko: StationStaff
var hackers: Array[StationStaff] = []
var crowd: Array[Node2D] = []
## True while Pero has gone quiet for Olgra, and whether he ever has (for the smoke test).
var seller_quiet := false
var seller_went_quiet := false
var _scene_on := false
var _walks: Array[Tween] = []
## Malko's duel with Bojko while it runs.
var duel: KalafatDuel
## The second fight while it runs, and Olgra's fighter while she fights it.
var second: KalafatSecondFight
var party_olgra: OlgraFighter

## The end of one scene in the scene box (_say_lines). Each scene has its own,
## so a scene cancelled by a load (GameUI.cancel_scene drops its callback)
## never resumes, and no later scene wakes it.
class SceneDone extends RefCounted:
	signal fired
	func fire() -> void:
		fired.emit()

func _ready() -> void:
	add_to_group("game_world")
	actors_root = Node2D.new()
	actors_root.name = "Actors"
	add_child(actors_root)
	tiled_loader = TiledLoader.new()
	tiled_loader.name = "TiledWorld"
	add_child(tiled_loader)
	if not tiled_loader.load_map(MAP):
		push_error("Kalafat map could not be loaded.")
		return
	move_child(tiled_loader, 0)
	# The space between the separate areas is black.
	var dark := ColorRect.new()
	dark.name = "Dark"
	dark.color = Color.BLACK
	dark.position = Vector2(-640, -360)
	dark.size = tiled_loader.map_size + Vector2(1280, 720)
	dark.z_index = -20
	add_child(dark)
	move_child(dark, 0)
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(MAP))
	for layer: Dictionary in data["layers"]:
		if layer["name"] == "Markers":
			for point: Dictionary in layer["objects"]:
				markers[point["name"]] = Vector2(point["x"], point["y"])
	for id: String in AREAS:
		area_rects[id] = Rect2(marker(id + "_rect_origin"), marker(id + "_rect_end") - marker(id + "_rect_origin"))
	_spawn_player(marker("arrival"), "res://art/concepts/source/player.png")
	player.respawn_position = marker("respawn")
	player.respawn_location_name = "Kalafat"
	var lasta_at := marker("lasta_at")
	lasta_sprite = _sprite_at(LASTA_TEXTURE, lasta_at, LASTA_SCALE, lasta_at.y + 112.0 * LASTA_SCALE)
	lasta_sprite.name = "Lasta"
	_spawn_spots()
	_spawn_people()
	_spawn_story()
	apply_loaded_state()

func marker(id: String) -> Vector2:
	return Vector2(markers.get(id, GameState.KALAFAT_ARRIVAL))

func has_marker(id: String) -> bool:
	return markers.has(id)

## Which area `at` is in (the controlled body by default): "outside", a key of
## AREAS, or "" for the empty space between the areas.
func area(at: Vector2 = Vector2.INF) -> String:
	var spot := controlled_actor().global_position if at == Vector2.INF and player != null else at
	if OUTSIDE_RECT.has_point(spot):
		return "outside"
	for id: String in area_rects:
		if (area_rects[id] as Rect2).grow(32.0).has_point(spot):
			return id
	return ""

func _area_rect() -> Rect2:
	var id := area()
	return area_rects[id] if area_rects.has(id) else OUTSIDE_RECT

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
	if AREAS.has(id):
		return String(AREAS[id])
	return "KALAFAT · BREECIA"

func story_status_text() -> String:
	var body := party.controlled_name() if party != null else "your own body"
	return status() + " You are in %s." % body

func status() -> String:
	if has_flag(FLEET_LAUNCHED):
		return "The fleet flies to Phoenix to meet Sevina's fleet. Board the Lasta on the landing pads to fly back with it."
	if second_won() != "":
		return "%s beat Bojko in Gregorio's armour. What comes next is not built yet." % ("You" if second_won() == "mc" else "Olgra")
	if second_running():
		return "%s fights Bojko in Gregorio's armour for Breecia's fleet." % ("You" if second.who == "mc" else "Olgra")
	if second_choice() != "":
		return "The second fight with Bojko starts again."
	if duel_done() and has_flag("duel_lost"):
		return "Bojko beat Malko in Gregorio's armour. Answer Bojko and choose who fights him next."
	if duel_done():
		return "Malko beat Bojko in the duel. (This outcome is not designed yet.)"
	if duel != null and is_instance_valid(duel) and duel.running():
		return "Malko fights Bojko for Breecia's fleet. Watch the duel."
	if has_flag("arrived"):
		return "Bojko is waiting for Olgra on the square in front of the Admiralty. Follow her there."
	return "Kalafat, the fleet's shipyard. Bojko holds it."

func has_flag(id: String) -> bool:
	return GameState.defeated_persistent_enemies.has(FLAG_PREFIX + id)

func set_flag(id: String) -> void:
	if not has_flag(id):
		GameState.defeated_persistent_enemies.append(FLAG_PREFIX + id)
		GameState.military_changed.emit()

## A saved position counts only outside or inside one of the areas; the space
## between them is open on the walk grid but nobody can get there.
func _safe_loaded_position(saved: Vector2) -> Vector2:
	if saved.is_finite() and area(saved) != "" and tiled_loader.is_walkable_position(saved):
		return saved
	return marker("arrival")

func capture_player_position() -> void:
	GameState.remember_player_position(player.global_position)

func apply_loaded_state() -> void:
	_reset_story()
	player.global_position = _safe_loaded_position(GameState.player_position)
	player.velocity = Vector2.ZERO
	GameState.player_position = player.global_position
	_sync_party()
	for pair: Array in [["donat", party_donat], ["opto", party_opto]]:
		if is_instance_valid(pair[1]):
			GameState.apply_companion_health(pair[0], pair[1])
	sync()
	_camera_on(controlled_actor())
	refresh_camera()
	if not has_flag("arrived"):
		arrival_scene.call_deferred()
	elif second_won() != "" and not has_flag(FLEET_LAUNCHED):
		yield_scene.call_deferred()
	elif second_choice() != "" and second_won() == "":
		start_second_fight.call_deferred(second_choice())
	elif duel_done() and has_flag("duel_lost") and second_choice() == "":
		after_duel_scene.call_deferred()

## A load on Kalafat keeps this world (Main._load_saved_game) and cancels the
## scene on screen, so whatever the story was in the middle of stops here: the
## walks to the square, the duel, and the scene that will never end.
func _reset_story() -> void:
	for tween: Tween in _walks:
		if tween.is_valid():
			tween.kill()
	_walks.clear()
	if duel != null:
		duel.clear()
		duel.queue_free()
		duel = null
		_camera_on(player)
		_lock_party(false)
	_end_second_fight()
	_scene_on = false
	for who: StationStaff in [malko, bojko]:
		if is_instance_valid(who):
			who.visible = true
			who.add_to_group("interactable")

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

# ---------- places ----------

## Invisible places to use: the doors, stairs, ladders, the grate and the hatch
## between the areas, and things to look at.
class KalafatSpot extends Node2D:
	signal used(id: String)
	var spot_id := ""
	var text := ""

	func _ready() -> void:
		add_to_group("interactable")

	func get_interaction_text() -> String:
		return text

	func interact(_actor: Node) -> void:
		used.emit(spot_id)

func _spawn_spots() -> void:
	for id: String in LINKS:
		_add_spot(id, String(LINK_TEXT.get(id, "Go through")))
	for id: String in LOOKS:
		if markers.has(id):
			_add_spot(id, "Look")
	_add_spot(BOARD_SPOT, "Board the Lasta for Phoenix")
	_spots[BOARD_SPOT].global_position = marker("lasta_ramp")

func _add_spot(id: String, text: String) -> void:
	var spot := KalafatSpot.new()
	spot.name = "Spot_" + id
	spot.spot_id = id
	spot.text = text
	spot.global_position = marker(id)
	actors_root.add_child(spot)
	spot.used.connect(_on_spot)
	_spots[id] = spot

func spot(id: String) -> Node2D:
	return _spots.get(id) as Node2D

## Uses spot `id`: through its link to the other end, or a look at something.
func _on_spot(id: String) -> void:
	if id == BOARD_SPOT:
		board_lasta()
		return
	if LINKS.has(id):
		move_player(marker(LINKS[id]))
		return
	if LOOKS.has(id):
		GameState.notify(String(LOOKS[id]))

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

func _ui() -> GameUI:
	return get_tree().get_first_node_in_group("game_ui") as GameUI

# ---------- people ----------

func _spawn_people() -> void:
	seller = StationStaff.new()
	seller.name = "Person_newspaper_seller"
	seller.configure("kalafat:pero", SELLER_NAME, PEOPLE_ART + "newspaper_seller.png", marker("newspaper_seller"))
	seller.add_to_group("kalafat_people")
	actors_root.add_child(seller)
	seller.service_requested.connect(func(_id: String, _title: String) -> void: talk_to_seller())
	people["newspaper_seller"] = seller
	for id: String in PEOPLE:
		_spawn_person(id, PEOPLE[id])
	for id: String in SENTRIES:
		_spawn_person(id, SENTRIES[id])

## A person on marker `id`: a walker if it has stops, someone to talk to if it
## has lines, otherwise a figure without interaction.
func _spawn_person(id: String, info: Dictionary) -> void:
	var at := marker(id)
	var texture := PEOPLE_ART + String(info["art"]) + ".png"
	var node: Node2D
	if int(info.get("stops", 0)) > 0:
		var walker := KalafatWalker.new()
		walker.configure("kalafat:" + id, String(info["name"]), texture, at)
		var stops: Array = [{"at": at, "wait": 4.0}]
		for i in range(1, int(info["stops"]) + 1):
			stops.append({"at": marker("%s_%d" % [id, i]), "wait": 3.0 + float(i)})
		actors_root.add_child(walker)
		walker.start_route(self, stops, 1.0 + float(people.size() % 5))
		node = walker
	elif info.has("lines"):
		var staff := StationStaff.new()
		staff.configure("kalafat:" + id, String(info["name"]), texture, at)
		actors_root.add_child(staff)
		node = staff
	else:
		node = Node2D.new()
		var sprite := Sprite2D.new()
		sprite.texture = load(texture) as Texture2D
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sprite.centered = false
		sprite.position = Vector2(-sprite.texture.get_width() * 0.5, -sprite.texture.get_height() + 2)
		node.add_child(sprite)
		node.global_position = at
		node.z_index = 100 + int(at.y)
		actors_root.add_child(node)
	if node is StationStaff:
		node.service_requested.connect(func(_id: String, _title: String) -> void: talk_to(id))
	# Seated people stand on the open ground in front of their bench; the
	# picture is moved up onto the bench and drawn over it.
	if info.get("seat", false):
		(node.get_child(0) as Sprite2D).position += marker("seat_" + id.trim_prefix("npc_")) - at
	node.name = "Person_" + id
	node.add_to_group("kalafat_people")
	people[id] = node

## Whether Olgra stands within OLGRA_NEAR of `node`, in the same area.
func olgra_near(node: Node2D) -> bool:
	if not is_instance_valid(olgra) or not olgra.visible or not is_instance_valid(node):
		return false
	var at := olgra.global_position
	return at.distance_to(node.global_position) <= OLGRA_NEAR and area(at) == area(node.global_position)

## Who repairs the Lasta here.
const SHIPWRIGHT := "npc_ante"

func talk_to(id: String) -> void:
	var info: Dictionary = PEOPLE.get(id, SENTRIES.get(id, {}))
	if not info.has("lines"):
		return
	var node: Node2D = people[id]
	var text := next_line(id, info["lines"])
	if olgra_near(node) and (info.has("olgra") or SENTRIES.has(id)):
		text = String(info.get("olgra", SENTRY_OLGRA))
	var choices := []
	if id == SHIPWRIGHT and GameState.owns_lasta():
		choices = [{"label": "Repair the Lasta", "action": func() -> void:
			var ui := _ui()
			if ui != null:
				ui.open_service("shipyard_kalafat", String(GameData.LASTA_YARDS["kalafat"]["title"]))},
			{"label": "Not now", "action": Callable()}]
	_say(node, String(info["name"]), text, choices)

func talk_to_seller() -> void:
	_say(seller, SELLER_NAME, SELLER_OLGRA if olgra_near(seller) else next_line("newspaper_seller", SELLER_LINES))

func _say(node: Node2D, speaker: String, text: String, choices: Array = []) -> void:
	var lines := [{"speaker": speaker, "text": text, "focus": node}]
	var ui := _ui()
	if ui != null:
		ui.play_scene(lines, Callable(), choices)
	else:
		GameState.notify(text)

## The next line in turn for `who`, counting talks since the world loaded.
func next_line(who: String, lines: Array) -> String:
	var count: int = _talks.get(who, 0)
	_talks[who] = count + 1
	return String(lines[count % lines.size()])

## The seller's headline every SHOUT_EVERY seconds; he stops while Olgra is
## near him and starts again once she has gone by. And the square scene, once
## Olgra and Malko stand on the square and the party comes near them.
func _process(delta: float) -> void:
	_check_square()
	if not is_instance_valid(seller):
		return
	seller_quiet = olgra_near(seller)
	if seller_quiet:
		seller_went_quiet = true
		_shout_left = SHOUT_HOLD
		if is_instance_valid(_shout_label):
			_shout_label.queue_free()
		return
	_shout_left -= delta
	if _shout_left <= 0.0:
		seller_shout(HEADLINE)

func seller_shout(text: String) -> void:
	last_shout = text
	_shout_left = SHOUT_EVERY
	if is_instance_valid(_shout_label):
		_shout_label.queue_free()
	_shout_label = Label.new()
	_shout_label.text = text
	_shout_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_shout_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_shout_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_shout_label.position = Vector2(-75, -64)
	_shout_label.size = Vector2(150, 36)
	_shout_label.add_theme_font_size_override("font_size", 8)
	_shout_label.add_theme_color_override("font_color", SHOUT_COLOR)
	_shout_label.add_theme_color_override("font_shadow_color", Color("1c1730"))
	_shout_label.add_theme_constant_override("shadow_offset_x", 1)
	_shout_label.add_theme_constant_override("shadow_offset_y", 1)
	seller.add_child(_shout_label)
	var tween := _shout_label.create_tween()
	tween.tween_interval(SHOUT_HOLD)
	tween.tween_property(_shout_label, "position:y", -72.0, 0.8)
	tween.parallel().tween_property(_shout_label, "modulate:a", 0.0, 0.8)
	tween.tween_callback(_shout_label.queue_free)

## A townsperson walking between stops on the walk grid, as PhoenixWorld's
## walkers do; stops while a scene or a menu is open.
class KalafatWalker extends StationStaff:
	const WALK_SPEED := 30.0
	var world: KalafatWorld
	## Each stop is {"at": Vector2 in map pixels, "wait": seconds}.
	var route: Array = []
	var stop_index := 0
	var wait_left := 0.0
	var _path := PackedVector2Array()
	var _path_index := 0
	var _path_goal := Vector2.INF

	func start_route(owner_world: KalafatWorld, stops: Array, first_wait: float) -> void:
		world = owner_world
		route = stops
		global_position = route[0]["at"]
		wait_left = first_wait
		stop_index = 1 % route.size()
		z_index = 100 + int(global_position.y)

	func _process(delta: float) -> void:
		var ui := get_tree().get_first_node_in_group("game_ui") as GameUI
		if ui != null and (ui.scene_playing() or ui.modal_overlay.visible):
			return
		step(delta)

	func step(delta: float) -> void:
		if route.is_empty() or world == null:
			return
		if wait_left > 0.0:
			wait_left -= delta
			return
		var goal: Vector2 = route[stop_index]["at"]
		if global_position.distance_to(goal) < 1.0:
			global_position = goal
			wait_left = float(route[stop_index]["wait"])
			stop_index = (stop_index + 1) % route.size()
			return
		if _path_goal != goal:
			_path_goal = goal
			var loader := world.tiled_loader
			_path = loader.get_walk_path(loader.nearest_walkable_position(global_position), loader.nearest_walkable_position(goal))
			_path.append(goal)
			_path_index = 0
		var budget := WALK_SPEED * delta
		while budget > 0.0 and _path_index < _path.size():
			var target := _path[_path_index]
			var distance := global_position.distance_to(target)
			if distance <= budget:
				global_position = target
				budget -= distance
				_path_index += 1
			else:
				global_position += (target - global_position) / distance * budget
				budget = 0.0
		if _path_index >= _path.size():
			global_position = goal
		z_index = 100 + int(global_position.y)

# ---------- the story ----------

func _spawn_story() -> void:
	olgra = _story_person("olgra", "Olgra", STORY_ART + "olgra.png")
	malko = _story_person("malko", "Malko", STORY_ART + "malko.png")
	bojko = _story_person("bojko", "Bojko", BOJKO_MOURNING)
	for i in HACKERS.size():
		hackers.append(_hacker(HACKERS[i], marker("sq_h%d" % (i + 1))))
	for i in CROWD.size():
		crowd.append(_figure_at("Crowd_%d" % (i + 1), PEOPLE_ART + CROWD[i] + ".png", marker("sq_crowd_%d" % (i + 1))))

func _story_person(id: String, title: String, texture: String) -> StationStaff:
	var person := StationStaff.new()
	person.name = "Story_" + id
	person.configure("kalafat:" + id, title, texture, marker("sq_" + id))
	actors_root.add_child(person)
	person.service_requested.connect(func(_id: String, _title: String) -> void:
		if _scene_on:
			return
		# After the duel, before the choice, Olgra and Bojko ask for it again.
		if duel_done() and has_flag("duel_lost") and second_choice() == "" and title in ["Olgra", "Bojko"]:
			_ask_fighter([CHOICE_AGAIN])
			return
		# Otherwise they have nothing to say after the duel yet: what comes next is not built.
		if duel_done():
			return
		if BEFORE_LINES.has(title):
			_say(person, title, String(BEFORE_LINES[title])))
	return person

## One of Bojko's hackers on `at`. They talk before the meeting and after the
## duel, but not while a scene or the duel runs.
func _hacker(art: String, at: Vector2) -> StationStaff:
	var hacker := StationStaff.new()
	hacker.name = "Hacker_" + art.trim_prefix("hacker_")
	hacker.configure("kalafat:" + art, String(HACKER_TALK[art]["name"]), PEOPLE_ART + art + ".png", at)
	actors_root.add_child(hacker)
	hacker.service_requested.connect(func(_id: String, _title: String) -> void: talk_to_hacker(art))
	return hacker

func talk_to_hacker(art: String) -> void:
	if _scene_on or duel_running():
		return
	var info: Dictionary = HACKER_TALK[art]
	_say(hackers[HACKERS.find(art)], String(info["name"]), next_line(art, info["lines"]))

func _figure_at(id: String, texture: String, at: Vector2) -> Node2D:
	var node := Node2D.new()
	node.name = id
	var sprite := Sprite2D.new()
	sprite.texture = load(texture) as Texture2D
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.centered = false
	sprite.position = Vector2(-sprite.texture.get_width() * 0.5, -sprite.texture.get_height() + 2)
	node.add_child(sprite)
	node.global_position = at
	node.z_index = 100 + int(at.y)
	actors_root.add_child(node)
	return node

## Puts `who` on marker `at`.
func _put(who: Node2D, at: String) -> void:
	who.global_position = marker(at)
	who.z_index = 100 + int(who.global_position.y)

## Puts the story's people where the flags have them. Bojko, the hackers and
## the crowd are on the square from the start; Olgra and Malko are at the
## landing until the arrival, then on the square.
func sync() -> void:
	if _scene_on or walking():
		return
	var arrived := has_flag("arrived")
	_put(olgra, "sq_olgra" if arrived else "party_olgra")
	_put(malko, "sq_malko" if arrived else "party_malko")
	_put(bojko, "sq_bojko")
	_texture(malko, STORY_ART + "malko.png")
	_texture(bojko, BOJKO_MOURNING)
	if duel_done():
		var ends := duel_ends()
		malko.global_position = ends[0]
		bojko.global_position = ends[1]
		for who: Node2D in [malko, bojko]:
			who.z_index = 100 + int(who.global_position.y)
		_texture(malko, MALKO_KNEELING if has_flag("duel_lost") else STORY_ART + "malko.png")
		_texture(bojko, KalafatDuel.KIZARU_ART if has_flag("duel_lost") else BOJKO_KNEELING)
	if second_choice() != "":
		# Malko is back on his feet beside Olgra for the second fight.
		_put(malko, "sq_malko")
		_texture(malko, STORY_ART + "malko.png")
		_put(bojko, "duel_east")
	if second_won() != "":
		bojko.global_position = second_end()
		bojko.z_index = 100 + int(bojko.global_position.y)
		# He stands again when he sends his people to the ships.
		_texture(bojko, KalafatDuel.KIZARU_ART if has_flag(FLEET_LAUNCHED) else BOJKO_KNEELING)
	_show_board_spot(has_flag(FLEET_LAUNCHED))
	_put(people["sentry_adm_front_w"], "sentry_adm_front_w" if arrived else "kl_dragan")
	_put(people["sentry_pad_lane"], "sentry_pad_lane" if arrived else "kl_escort_1")
	_put(people["sentry_pad_tower"], "sentry_pad_tower" if arrived else "kl_escort_2")
	for id: String in EDGE_PEOPLE:
		var person: Node2D = people[id]
		person.set_process(false)
		_put(person, id + "_edge")

## Gives the stand-in `who` the picture `texture`.
func _texture(who: StationStaff, texture: String) -> void:
	var sprite := who.get_child(0) as Sprite2D
	if sprite != null and sprite.texture.resource_path != texture:
		sprite.texture = load(texture) as Texture2D

## True once Malko's duel with Bojko has ended, either way.
func duel_done() -> bool:
	return has_flag("square_met") and (has_flag("duel_lost") or has_flag("duel_malko_won"))

## Where Malko and Bojko stood when the duel ended: [malko, bojko]. A save
## without the place (none is made without it) has them at duel_west and duel_east.
func duel_ends() -> Array:
	for flag: String in GameState.defeated_persistent_enemies:
		if flag.begins_with(FLAG_PREFIX + DUEL_AT):
			var parts := flag.trim_prefix(FLAG_PREFIX + DUEL_AT).split("_")
			if parts.size() == 4:
				return [Vector2(int(parts[0]), int(parts[1])), Vector2(int(parts[2]), int(parts[3]))]
	return [marker("duel_west"), marker("duel_east")]

## Whether Dragan, Olgra or Malko are still walking to the square.
func walking() -> bool:
	return _walks.any(func(tween: Tween) -> bool: return tween.is_valid() and tween.is_running())

## Plays `pairs` ([speaker, text]) in the scene box and returns when it closes.
func _say_lines(pairs: Array) -> void:
	var lines := pairs.map(func(pair: Array) -> Dictionary:
		return {"speaker": String(pair[0]), "text": String(pair[1]), "focus": _focus(String(pair[0]))})
	var ui := _ui()
	if ui == null:
		for pair: Array in pairs:
			GameState.notify(String(pair[1]))
		return
	var done := SceneDone.new()
	ui.play_scene(lines, done.fire)
	await done.fired

func _focus(speaker: String) -> Node2D:
	match speaker:
		"Olgra": return olgra
		"Malko": return malko
		"Bojko": return bojko
		"Sergeant Dragan": return people["sentry_adm_front_w"]
		"Donat": return party_donat
		"Opto": return party_opto
		"MC": return player
	return null

## The first landing: Dragan and two sentries meet the party at the Lasta and
## take Olgra and Malko to the square; then the player walks the MC with
## Donat and Opto.
func arrival_scene() -> void:
	if _scene_on or has_flag("arrived"):
		return
	_scene_on = true
	move_player(marker("party_landing"))
	_put(olgra, "party_olgra")
	_put(malko, "party_malko")
	_put(people["sentry_adm_front_w"], "kl_dragan")
	_put(people["sentry_pad_lane"], "kl_escort_1")
	_put(people["sentry_pad_tower"], "kl_escort_2")
	screen_flash(Color.BLACK, 1.2, 0.4)
	await _say_lines([
		["", "The Lasta comes down on Kalafat's landing pads. Black banners hang from the control tower, and the cranes over the shipyard stand still."],
		["", "Three sentries in black armbands are waiting at the foot of the ramp. Their sergeant steps forward and salutes Olgra."],
		["Sergeant Dragan", "Madam President. Commander Bojko is waiting for you on the square. You and Malko, he said."],
		["Olgra", "They're coming with me."],
		["Sergeant Dragan", "...Then they walk behind."],
	])
	set_flag("arrived")
	_scene_on = false
	# Dragan takes them up the pad lane past Pero's stand, then to the square.
	var lane := _walkable(marker("newspaper_seller") + Vector2(0, 24))
	_walks = [
		_walk(people["sentry_adm_front_w"], [lane, marker("sentry_adm_front_w")], 0.0),
		_walk(olgra, [lane, marker("sq_olgra")], 0.8),
		_walk(malko, [lane, marker("sq_malko")], 1.4),
		_walk(people["sentry_pad_lane"], [marker("sentry_pad_lane")], 0.4),
		_walk(people["sentry_pad_tower"], [marker("sentry_pad_tower")], 0.4),
	]
	capture_player_position()
	GameState.save_game(false)
	GameState.notify(status())

## Walks `who` along the walk grid through the points `goals` at
## ESCORT_SPEED, after `delay` seconds.
func _walk(who: Node2D, goals: Array, delay: float) -> Tween:
	var path := PackedVector2Array()
	var at := who.global_position
	for goal: Vector2 in goals:
		path.append_array(tiled_loader.get_walk_path(tiled_loader.nearest_walkable_position(at), tiled_loader.nearest_walkable_position(goal)))
		path.append(goal)
		at = goal
	var tween := create_tween()
	tween.tween_interval(delay)
	var from := who.global_position
	for point: Vector2 in path:
		var start := from
		var seconds := maxf(0.01, start.distance_to(point) / ESCORT_SPEED)
		tween.tween_method(func(t: float) -> void:
			who.global_position = start.lerp(point, t)
			who.z_index = 100 + int(who.global_position.y), 0.0, 1.0, seconds)
		from = point
	return tween

## Starts the square scene once Olgra and Malko are there and the party comes near.
func _check_square() -> void:
	if _scene_on or not has_flag("arrived") or duel_done() or walking() or player == null:
		return
	var ui := _ui()
	if ui != null and (ui.scene_playing() or ui.modal_overlay.visible):
		return
	var centre := marker("sq_olgra").lerp(marker("sq_malko"), 0.5)
	if controlled_actor().global_position.distance_to(centre) <= SQUARE_TRIGGER:
		square_scene()

## Bojko at the statue, the six behind him, and Olgra's offer. The lines are
## the user's.
func square_scene() -> void:
	if _scene_on or duel_done():
		return
	_scene_on = true
	if party != null:
		party.select(0)
	player.global_position = marker("sq_mc")
	player.velocity = Vector2.ZERO
	for pair: Array in [[party_donat, "sq_donat"], [party_opto, "sq_opto"]]:
		var body := pair[0] as RaidSoldier
		if is_instance_valid(body):
			body.global_position = marker(pair[1])
			body.velocity = Vector2.ZERO
			body.hold_at(marker(pair[1]), "hold")
	await _say_lines([
		["", "Bojko stands at the foot of Gregorio's statue in a buttoned black mourning coat, with six hackers behind him: the former KinderYouth pupils from the storm on the crater galleries. The square has emptied to its edges, and everyone on it is watching."],
		["Bojko", "Here they are. The ones who took our Protector's life. No wonder you travel together now."],
		["Malko", "What are you doing, Bojko? The Republic fleet could be here any day."],
		["Bojko", "Quiet, traitor. You're the worst of them. I want to protect Breecia too, but I won't let the ones who ended Gregorio take it over."],
		["Donat", "(Quietly, to you.) Six behind him. And those are only the ones we can see."],
		["Opto", "(Quietly.) Half the people here believe the newspaper."],
		["Olgra", "We can hold elections after the war, Bojko. Not now."],
		["Bojko", "Then I'm offering you something simple: my fighter against yours. If I win, Breecia is under my command, and every one of you will be judged a criminal and imprisoned after the battle. If you win, the navy is yours."],
		["Malko", "I'll do it."],
		["Bojko", "Gladly. We'll hold your trial now."],
	])
	start_duel()

## Malko and Bojko fight it out (KalafatDuel) while the MC, Donat and Opto
## watch from the west side: they stand still, the keys do nothing, and the
## camera follows the fight. The stand-ins step aside for the fighters.
func start_duel() -> void:
	_scene_on = true
	_lock_party(true)
	malko.visible = false
	bojko.visible = false
	for who: Node2D in [malko, bojko]:
		who.remove_from_group("interactable")
	duel = KalafatDuel.new(self)
	add_child(duel)
	duel.finished.connect(_duel_ended)
	duel.start(malko.global_position, bojko.global_position)
	if _camera != null:
		_camera.reparent(duel.view)
		_camera.position = Vector2(0, -24)
		_camera.make_current()
		refresh_camera()

## The MC, Donat and Opto as onlookers (`on`) or as the party again: out of
## "party_target" so neither fighter goes for them, Donat and Opto stopped,
## the MC's keys off.
func _lock_party(on: bool) -> void:
	player.velocity = Vector2.ZERO
	player.set_process_unhandled_input(not on)
	for body: Node2D in [player, party_donat, party_opto]:
		if not is_instance_valid(body):
			continue
		if on:
			body.remove_from_group("party_target")
		else:
			body.add_to_group("party_target")
	for body: RaidSoldier in [party_donat, party_opto]:
		if is_instance_valid(body):
			body.velocity = Vector2.ZERO
			body.process_mode = Node.PROCESS_MODE_DISABLED if on else Node.PROCESS_MODE_INHERIT
			if not on:
				body.set_order("follow")

## The duel is over: the flags and where both stand are saved, the beaten
## one kneels where he fell, and the party is the player's again.
func _duel_ended(winner: String) -> void:
	var ends := [duel.malko.global_position.round(), duel.bojko.global_position.round()]
	set_flag("square_met")
	set_flag("duel_lost" if winner == "bojko" else "duel_malko_won")
	set_flag(DUEL_AT + "%d_%d_%d_%d" % [ends[0].x, ends[0].y, ends[1].x, ends[1].y])
	duel.clear()
	duel.queue_free()
	duel = null
	malko.visible = true
	bojko.visible = true
	_scene_on = false
	sync()
	_lock_party(false)
	_camera_on(controlled_actor())
	capture_player_position()
	GameState.save_game(false)
	GameState.notify(status())
	if winner == "bojko":
		after_duel_scene()

## True while the duel runs: the party stands and watches.
func duel_running() -> bool:
	return duel != null and duel.running()

# ---------- after the duel: the second fight ----------

const AFTER_DUEL_LINES := [
	["", "Malko is down on one knee. Bojko stands over him, the coat open over the obsidian plate. The square is silent."],
	["Malko", "I'm sorry, Olgra."],
	["Olgra", "(She kneels beside him.) You beat Bojko. It was Gregorio's armour you couldn't beat. (She stands and turns to Bojko.) You call us traitors, and you hid the Protector's armour under a mourning coat."],
	["Bojko", "He left it to Breecia. Breecia is mine now, and you'll all answer for him after the war. That was the bargain."],
	["Olgra", "One more fight, Bojko."],
	["Bojko", "With what? You've got nothing left to put down."],
	["MC", "She hasn't. I have. You want the one who brought Gregorio down. That was me. One more fight: if we lose, you can sentence me before the whole town after the war. If we win, the navy is Olgra's and nobody goes to prison."],
	["Bojko", "(He looks at the MC for a long moment.) Done. Choose your fighter."],
]
## The question again, when the scene was closed without a choice and the
## player talks to Olgra or Bojko.
const CHOICE_AGAIN := ["Bojko", "Well? Choose your fighter."]
const SECOND_CHOICE := "second_choice_"
const SECOND_WON := "second_won_"
const SECOND_AT := "second_at_"

## "mc" or "olgra" once the player has chosen who fights Bojko, else "".
func second_choice() -> String:
	for id: String in ["mc", "olgra"]:
		if has_flag(SECOND_CHOICE + id):
			return id
	return ""

## "mc" or "olgra" once the second fight is won, else "".
func second_won() -> String:
	for id: String in ["mc", "olgra"]:
		if has_flag(SECOND_WON + id):
			return id
	return ""

func second_running() -> bool:
	return second != null and is_instance_valid(second) and second.running()

## Where Bojko knelt when the second fight was won; duel_east without the place.
func second_end() -> Vector2:
	for flag: String in GameState.defeated_persistent_enemies:
		if flag.begins_with(FLAG_PREFIX + SECOND_AT):
			var parts := flag.trim_prefix(FLAG_PREFIX + SECOND_AT).split("_")
			if parts.size() == 2:
				return Vector2(int(parts[0]), int(parts[1]))
	return marker("duel_east")

## Malko beaten: Olgra, Bojko and the MC, and the choice of the next fighter.
## Nothing is saved until the choice is made, so a load plays this again.
func after_duel_scene() -> void:
	if _scene_on or not has_flag("duel_lost") or second_choice() != "":
		return
	_ask_fighter(AFTER_DUEL_LINES)

func _ask_fighter(pairs: Array) -> void:
	var ui := _ui()
	if ui == null:
		return
	var lines := pairs.map(func(pair: Array) -> Dictionary:
		return {"speaker": String(pair[0]), "text": String(pair[1]), "focus": _focus(String(pair[0]))})
	ui.play_scene(lines, Callable(), [
		{"label": "I'll fight him.", "action": choose_fighter.bind("mc")},
		{"label": "Olgra fights him.", "action": choose_fighter.bind("olgra")},
	])

## The choice is made: it is saved, and the fight starts.
func choose_fighter(id: String) -> void:
	if second_choice() != "":
		return
	set_flag(SECOND_CHOICE + id)
	sync()
	capture_player_position()
	GameState.save_game(false)
	start_second_fight(id)

## The chosen fighter against Bojko in the Istrator armour (KalafatSecondFight).
## Donat and Opto stand still at the side; Olgra's stand-in steps out for her
## fighter when she fights, the MC waits at the side.
func start_second_fight(id: String) -> void:
	if second_running() or second_won() != "":
		return
	_end_second_fight()
	_scene_on = true
	bojko.visible = false
	bojko.remove_from_group("interactable")
	if party != null:
		party.select(0)
	GameState.restore_health()
	var body: CharacterBody2D = player
	if id == "olgra":
		olgra.visible = false
		olgra.remove_from_group("interactable")
		player.global_position = marker("sq_mc")
		party_olgra = OlgraFighter.create(self, marker("duel_west"))
		actors_root.add_child(party_olgra)
		party_olgra._refresh_health_bar()
		party.add_companion(party_olgra)
		party.set_playable(party_olgra, true)
		party.select(party.companions.find(party_olgra) + 1)
		# Leaving the MC's body sets it to follow (TravelParty.select); it waits instead.
		party.player_order = "hold"
		party.player_hold = player.global_position
		party.player_playable = false
		party.keep_control_when_down = true
		party_olgra.health = party_olgra.max_health
		party_olgra._refresh_health_bar()
		body = party_olgra
	else:
		player.global_position = marker("duel_west")
	player.velocity = Vector2.ZERO
	_lock_onlookers(true, body)
	second = KalafatSecondFight.new(self)
	add_child(second)
	second.finished.connect(_second_ended)
	second.start(id, body)
	_camera_on(controlled_actor())
	GameState.notify(status())

## Everyone but `fighter` out of "party_target", so Bojko has no one else to
## go for; Donat and Opto stand still at their places on the square and cannot
## be taken over (`on`), or are the party again.
func _lock_onlookers(on: bool, fighter: Node2D = null) -> void:
	for body: Node2D in [player, party_donat, party_opto]:
		if not is_instance_valid(body):
			continue
		if on and body != fighter:
			body.remove_from_group("party_target")
		else:
			body.add_to_group("party_target")
	for pair: Array in [[party_donat, "sq_donat"], [party_opto, "sq_opto"]]:
		var body := pair[0] as RaidSoldier
		if not is_instance_valid(body):
			continue
		body.velocity = Vector2.ZERO
		if on:
			body.place(marker(pair[1]))
			body.hold_at(marker(pair[1]), "hold")
		if party != null:
			party.set_playable(body, not on)
		body.process_mode = Node.PROCESS_MODE_DISABLED if on else Node.PROCESS_MODE_INHERIT
		if not on:
			body.set_order("follow")

## Bojko is beaten: the flags, where he kneels, and a save.
func _second_ended() -> void:
	var id := second.who
	var at := second.bojko.global_position.round()
	set_flag(SECOND_WON + id)
	set_flag(SECOND_AT + "%d_%d" % [at.x, at.y])
	_end_second_fight()
	sync()
	capture_player_position()
	GameState.save_game(false)
	GameState.notify(status())
	yield_scene()

# ---------- after the second fight ----------

const FLEET_LAUNCHED := "fleet_launched"
const YIELD_LINES := [
	["", "Bojko lowers his weapon and goes down on one knee. Cracks run across the obsidian plate. He takes a long breath."],
	["Bojko", "Gregorio was never beaten in this armour. (He looks up at Olgra.) A bargain is a bargain. The navy is yours, Olgra."],
	["Olgra", "And you, Bojko? Breecia needs everyone who can fight."],
	["Bojko", "I'll fight. Not for you. For Breecia."],
	["", "A messenger comes running across the square from the Admiralty, a signal slip in his hand."],
	["Messenger", "Madam President! The watch on Krpa signals the Republic's fleet off Krpa. Sevina's flag. They'll be here in a matter of hours."],
	["Olgra", "Zuckrov said eight days. Sevina didn't wait for her stragglers. (She raises her voice.) Every crew to their ship. Soldiers aboard. Everything that flies goes to Phoenix; we meet them there. (To Bojko.) Your hackers too."],
	["Bojko", "(Standing, to his people.) You heard the President. To the ships."],
]

## Bojko yields, the news from Krpa, and the fleet sent to Phoenix: the same
## lines whoever won. The flag is saved when the scene ends; a load before
## that plays it again.
func yield_scene() -> void:
	if _scene_on or second_won() == "" or has_flag(FLEET_LAUNCHED):
		return
	_scene_on = true
	await _say_lines(YIELD_LINES)
	_scene_on = false
	set_flag(FLEET_LAUNCHED)
	sync()
	capture_player_position()
	GameState.save_game(false)
	GameState.notify(status())

## Takes the second fight down, if there is one, and gives the player the MC
## with Donat and Opto following.
func _end_second_fight() -> void:
	if second != null:
		if is_instance_valid(second):
			second.clear()
			second.queue_free()
		second = null
		_lock_onlookers(false)
	if is_instance_valid(party_olgra):
		if party != null:
			party.player_playable = true
			party.keep_control_when_down = false
			party.remove_companion(party_olgra)
			party.player_order = "follow"
		party_olgra.queue_free()
	party_olgra = null
	for who: StationStaff in [olgra, bojko]:
		if is_instance_valid(who):
			who.visible = true
			if not who.is_in_group("interactable"):
				who.add_to_group("interactable")
	_scene_on = false
	if player != null:
		_camera_on(controlled_actor())

# ---------- the flight back to Phoenix ----------

## The spot at the Lasta's ramp that takes the party aboard for Phoenix.
const BOARD_SPOT := "lasta_board"

## The ramp can be used only once the fleet has been sent to Phoenix.
func _show_board_spot(on: bool) -> void:
	var board := spot(BOARD_SPOT)
	if board == null:
		return
	if on and not board.is_in_group("interactable"):
		board.add_to_group("interactable")
	elif not on and board.is_in_group("interactable"):
		board.remove_from_group("interactable")

## Up the ramp into the Lasta's control room for the flight back to Phoenix
## (LastaFlightWorld with `home` on). Olgra and Malko go with Bojko on the
## flagship, so only Donat and Opto come aboard with the MC.
func board_lasta() -> void:
	if _scene_on or not has_flag(FLEET_LAUNCHED):
		return
	_scene_on = true
	await _say_lines([["", "Olgra and Malko go aboard the flagship with Bojko. Donat and Opto follow you up the Lasta's ramp."]])
	_scene_on = false
	move_player(_walkable(marker("lasta_ramp") + Vector2(0, 16)))
	capture_player_position()
	lasta_flight_requested.emit()

# ---------- the party ----------

## The MC with Donat and Opto following. Olgra goes her own way here, with
## Malko (the story's people, _spawn_story).
func _sync_party() -> void:
	if player == null:
		return
	if party == null:
		party = TravelParty.new(self)
		add_child(party)
	if not is_instance_valid(party_donat):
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
		party.add_companion(party_donat)
	if not is_instance_valid(party_opto):
		party_opto = OptoFighter.create(self, _walkable(player.global_position + Vector2(18, 14)), party.companions.size())
		actors_root.add_child(party_opto)
		party_opto._refresh_health_bar()
		party_opto.add_to_group("opto")
		party_opto.return_point = player.respawn_position
		party.add_companion(party_opto)
	for i in party.companions.size():
		party.companions[i].slot = i
	party.select(0)
	for companion: RaidSoldier in party.companions:
		companion.revive(companion.max_health)
		companion.global_position = _walkable(player.global_position + RaidSoldier.FOLLOW_SLOTS[companion.slot])
		companion.set_order("follow")
	party.player_order = "follow"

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

## 1, 2, 3 and Q, R, T for the party (TravelParty).
func _unhandled_input(event: InputEvent) -> void:
	if duel_running():
		return
	# In the second fight the fighter is the only body: no switching, no orders.
	if second_running():
		super._unhandled_input(event)
		return
	if party != null and player != null and not player.ui_is_open() and not get_tree().paused:
		if party.handle_input(event):
			get_viewport().set_input_as_handled()
			var ui := _ui()
			if ui != null:
				ui.refresh_location()
			return
	super._unhandled_input(event)

func drive_player_body(body: Player, delta: float) -> bool:
	if duel_running():
		body.velocity = Vector2.ZERO
		return true
	return party != null and party.drive_player_body(body, delta)
