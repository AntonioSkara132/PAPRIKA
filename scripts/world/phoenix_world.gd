class_name PhoenixWorld
extends GameWorld

## Phoenix, the capital of Breecia, on a volcanic planet. Built by
## tools/build_phoenix_world.py from the approved concept
## (tools/create_phoenix_concept.py).
##
## Outside: the spaceport in the south-west, where the Lasta lands beside the
## Breecian warship; the Grand Avenue, the parade route, over the Great Bridge
## and the west lava channel, through the trade square between the Bazaar and
## the Exchange, up to the palace square with the eternal flame; Gregorio's
## palace on its basalt hill in the north; the Sport Arena in an old crater in
## the north-west; the volcano and the obsidian quarry in the north-east; the
## black lava field in the east, and past the checkpoint bridge at its south
## end, the Lenovijan ghetto under the falling ash. The arena's field is open
## only from under the stands.
##
## The separate areas lie below the outside on the map, each in its own slot,
## and the camera stays inside the one the player is in (area()). Each pair of
## LINKS joins two places: using one end puts the party at the other end's
## "<name>_at" marker. The numbers are those of the levels sheet:
##  1. The palace doors and the great hall.
##  2. The arena tunnel and the rooms under the stands.
##  3. The Exchange's entrance and its floor.
##  4. The Bazaar's entrance and its ground floor.
##  5. The warship's ramp and its hold.
##  6. The great hall's stairs and the council room upstairs.
##  7. The balcony door, a doorway inside the council room (no link).
##  8. The ramp under the stands and the arena's field.
##  9. The Bazaar's stairs and its gallery.
## 10. The Exchange's stairs and its ring gallery.
## 11. The hold's ladder and the warship's bridge.
##
## The Lasta comes here from the Bjelko flashback: when Veki calls the party
## up, a Breecian warship has stopped the Lasta in orbit, and answering it
## brings the player here (FlashbackWorld.talk_to_crew, unlocked by
## GameState.PHOENIX_UNLOCK_FLAG). Donat and Opto travel in the party: key 2
## is Donat's body, key 3 Opto's. Davor died on Ambar.
##
## The story, each step a flag with FLAG_PREFIX in
## GameState.defeated_persistent_enemies, so a save at any step loads there:
##  1. Arriving, the party crosses from the Lasta to the warship's bridge in
##     orbit. Malko, one of Gregorio's Admins, greets them there warmly, and
##     the warship takes the Lasta in tow and lands at the spaceport beside her
##     (bridge_scene).
##  2. "greeted": Malko goes ahead to the pad. The party climbs down the
##     ladder to the hold and walks out down the ramp; only the warship's
##     ladder and ramp are open. Out on the pad the honour guard stands to
##     attention and Malko says the city wants to see them (pad_scene).
##  3. "arrived": the parade. Malko walks the parade route (PARADE) ahead of
##     the party and waits whenever the player falls behind; the crowds along
##     the avenue cheer and hop, and Donat and Opto say something on the way
##     (PARADE_LINES). Doors and stairs stay shut until the parade is over.
##  4. "parade_done": on the palace square Gregorio waves from the balcony and
##     Malko takes the party inside (square_scene).
##  5. "gregorio_met": in the great hall Gregorio thanks them for Julius,
##     welcomes them to Breecia, offers his condolences for Davor, tells how he
##     and four other Admins left the Order after the Fall and founded Breecia,
##     tells his side of the war and of the KinderYouth, and says he will ask a
##     favour later (meeting_scene). The city is open to walk around, and Malko
##     invites the party to dinner.
##  6. Until "dinner_done": dinner in the banquet hall, through a second door
##     in the great hall's east wall and the portrait corridor. Gregorio, the
##     KUD (Malko, Štipki, Bojko, Olgra), two ministers, General the dog and
##     Veki sit at the table (GUESTS), six dancers turn in a kolo and the band
##     plays. Coming in, Donat and Opto sit down (welcome_scene); the player
##     can talk to everyone, and sitting at their own place starts the dinner
##     (dinner_scene): the toasts, the KUD, Olgra from the KinderYouth. A
##     courier walks in across the dance floor with the news that the Sokoli
##     are on Rock 77 asking for a transfer of the children for money;
##     Gregorio asks the Lastans to come, and the story goes on in Rock77World
##     (news_scene). GameState.ROCK77_UNLOCK_FLAG is "phoenix_dinner_done".
##  7. "kids_asked": back from Rock 77 (Rock77World adds "rock77_done"), where
##     the Republic outbid him, in his study Gregorio asks the party to find
##     where the Sokoli hand the children over to the Republic, stop the
##     handover and bring the children home; Opto says yes, Donat says no
##     (study_scene). That is as far as Phoenix goes for now.
## A load on the bridge or in the hold leaves the party there to walk out; a
## load on the pad between the greeting and the parade plays the pad scene.
## Saves from before the bridge greeting existed have "arrived" and go on
## with the parade. A load in the parade starts Malko from the parade point nearest the player;
## a load after the square scene and before the meeting plays the meeting.
## Veki stays by the Lasta and does not fly anywhere yet. The Bazaar's
## keepers talk but sell nothing yet.

const PHOENIX_MAP := "res://maps/phoenix.tmj"
const OUTSIDE_RECT := Rect2(0, 0, 1792, 1280)
## The arena's field, an ellipse inside the outside rect: centre and radii.
const FIELD_CENTRE := Vector2(330, 300)
const FIELD_RADII := Vector2(188, 112)
## The separate areas and their titles. The title panel fits about 17
## characters before it runs under the status panel, so a room's title is its
## own name, without "PHOENIX · " in front.
const AREAS := {
	"great_hall": "THE GREAT HALL",
	"palace_upper": "THE COUNCIL ROOM",
	"under_arena": "UNDER THE ARENA",
	"bazaar_ground": "THE BAZAAR",
	"bazaar_gallery": "BAZAAR GALLERY",
	"exchange_floor": "THE EXCHANGE",
	"exchange_ring": "EXCHANGE RING",
	"warship_hold": "WARSHIP HOLD",
	"warship_bridge": "WARSHIP BRIDGE",
	"library": "THE LIBRARY",
	"banquet_hall": "BANQUET HALL",
	"portrait_corridor": "PORTRAIT CORRIDOR",
	"palace_kitchen": "PALACE KITCHEN",
	"palace_pantry": "PANTRY",
	"service_yard": "SERVICE YARD",
	"family_shack": "FAMILY'S SHACK",
	"volcano_adit": "THE QUARRY ADIT",
	"lava_tube": "THE LAVA TUBE",
	"ky_yard": "THE DRILL YARD",
	"ky_dorms": "THE DORMITORY HALL",
	"ky_dm_dorm_a": "DORMITORY A",
	"ky_dm_dorm_b": "DORMITORY B",
	"ky_dm_far_stairs": "THE FAR STAIRS",
	"ky_dm_dorm_c": "DORMITORY C",
	"ky_dm_wash": "THE WASH ROOM",
	"ky_dm_matron": "THE MATRON'S ROOM",
	"ky_dm_near_stairs": "THE NEAR STAIRS",
	"ky_dm_cooler": "THE COOLER",
	"ky_dm_boots": "THE BOOT ROOM",
	"ky_dm_linen": "THE LINEN STORE",
	"ky_classes": "THE TEACHERS' HALL",
	"ky_cl_class1": "CLASSROOM 1",
	"ky_cl_study": "TEACHERS' STUDY",
	"ky_cl_records": "RECORDS",
	"ky_cl_far_stairs": "THE FAR STAIRS",
	"ky_cl_maps": "THE MAP ROOM",
	"ky_cl_class2": "CLASSROOM 2",
	"ky_cl_library": "SCHOOL LIBRARY",
	"ky_cl_near_stairs": "THE NEAR STAIRS",
	"ky_cl_store": "THE STORE",
	"ky_cl_instructors": "INSTRUCTORS' ROOM",
	"ky_hall": "THE GREAT HALL FLOOR",
	"ky_gh_great": "THE GREAT HALL",
	"ky_gh_headmaster": "THE HEADMASTER'S OFFICE",
	"ky_gh_trophies": "THE TROPHY ROOM",
	"ky_gh_seniors": "THE SENIORS' CORRIDOR",
	"ky_gh_near_stairs": "THE NEAR STAIRS",
	"ky_gh_far_stairs": "THE FAR STAIRS",
	"ky_gh_chapel": "THE PHOENIX CHAPEL",
	"ky_gh_kitchen": "THE KITCHEN",
	"ky_gh_dining": "THE DINING HALL",
	"ky_opto": "OPTO'S ROOM",
	"ky_summit": "THE OATH TERRACE",
	"ky_summit_robing": "THE ROBING ROOM",
	"council_chamber": "COUNCIL CHAMBER",
}
const LINKS := {
	"palace_door": "hall_door_at", "hall_door": "palace_door_at",
	"arena_tunnel": "tunnel_door_at", "tunnel_door": "arena_tunnel_at",
	"exchange_entrance": "exchange_door_at", "exchange_door": "exchange_entrance_at",
	"bazaar_entrance": "bazaar_door_at", "bazaar_door": "bazaar_entrance_at",
	"warship_ramp": "hold_ramp_at", "hold_ramp": "warship_ramp_at",
	"hall_stairs": "upper_stairs_at", "upper_stairs": "hall_stairs_at",
	"arena_ramp": "field_ramp_at", "field_ramp": "arena_ramp_at",
	"bazaar_stairs": "gallery_stairs_at", "gallery_stairs": "bazaar_stairs_at",
	"exchange_stairs": "ring_stairs_at", "ring_stairs": "exchange_stairs_at",
	"hold_ladder": "bridge_ladder_at", "bridge_ladder": "hold_ladder_at",
	"hall_library": "library_door_at", "library_door": "hall_library_at",
	"hall_dinner": "corridor_hall_at", "corridor_hall": "hall_dinner_at",
	"corridor_banquet": "banquet_door_at", "banquet_door": "corridor_banquet_at",
	"banquet_kitchen": "kitchen_banquet_at", "kitchen_banquet": "banquet_kitchen_at",
	"kitchen_pantry": "pantry_door_at", "pantry_door": "kitchen_pantry_at",
	"kitchen_yard": "yard_kitchen_at", "yard_kitchen": "kitchen_yard_at",
	"shack_entrance": "shack_door_at", "shack_door": "shack_entrance_at",
	# the KinderYouth school inside the volcano (PhoenixStorm)
	"quarry_adit": "adit_out_at", "adit_out": "quarry_adit_at",
	"adit_tube": "tube_adit_at", "tube_adit": "adit_tube_at",
	"tube_store": "kyard_store_at", "kyard_store": "tube_store_at",
	"kyard_dorms": "kdorm_yard_at", "kdorm_yard": "kyard_dorms_at",
	"kdorm_up_w": "kcl_down_w_at", "kcl_down_w": "kdorm_up_w_at",
	"kdorm_up_e": "kcl_down_e_at", "kcl_down_e": "kdorm_up_e_at",
	"kcl_up_w": "kyh_down_w_at", "kyh_down_w": "kcl_up_w_at",
	"kcl_up_e": "kyh_down_e_at", "kyh_down_e": "kcl_up_e_at",
	"kyh_opto": "opto_room_door_at", "opto_room_door": "kyh_opto_at",
	# the teachers' hall and its rooms (PhoenixCrater)
	"kclh_class1": "kclr_class1_at", "kclr_class1": "kclh_class1_at",
	"kclh_study": "kclr_study_at", "kclr_study": "kclh_study_at",
	"kclh_records": "kclr_records_at", "kclr_records": "kclh_records_at",
	"kclh_far_stairs": "kclr_far_stairs_at", "kclr_far_stairs": "kclh_far_stairs_at",
	"kclh_maps": "kclr_maps_at", "kclr_maps": "kclh_maps_at",
	"kclh_class2": "kclr_class2_at", "kclr_class2": "kclh_class2_at",
	"kclh_library": "kclr_library_at", "kclr_library": "kclh_library_at",
	"kclh_near_stairs": "kclr_near_stairs_at", "kclr_near_stairs": "kclh_near_stairs_at",
	"kclh_store": "kclr_store_at", "kclr_store": "kclh_store_at",
	"kclh_instructors": "kclr_instructors_at", "kclr_instructors": "kclh_instructors_at",
	# The way round to the far stairs (KyTeachersNight): library, classroom 2, map room, far stairs room.
	"kcld_library_class2": "kcld_class2_library_at", "kcld_class2_library": "kcld_library_class2_at",
	"kcld_class2_maps": "kcld_maps_class2_at", "kcld_maps_class2": "kcld_class2_maps_at",
	"kcld_maps_far_stairs": "kcld_far_stairs_maps_at", "kcld_far_stairs_maps": "kcld_maps_far_stairs_at",
	# the dormitory hall and its rooms (PhoenixCrater; the dormitory doors open in PhoenixStorm,
	# the bolted doors in PhoenixCrater.AREA_BOLTS)
	"kdorm_a": "kdmr_dorm_a_at", "kdmr_dorm_a": "kdorm_a_at",
	"kdorm_b": "kdmr_dorm_b_at", "kdmr_dorm_b": "kdorm_b_at",
	"kdorm_c": "kdmr_dorm_c_at", "kdmr_dorm_c": "kdorm_c_at",
	"kdmh_far_stairs": "kdmr_far_stairs_at", "kdmr_far_stairs": "kdmh_far_stairs_at",
	"kdmh_wash": "kdmr_wash_at", "kdmr_wash": "kdmh_wash_at",
	"kdmh_matron": "kdmr_matron_at", "kdmr_matron": "kdmh_matron_at",
	"kdmh_near_stairs": "kdmr_near_stairs_at", "kdmr_near_stairs": "kdmh_near_stairs_at",
	"kdmh_cooler": "kdmr_cooler_at", "kdmr_cooler": "kdmh_cooler_at",
	"kdm_far_stairs_boots": "kdm_boots_far_stairs_at", "kdm_boots_far_stairs": "kdm_far_stairs_boots_at",
	"kdm_near_stairs_linen": "kdm_linen_near_stairs_at", "kdm_linen_near_stairs": "kdm_near_stairs_linen_at",
	"kdm_linen_cooler": "kdm_cooler_linen_at", "kdm_cooler_linen": "kdm_linen_cooler_at",
	"kdm_wash_matron": "kdm_matron_wash_at", "kdm_matron_wash": "kdm_wash_matron_at",
	"kdm_matron_near_stairs": "kdm_near_stairs_matron_at", "kdm_near_stairs_matron": "kdm_matron_near_stairs_at",
	# the great hall floor and its rooms (PhoenixCrater; the bolted doors in PhoenixCrater.AREA_BOLTS)
	"kghh_great": "kghr_great_at", "kghr_great": "kghh_great_at",
	"kghh_headmaster": "kghr_headmaster_at", "kghr_headmaster": "kghh_headmaster_at",
	"kghh_seniors": "kghr_seniors_at", "kghr_seniors": "kghh_seniors_at",
	"kghh_far_stairs": "kghr_far_stairs_at", "kghr_far_stairs": "kghh_far_stairs_at",
	"kghh_dining": "kghr_dining_at", "kghr_dining": "kghh_dining_at",
	"kghh_kitchen": "kghr_kitchen_at", "kghr_kitchen": "kghh_kitchen_at",
	"kghh_chapel": "kghr_chapel_at", "kghr_chapel": "kghh_chapel_at",
	"kghh_near_stairs": "kghr_near_stairs_at", "kghr_near_stairs": "kghh_near_stairs_at",
	"kghd_headmaster_great": "kghd_great_headmaster_at", "kghd_great_headmaster": "kghd_headmaster_great_at",
	"kghd_headmaster_trophies": "kghd_trophies_headmaster_at", "kghd_trophies_headmaster": "kghd_headmaster_trophies_at",
	"kghd_trophies_near_stairs": "kghd_near_stairs_trophies_at", "kghd_near_stairs_trophies": "kghd_trophies_near_stairs_at",
	"kghd_near_stairs_chapel": "kghd_chapel_near_stairs_at", "kghd_chapel_near_stairs": "kghd_near_stairs_chapel_at",
	"kghd_chapel_kitchen": "kghd_kitchen_chapel_at", "kghd_kitchen_chapel": "kghd_chapel_kitchen_at",
	"kghd_kitchen_dining": "kghd_dining_kitchen_at", "kghd_dining_kitchen": "kghd_kitchen_dining_at",
	"kghd_dining_far_stairs": "kghd_far_stairs_dining_at", "kghd_far_stairs_dining": "kghd_dining_far_stairs_at",
	# The top of the volcano (KySummit): the Oath Stair up from the chapel, the Robing Room
	# and its back stair to the hatch on the knoll, the ladder down to the Quarry Ledge.
	"kghr_oath_stair": "ks_stair_at", "ks_stair": "kghr_oath_stair_at",
	"ksh_robing": "ksr_robing_at", "ksr_robing": "ksh_robing_at",
	"ksr_up": "ks_hatch_at", "ks_hatch": "ksr_up_at",
	"ks_ladder_top": "ks_ladder_low", "ks_ladder_low": "ks_ladder_top",
}
const SPOTS := {
	"palace_door": "Go into the palace",
	"hall_door": "Go out to the square",
	"arena_tunnel": "Go into the arena tunnel",
	"tunnel_door": "Go out to the street",
	"exchange_entrance": "Go into the Exchange",
	"exchange_door": "Go out to the trade square",
	"bazaar_entrance": "Go into the Bazaar",
	"bazaar_door": "Go out to the trade square",
	"warship_ramp": "Walk up the ramp into the warship",
	"hold_ramp": "Walk down the ramp to the spaceport",
	"hall_stairs": "Go up the grand stairs",
	# the council chamber after Gregorio's death (PhoenixCouncil)
	"cn_stairs": "Go down to the great hall",
	"cn_seat_mc": "Sit down at your place",
	"cn_map": "Look at the map of Breecia",
	"cn_armour": "Look at the armour",
	"cn_empty_chair": "Look at the empty chair",
	"cn_food": "Look at the side table",
	"cn_brazier": "Look at the brazier",
	"cn_balcony": "Look out of the balcony door",
	"upper_stairs": "Go down to the great hall",
	"arena_ramp": "Walk up the ramp onto the field",
	"field_ramp": "Go down under the stands",
	"bazaar_stairs": "Go up to the gallery",
	"gallery_stairs": "Go down to the stalls",
	"exchange_stairs": "Go up to the ring",
	"ring_stairs": "Go down to the floor",
	"hold_ladder": "Climb up to the bridge",
	"bridge_ladder": "Climb down to the hold",
	"hall_library": "Go into the library",
	"library_door": "Go back to the great hall",
	"library_shelves": "Read the books",
	"library_shelves_e": "Read the books",
	"library_desk": "Look at the librarian's desk",
	"library_portrait": "Look at the portrait",
	"founding_case": "Look at the glass case",
	"library_bust": "Look at the bust",
	"lasta_door": "Board the Lasta",
	"eternal_flame": "Look at the eternal flame",
	"statue_w": "Look at the statue",
	"statue_e": "Look at the statue",
	"great_bridge": "Look over the Great Bridge",
	"volcano": "Look up at the volcano",
	"quarry": "Look at the quarry",
	"lava_pool": "Look at the lava pool",
	"lava_channel": "Look at the lava channel",
	"warship": "Look at the warship",
	"soup_kitchen": "Look at the soup kitchen",
	"checkpoint": "Look at the checkpoint",
	"tower": "Look at the control tower",
	"field_centre": "Look around the arena",
	"throne": "Look at the throne",
	"balcony": "Look out from the balcony",
	"council_table": "Look at the council table",
	"front_map": "Look at the map of the front",
	"study_desk": "Look at the desk",
	"strongbox": "Look at the strongbox",
	"lockers": "Look at the lockers",
	"kit_store": "Look at the kit store",
	"bazaar_stalls": "Look at the stalls",
	"gallery_rail": "Look down from the gallery",
	"cloth_bales": "Look at the cloth",
	"price_boards": "Look at the price boards",
	"seal": "Look at the seal in the floor",
	"ring_rail": "Look down from the ring",
	"landing_craft": "Look at the landing craft",
	"crates": "Look at the crates",
	"bridge_window": "Look out of the bridge window",
	"captain_chair": "Look at the captain's chair",
	"hall_dinner": "Go through the east door",
	"corridor_hall": "Go back to the great hall",
	"corridor_banquet": "Go into the banquet hall",
	"banquet_door": "Go out to the corridor",
	"banquet_kitchen": "Go into the kitchen",
	"kitchen_banquet": "Go into the banquet hall",
	"kitchen_pantry": "Go into the pantry",
	"pantry_door": "Go back to the kitchen",
	"kitchen_yard": "Go out to the service yard",
	"yard_kitchen": "Go back into the kitchen",
	"seat_mc": "Sit down at your place",
	"corridor_portraits": "Look at the portraits",
	"banquet_roast": "Look at the sideboard",
	"kitchen_hearth": "Look at the hearth",
	"kitchen_range": "Look at the range",
	"pantry_hams": "Look at the hams",
	"pantry_wine": "Look at the wine rack",
	"yard_cart": "Look at the cart",
	"yard_crates": "Look at the crates",
	"yard_gate": "Look at the gate",
	# the ghetto (PhoenixGhetto)
	"ridge_west": "Look at the lava channel",
	"ridge_east": "Look at the ridge",
	"wall_of_names": "Read the names on the wall",
	"tent_school": "Look into the tent school",
	"shack_entrance": "Knock on the door",
	"shack_door": "Go out to the ghetto",
	"shack_cot": "Look at the cot",
	"shack_drawing": "Look at the drawing",
	"shack_stove": "Look at the stove",
	# the KinderYouth school inside the volcano (PhoenixStorm)
	"quarry_adit": "Go into the old adit",
	"adit_out": "Go out to the quarry",
	"adit_tube": "Go on into the lava tube",
	"adit_cart": "Look at the cart",
	"adit_picks": "Look at the picks",
	"tube_adit": "Go back into the adit",
	"tube_store": "Go up into the storeroom",
	"tube_bridge": "Look at the crust bridge",
	"kyard_store": "Go down into the lava tube",
	"kyard_dorms": "Climb to the dormitory floor",
	"kyard_hall": "Look into the guard room",
	"kyard_gate": "Look at the gate",
	"kyard_flag": "Look at the flag",
	"kdorm_yard": "Go down to the drill yard",
	"kdorm_up_w": "Climb the near stairs",
	"kdorm_up_e": "Climb the far stairs",
	"kdorm_wash": "Look into the washroom",
	"kdorm_matron": "Look into the matron's room",
	"kdorm_linen": "Look at the shelves",
	"kdorm_cell": "Look into the cell",
	"kdorm_boots": "Look at the boots",
	"kdmh_far_stairs": "Go to the far stairs",
	"kdmh_wash": "Go into the wash room",
	"kdmh_matron": "Knock on the matron's door",
	"kdmh_near_stairs": "Go to the near stairs",
	"kdmh_cooler": "Try the cooler's door",
	"kdmr_dorm_a": "Go out to the hall",
	"kdmr_dorm_b": "Go out to the hall",
	"kdmr_far_stairs": "Go out to the hall",
	"kdmr_dorm_c": "Go out to the hall",
	"kdmr_wash": "Go out to the hall",
	"kdmr_matron": "Go out to the hall",
	"kdmr_near_stairs": "Go out to the hall",
	"kdmr_cooler": "Try the door to the hall",
	"kdm_far_stairs_boots": "Go into the boot room",
	"kdm_boots_far_stairs": "Go out to the far stairs",
	"kdm_near_stairs_linen": "Go into the linen store",
	"kdm_linen_near_stairs": "Go out to the near stairs",
	"kdm_linen_cooler": "Try the door to the cooler",
	"kdm_cooler_linen": "Try the door to the linen store",
	"kdm_wash_matron": "Go into the matron's room",
	"kdm_matron_wash": "Go into the wash room",
	"kdm_matron_near_stairs": "Try the door to the stairs",
	"kdm_near_stairs_matron": "Try the door to the matron's room",
	"kcl_down_w": "Go down the near stairs",
	"kcl_up_w": "Climb the near stairs",
	"kcl_down_e": "Go down the far stairs",
	"kcl_up_e": "Climb the far stairs",
	"kcl_classroom": "Look at the board",
	"kcl_classroom_2": "Look at the board",
	"kcl_teachers": "Look at the table",
	"kcl_teachers_2": "Look at the table",
	"kcl_maps": "Look at the map",
	"kcl_library": "Look at the books",
	"kcl_store": "Look into the store",
	"kcl_records": "Look at the files",
	"kclh_class1": "Go into classroom 1",
	"kclh_study": "Go into the teachers' study",
	"kclh_records": "Go into the records room",
	"kclh_far_stairs": "Go to the far stairs",
	"kclh_maps": "Go into the map room",
	"kclh_class2": "Go into classroom 2",
	"kclh_library": "Go into the library",
	"kclh_near_stairs": "Go to the near stairs",
	"kclh_store": "Go into the store",
	"kclh_instructors": "Go into the instructors' room",
	"kclr_class1": "Go out to the hall",
	"kclr_study": "Go out to the hall",
	"kclr_records": "Go out to the hall",
	"kclr_far_stairs": "Go out to the hall",
	"kclr_maps": "Go out to the hall",
	"kclr_class2": "Go out to the hall",
	"kclr_library": "Go out to the hall",
	"kclr_near_stairs": "Go out to the hall",
	"kclr_store": "Go out to the hall",
	"kclr_instructors": "Go out to the hall",
	"kcld_library_class2": "Go into classroom 2",
	"kcld_class2_library": "Go into the library",
	"kcld_class2_maps": "Go into the map room",
	"kcld_maps_class2": "Go into classroom 2",
	"kcld_maps_far_stairs": "Go into the far stairs room",
	"kcld_far_stairs_maps": "Go into the map room",
	"kyh_down_w": "Go down the near stairs",
	"kyh_down_e": "Go down the far stairs",
	"kdorm_a": "Open dormitory A",
	"kdorm_b": "Open dormitory B",
	"kdorm_c": "Open dormitory C",
	"kyh_opto": "Open Opto's door",
	"kyh_portrait": "Look at the portrait",
	"kyh_dining": "Look at the tables",
	"kyh_kitchen": "Look at the range",
	"kyh_chapel": "Look at the fire",
	"kyh_headmaster": "Look at the desk",
	"kyh_trophies": "Look at the trophies",
	"opto_room_door": "Go out to the gallery",
	"opto_room_bed": "Look at the bed",
	"opto_room_desk": "Look at the desk",
	"kghh_great": "Go into the great hall",
	"kghh_headmaster": "Go into the headmaster's office",
	"kghh_seniors": "Go into the seniors' corridor",
	"kghh_far_stairs": "Go to the far stairs",
	"kghh_dining": "Go into the dining hall",
	"kghh_kitchen": "Try the kitchen door",
	"kghh_chapel": "Go into the chapel",
	"kghh_near_stairs": "Go to the near stairs",
	"kghr_great": "Go out to the gallery",
	"kghr_headmaster": "Go out to the gallery",
	"kghr_seniors": "Go out to the gallery",
	"kghr_far_stairs": "Go out to the gallery",
	"kghr_dining": "Go out to the gallery",
	"kghr_kitchen": "Try the door to the gallery",
	"kghr_chapel": "Go out to the gallery",
	"kghr_near_stairs": "Go out to the gallery",
	"kghd_headmaster_great": "Go into the great hall",
	"kghd_great_headmaster": "Go into the headmaster's office",
	"kghd_headmaster_trophies": "Go into the trophy room",
	"kghd_trophies_headmaster": "Go into the headmaster's office",
	"kghd_trophies_near_stairs": "Try the door to the stairs",
	"kghd_near_stairs_trophies": "Try the door to the trophy room",
	"kghd_near_stairs_chapel": "Go into the chapel",
	"kghd_chapel_near_stairs": "Go out to the near stairs",
	"kghd_chapel_kitchen": "Try the door to the kitchen",
	"kghr_oath_stair": "Climb the Oath Stair",
	"ks_stair": "Go down the Oath Stair",
	"ksh_robing": "Go into the Robing Room",
	"ksr_robing": "Go out onto the terrace",
	"ksr_up": "Go up the back stair",
	"ks_hatch": "Go down through the hatch",
	"ks_ladder_top": "Climb down the ladder",
	"ks_ladder_low": "Climb up the ladder",
	"ks_bell": "Cut the bell loose",
	"ks_fire": "Tip the Phoenix Fire over",
	"kghd_kitchen_chapel": "Go into the chapel",
	"kghd_kitchen_dining": "Go into the dining hall",
	"kghd_dining_kitchen": "Go into the kitchen",
	"kghd_dining_far_stairs": "Go out to the far stairs",
	"kghd_far_stairs_dining": "Try the door to the dining hall",
}
const LOOKS := {
	"eternal_flame": "A fire in an obsidian bowl, fed from the lava below the square. It has burned since Breecia was founded, the plaque says, and a guard stands by it day and night.",
	"statue_w": "A soldier in red stone, a sabre raised, his foot on a broken shield. The shield has the Old Republic's star on it.",
	"statue_e": "A woman in red stone holding up a child. The child holds up a torch. The plaque reads: FOR THOSE WHO COME AFTER.",
	"great_bridge": "The Great Bridge carries the avenue over the west lava channel. The stone is warm through your boots, and the air above the lava shakes.",
	"volcano": "The volcano fills the sky in the north-east. Smoke rises from the top all the time, and the ash comes down on the city as fine grey snow.",
	"quarry": "Terraces cut into the volcano's slope, black and shining. Workers cut obsidian out in blocks; most of the city is built from what comes out of here.",
	"lava_pool": "A pool of lava on the black field, crusted over at the edges and bright in the middle. Something pops in it every few seconds.",
	"lava_channel": "The lava runs through the city in a stone channel, slow and orange, with black crust floating on it. Nobody has put a railing on the bank. Nobody needs one.",
	"warship": "The Breecian warship that stopped the Lasta in orbit. Red and white on the hull, rows of guns along both sides, and soldiers going up and down the ramp.",
	"soup_kitchen": "A long queue of Lenovijans in front of a hatch. A woman ladles soup into whatever people hold out. The queue is longer than the pot.",
	"checkpoint": "A barrier, a flagpole and two soldiers at the end of the bridge. On this side the streets are swept. On the other side the ash lies where it falls.",
	"tower": "The spaceport's control tower, red stone up to the top and a glass room on it. Someone up there is watching the Lasta.",
	"field_centre": "The arena's field, laid in an old crater. The stands go up on every side in red stone, and the ash has been swept off the sand.",
	"throne": "A high seat of black obsidian, carved with wings. It looks very hard to sit on.",
	"balcony": "From the balcony the whole of Phoenix lies below: the avenue, the bridges glowing over the lava, the arena's bowl, and far to the south-east, under the ash, the ghetto.",
	"council_table": "A long table of red stone with eleven chairs. Papers in neat stacks, each with a red seal.",
	"front_map": "A map of the front, pinned to the wall. Red pins for Breecia, blue ones for the Republic. In the middle a whole region is crossed out and written over by hand: LENOVIJA.",
	"study_desk": "A heavy desk with an inkwell and a pen. The drawers are locked.",
	"strongbox": "An iron strongbox, bolted to the floor. It has three locks.",
	"lockers": "Lockers for the arena's fighters, names scratched on the doors. A few of the names are crossed out.",
	"kit_store": "Wooden swords, padded shields and practice spears in racks, and a bucket of sand for the floor.",
	"bazaar_stalls": "Spices, dried fish, obsidian knives and pots of every size. The Bazaar keepers shout their prices over each other.",
	"gallery_rail": "Below, the Bazaar is all noise and colour. From up here you can see who is stealing from whom.",
	"cloth_bales": "Bales of red and white cloth, enough to dress a whole army. One bale is labelled FOR THE PARADE.",
	# the rooms round the KinderYouth school's crater
	"kdorm_matron": "The matron's room: a narrow bed, a cabinet of brown bottles with a red cross on the door, and a ledger. Names, temperatures, and a column headed CRIED AT NIGHT, with ticks in it.",
	"kdorm_linen": "Grey blankets and sheets, each folded to the same size. A card on the shelf: ONE BLANKET PER PUPIL. NO EXCEPTIONS.",
	"kdorm_cell": "A cell no bigger than a cupboard: a plank to sleep on, a bucket, and days scratched into the wall in fives. Somebody stopped at twenty-three.",
	"kdorm_boots": "Boots in pairs under a bench, polished, the laces tucked in. Each pair has a number painted on the heel instead of a name.",
	"kcl_maps": "A map of the front, with LENOVIJA painted over in red. Little paper flags mark where each year's seniors were sent.",
	"kcl_library": "The same red seal on every spine: the President's speeches, the history of Breecia, drill manuals. On the last shelf, a book of fairy tales with every story about a king cut out.",
	"kcl_store": "Chalk, slates, spare uniforms in three sizes, and a crate of wooden practice swords with the edges worn round.",
	"kcl_records": "Steel cabinets of files, one for each pupil: a photograph, a home town, and a mark from one to five for LOYALTY. The drawer for Opto's year is open, and his folder is empty.",
	"kyh_dining": "Long tables laid for the morning: tin bowls upside down, a spoon beside each, all in straight lines.",
	"kyh_kitchen": "The range is still warm. A pot of porridge the size of a bathtub, and a list on the wall of how much each age is allowed.",
	"kyh_chapel": "A small hall round a bowl of lava, the phoenix's fire. The benches face it, and a line painted on the wall reads: FROM THE ASHES, THE STATE.",
	"kyh_headmaster": "A letter on the desk, half written: \"...the President's young guest is still not suitable. I recommend the arena.\" The rest is not written yet.",
	"kyh_trophies": "Cups and shields from the school's tournaments. The names on the oldest are the names of the hackers on the galleries below.",
	"price_boards": "Boards of prices in chalk, rubbed out and written over all day: obsidian, sulphur, grain, ship parts. The grain price is underlined twice.",
	"seal": "Breecia's seal set into the floor in red and white stone: a phoenix over a volcano.",
	"ring_rail": "From the ring you see the whole Exchange floor below, the traders shouting at the boards.",
	"landing_craft": "A landing craft on rails, ready to drop out of the hold. Scorch marks on the nose.",
	"crates": "Crates stencilled with Breecia's seal. Ammunition, mostly, and a few marked MEDICINE.",
	"bridge_window": "Through the bridge window: the spaceport, the Lasta beside the warship, and the avenue running up to the palace.",
	"captain_chair": "The captain's chair, high and padded, with a speaking tube by each arm. The captain went down to the pad with the honour guard.",
	"library_desk": "The librarian's desk, with nobody at it. A card on it says: ASK FOR ANY BOOK. Under it, in smaller letters: BOOKS NOT ON THE SHELVES DO NOT EXIST.",
	"library_portrait": "Gregorio in a red coat, painted twice as large as life, with the volcano behind him and a phoenix rising from its smoke. The painter has made him younger and taller.",
	"founding_case": "Under the glass, a yellowed page in a firm hand: THE DECLARATION OF THE INDEPENDENT STATE OF BREECIA. Five signatures at the bottom. The first is Gregorio's, the largest. The other four are small and hard to read.",
	"library_bust": "A white stone bust of the President, polished bright on the nose where people touch it for luck. The plaque reads: GREGORIO, THE FLAME OF BREECIA, VOLCANO OF THOUGHT, FATHER OF THE NATION.",
	"corridor_portraits": "Portraits in heavy frames, one after another: Breecian generals, poets, a woman with a sword, a bearded man holding a fish. Every one of them is looking towards the banquet hall.",
	"banquet_roast": "A whole roast pig on a silver platter, an apple in its mouth, and plates stacked high beside it. Behind it, more is on the way.",
	"kitchen_hearth": "A hearth big enough to stand in, a pig turning on the spit over a bed of coals. The cook bastes it without looking.",
	"kitchen_range": "An iron range with three pots of soup, stew and something that smells of paprika.",
	"pantry_hams": "Hams hanging from hooks in a row, smoked dark. Each has a paper tag: the date, and a red seal.",
	"pantry_wine": "A wine rack full to the top. Most of the bottles have the President's portrait on the label.",
	"yard_cart": "A supply cart, half unloaded: sacks of flour and a crate of onions. The horse has been taken away; the shafts rest on a block.",
	"yard_crates": "Crates of fruit from the southern farms, stencilled FOR THE PALACE.",
	"yard_gate": "A steel gate, shut and locked. Through the bars you can see a queue of carts waiting to come in.",
}
## The links open between the bridge greeting and the pad (warship_way_out).
const WARSHIP_WAY := ["bridge_ladder", "hold_ladder", "hold_ramp", "warship_ramp"]
## Boarding the Lasta for Kalafat: Main opens her control room (LastaFlightWorld).
signal lasta_flight_requested
## The fleet battle is won and the flagship hooked: Main opens FlagshipWorld.
signal flagship_requested
## The Lastans set off home through Republic space: the Dust Coyotes' raid (CoyoteRaidWorld).
signal coyote_raid_requested
const ART := "res://assets/art/phoenix/"
const FLAG_PREFIX := "phoenix_"
## The parade route, from the pad by the Lasta to the palace square.
const PARADE := ["parade_0", "parade_1", "parade_2", "parade_3", "parade_4", "parade_5", "parade_6",
	"parade_7", "parade_8", "parade_9", "parade_10", "parade_11"]
## Malko waits while the body the player is in is further away than this.
const PARADE_LEAD := 72.0
const MALKO_SPEED := 38.0
## Lines on the way, played when Malko reaches the parade point with this index.
const PARADE_LINES := {
	2: [["", "The crowds line the avenue on both sides, waving red and white flags. When they see you, they cheer."],
		["Opto", "Are they cheering for us? Us?"],
		["Malko", "For the ones who brought down Julius! Wave, lad. They've waited all morning."]],
	5: [["Donat", "(Quietly.) Half of these people were told to be here. Look at the ones at the back. Nobody's waving."]],
	6: [["Malko", "The Great Bridge! Built over the lava in a single summer. Mind the heat, it's in the stone."],
		["Opto", "My boots are melting. I think my boots are melting."]],
	8: [["Malko", "The trade square. The Bazaar on your left, the Exchange on your right. Anything in Breecia can be bought here."],
		["Donat", "Anything?"],
		["Malko", "(He laughs.) Anything honest."]],
	10: [["", "The avenue climbs to the palace square. At the top the eternal flame burns in its obsidian bowl, and the palace stands on its black hill above it."]],
}
## Lines the citizens say in turn when talked to after the meeting.
const WALKERS := {
	"stonecutter": {"name": "Stonecutter", "art": "worker", "route": ["walk_quarry", "walk_palace_lane", "walk_square_e"], "lines": [
		"Obsidian cuts you if you look at it wrong. I've got the scars to prove it.",
		"Every block in the palace came off that slope. My father cut half of them.",
	]},
	"merchant": {"name": "Merchant", "art": "citizen_0", "route": ["walk_trade_w", "walk_trade_e", "walk_trade_s"], "lines": [
		"Grain went up again. The war eats it faster than the farms can grow it.",
		"You're the ones from the parade? Buy something, then. Heroes pay full price.",
		"The Volcano of Thought himself once bought a fig at my stall. Eleven years ago. I still haven't washed the scale.",
	]},
	"veteran": {"name": "Veteran", "art": "citizen_1", "route": ["walk_avenue_n", "walk_avenue_m", "walk_square_w"], "lines": [
		"Twenty years against the Republic. I was there for twelve of them. The rest I spent learning to walk again.",
		"The President was out on the front himself, in the early years. Say what you like, he doesn't send anyone where he wouldn't go.",
	]},
	"arena_fan": {"name": "Arena fan", "art": "citizen_2", "route": ["walk_arena", "walk_old_w", "walk_old_e"], "lines": [
		"The arena's been dark since the season ended. You should see it full: sixty thousand people, all of them shouting.",
		"The best fighters go to the front, so the arena gets the second best. Still worth it.",
	]},
	"porter": {"name": "Porter", "art": "citizen_3", "route": ["walk_port_w", "walk_port_e", "walk_lower_w"], "lines": [
		"The warship came in with you on a string. Never seen that before. They usually shoot first.",
		"Carry this, carry that. The spaceport never sleeps, and neither do I.",
	]},
	"lower_town_woman": {"name": "Woman", "art": "citizen_4", "route": ["walk_lower_w", "walk_lower_s", "walk_lower_e"], "lines": [
		"The ash gets into everything. The bread, the beds, your teeth. You stop noticing after a year or two.",
		"My son's in the army. He writes every month. Most months.",
	]},
	"lenovijan_old_man": {"name": "Old man", "art": "refugee_0", "route": ["walk_ghetto_w", "walk_ghetto_m", "walk_ghetto_s"], "lines": [
		"Lenovija? There is no Lenovija. You can look on any map in this city.",
		"I had a house with a garden once. Plums. You can't grow plums in ash.",
		"They call him the Flame of Breecia. We know what a flame does. We lived next to one.",
	]},
	"lenovijan_girl": {"name": "Girl", "art": "refugee_2", "route": ["walk_ghetto_m", "walk_ghetto_e", "walk_ghetto_s"], "lines": [
		"Are you from the parade? We heard the music from here.",
		"Mum says don't talk to anyone in a uniform. You're not in a uniform, so it's fine.",
	]},
}
## The Bazaar's keepers stand at their stalls and talk; their shops are not in the game yet.
const KEEPERS := {
	"keeper_food": {"name": "Food seller", "art": "citizen_5", "lines": [
		"Sulphur-smoked fish, the best in Breecia. Nothing for sale today, the parade took everyone's stock.",
		"Come back another day. We'll have something for you.",
	]},
	"keeper_cloth": {"name": "Cloth seller", "art": "citizen_6", "lines": [
		"Red and white, red and white. The parade bought me out. Come back another day.",
		"Every flag you saw today, I sewed the edges. My fingers still hurt.",
	]},
}
## The dinner in the banquet hall (create_phoenix_dinner_concept.py): the rest
## of the KUD, two ministers and General, each at their seat ("seat_<id>"),
## with lines in turn when talked to before the dinner starts.
const GUESTS := {
	"stipki": {"name": "Štipki", "art": "stipki", "lines": [
		"Štipki. From the mountains. We don't talk much up there; the wind takes the words.",
		"(He pours you a glass of something clear and pushes it over.) Drink. It's from home.",
	]},
	"bojko": {"name": "Bojko", "art": "bojko", "lines": [
		"Bojko. The lance by the door is mine. Nobody else in the palace can lift it.",
		"Julius's men used to run when they saw my feathers. Now there's nobody left to run. I miss it a little.",
	]},
	"olgra": {"name": "Olgra", "art": "olgra", "lines": [
		"Olgra. (She looks past you at Opto.) You're the one from Skamp. The one who made a shield in the middle of a fight.",
		"I'm not an Admin. I came up through the KinderYouth. The President likes telling people that; you'll hear it before the soup.",
		"Don't stare at the Admins. They're people. Mostly.",
		"Malko kept my seat. He always does. If he offers you the plum brandy, say no; he makes it himself.",
	]},
	"treasury": {"name": "Treasury minister", "art": "minister_treasury", "lines": [
		"Thirty-one roasts, nine barrels, two hundred candles. I count. Someone has to.",
		"The war costs, young man. Everything costs. Loyalty is the only thing we get for free.",
	]},
	"interior": {"name": "Interior minister", "art": "minister_interior", "lines": [
		"Interior: police, prisons, papers. If you lose your papers in Phoenix, come to me. Better not to lose them.",
		"Your pilot asked my men the way to the pilots' hostel. They'll show her. They'll keep showing her.",
	]},
	"general": {"name": "General", "art": "general", "lines": [
		"(General looks at you, then at the roast. He has more medals than anyone at the table.)",
		"(A soldier walking behind his chair salutes him. General does not salute back.)",
		"(General puts his chin on the tablecloth, right beside the President's plate, and waits.)",
	]},
}
## The palace staff at the dinner and in the kitchen: marker, name, sprite, lines.
const STAFF := {
	"banquet_guard_0": ["Guard", "soldier_cossack", ["(He stands by the door and does not move.)"]],
	"banquet_guard_1": ["Guard", "soldier_chokha", ["(He stands by the door and does not move.)"]],
	"banquet_guard_2": ["Guard", "soldier_chokha", ["The kitchen's through here. Mind the servants; they don't stop for anybody."]],
	"banquet_guard_3": ["Guard", "soldier_cossack", ["(He watches the ministers, not the dancers.)"]],
	"servant_0": ["Servant", "servant", ["Roast pig, sir? Or roast pig?", "Cook says nobody leaves hungry. Cook means it."]],
	"servant_1": ["Servant", "servant_jug", ["Wine? It's from the President's own vineyard. The label says so."]],
	"kitchen_cook": ["Cook", "cook", [
		"Out of my kitchen! ...Unless you're hungry. Here, a piece of crackling. Now out.",
		"Half of this goes back uneaten. Don't ask me where it goes after.",
	]],
	"kitchen_servant": ["Servant", "servant", ["Trays out, plates back, trays out. Thirty-one roasts. My arms are longer than when I started."]],
}
## The kolo: six dancers in a ring round "dinner_dance", turning slowly.
const KOLO_RADII := Vector2(30, 18)
const KOLO_SPEED := 0.7
const COURIER_SECONDS := 2.6
## The light: an orange dusk under the ash, the same outside and in the rooms.
const PHOENIX_LIGHT := Color(1.0, 0.86, 0.8)
## The Lasta at the spaceport: the Otpornik drawing at 0.75, as on Skamp.
const LASTA_TEXTURE := "res://assets/art/otpornik/lasta.png"
const LASTA_SCALE := 0.75
const SOLDIER_ART := ["soldier_cossack", "soldier_chokha"]
## How far the camera looks up from the square to the balcony, and how long it takes.
const BALCONY_LOOK := Vector2(0, -150)
const LOOK_SECONDS := 1.2
## How high the crowd hops while the parade passes.
const HOP_HEIGHT := 3.0
const HOP_SPEED := 9.0

var markers: Dictionary = {}
var area_rects: Dictionary = {}
var veki: StationStaff
var malko: ParadeGuide
var gregorio: StationStaff
## Gregorio on the palace balcony, waving to the square.
var balcony_gregorio: Sprite2D
var lasta_sprite: Sprite2D
var party: TravelParty
var preparation: PhoenixPreparation
var homecoming: PhoenixHomecoming
var ghetto: PhoenixGhetto
var opto_leaves: PhoenixOptoLeaves
var confrontation: PhoenixConfrontation
var escape: PhoenixEscape
var storm: PhoenixStorm
var council: PhoenixCouncil
## The fleet's return from Kalafat and the battle with Sevina's fleet.
var fleet_home: PhoenixFleetHome
## After the boarding of Sevina's flagship: the feast, Dvornik in the cells,
## the plan to ally with Engineeria (PhoenixAftermath).
var aftermath: PhoenixAftermath
## Test hook: an ArenaMcAi that drives the player's body (phoenix_confrontation_smoke).
var fight_ai: ArenaMcAi
var party_olgra: OlgraFighter
## Where Olgra stands at the speech, from the party's place on the palace steps.
const OLGRA_ON_STEPS := Vector2(-26, -4)
var party_donat: DonatFighter
var party_opto: OptoFighter
var crowd: Array[Node2D] = []
var honour_guard: Array[StationStaff] = []
var guards: Array[StationStaff] = []
var walkers: Dictionary = {}
var keepers: Dictionary = {}
var light: CanvasModulate
## The dinner: guests by id of GUESTS, the staff by marker, the dancers and
## musicians (sprites only), and the courier with the news.
var guests: Dictionary = {}
var staff: Dictionary = {}
var dancers: Array[Node2D] = []
var musicians: Array[Node2D] = []
var courier: StationStaff
var _kolo_angle := 0.0
var _kolo_on := true
var _courier_tween: Tween
var _spots: Dictionary = {}
var _talks: Dictionary = {}
## Parade points whose lines have played since the world loaded.
var _lines_played: Dictionary = {}
var _hop_time := 0.0
var _wave_tween: Tween
var _look_tween: Tween
var _camera_area := ""
var _room_frame: RoomFrame

func _ready() -> void:
	add_to_group("game_world")
	actors_root = Node2D.new()
	actors_root.name = "Actors"
	add_child(actors_root)
	tiled_loader = TiledLoader.new()
	tiled_loader.name = "TiledWorld"
	add_child(tiled_loader)
	if not tiled_loader.load_map(PHOENIX_MAP):
		push_error("Phoenix map could not be loaded.")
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
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PHOENIX_MAP))
	for layer: Dictionary in data["layers"]:
		if layer["name"] == "Markers":
			for point: Dictionary in layer["objects"]:
				markers[point["name"]] = Vector2(point["x"], point["y"])
	for id: String in AREAS:
		area_rects[id] = Rect2(marker(id + "_rect_origin"), marker(id + "_rect_end") - marker(id + "_rect_origin"))
	_spawn_player(GameState.PHOENIX_ARRIVAL, "res://art/concepts/source/player.png")
	player.respawn_position = marker("respawn")
	player.respawn_location_name = "Phoenix"
	light = CanvasModulate.new()
	light.name = "AshLight"
	light.color = PHOENIX_LIGHT
	add_child(light)
	var lasta_at := marker("lasta_at")
	lasta_sprite = _sprite_at(LASTA_TEXTURE, lasta_at, LASTA_SCALE, lasta_at.y + 112.0 * LASTA_SCALE)
	lasta_sprite.name = "Lasta"
	veki = StationStaff.new()
	veki.name = "Veki"
	veki.configure("phoenix:veki", "Veki", "res://assets/art/iskra/npcs/veki.png", marker("veki_post"))
	actors_root.add_child(veki)
	veki.service_requested.connect(func(_id: String, _title: String) -> void: talk_to_veki())
	_spawn_spots()
	_spawn_admins()
	_spawn_soldiers()
	_spawn_crowd()
	_spawn_walkers()
	_spawn_keepers()
	_spawn_dinner()
	preparation = PhoenixPreparation.new(self)
	add_child(preparation)
	homecoming = PhoenixHomecoming.new(self)
	homecoming.name = "Homecoming"
	add_child(homecoming)
	ghetto = PhoenixGhetto.new(self)
	ghetto.name = "Ghetto"
	add_child(ghetto)
	opto_leaves = PhoenixOptoLeaves.new(self)
	opto_leaves.name = "OptoLeaves"
	add_child(opto_leaves)
	confrontation = PhoenixConfrontation.new(self)
	confrontation.name = "Confrontation"
	add_child(confrontation)
	escape = PhoenixEscape.new(self)
	escape.name = "Escape"
	add_child(escape)
	storm = PhoenixStorm.new(self)
	storm.name = "Storm"
	add_child(storm)
	council = PhoenixCouncil.new(self)
	council.name = "Council"
	add_child(council)
	fleet_home = PhoenixFleetHome.new(self)
	fleet_home.name = "FleetHome"
	add_child(fleet_home)
	aftermath = PhoenixAftermath.new(self)
	aftermath.name = "Aftermath"
	add_child(aftermath)
	apply_loaded_state()

func marker(id: String) -> Vector2:
	return Vector2(markers.get(id, GameState.PHOENIX_ARRIVAL))

## Which area `at` is in (the controlled body by default): "city" outside,
## "field" on the arena's field, a key of AREAS, or "" for the empty space
## between the areas.
func area(at: Vector2 = Vector2.INF) -> String:
	var spot := controlled_actor().global_position if at == Vector2.INF and player != null else at
	if OUTSIDE_RECT.has_point(spot):
		var off := (spot - FIELD_CENTRE) / FIELD_RADII
		return "field" if off.length_squared() < 1.0 else "city"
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
	_frame_room(area(), rect)

## The school's rooms lie close together on the map and most are smaller than
## the view, so the camera would show the rooms round them, people included.
## Inside the school (every "ky_" area but the yard) everything outside the
## room is painted black.
func _frame_room(id: String, rect: Rect2) -> void:
	var framed := id.begins_with("ky_") and id != "ky_yard"
	if _room_frame == null:
		if not framed:
			return
		_room_frame = RoomFrame.new()
		add_child(_room_frame)
	_room_frame.show_room(rect if framed else Rect2())

## A canvas layer over the world and under the UI that moves with the camera
## and paints black round one rect, in world coordinates.
class RoomFrame extends CanvasLayer:
	const REACH := 4000.0
	var _paint := Node2D.new()
	var _rect := Rect2()

	func _init() -> void:
		layer = 1
		follow_viewport_enabled = true
		add_child(_paint)
		_paint.draw.connect(_draw_frame)

	func show_room(rect: Rect2) -> void:
		_rect = rect
		visible = rect.has_area()
		_paint.queue_redraw()

	func _draw_frame() -> void:
		if not _rect.has_area():
			return
		var outer := _rect.grow(REACH)
		var black := Color.BLACK
		_paint.draw_rect(Rect2(outer.position, Vector2(outer.size.x, _rect.position.y - outer.position.y)), black)
		_paint.draw_rect(Rect2(Vector2(outer.position.x, _rect.end.y), Vector2(outer.size.x, outer.end.y - _rect.end.y)), black)
		_paint.draw_rect(Rect2(Vector2(outer.position.x, _rect.position.y), Vector2(_rect.position.x - outer.position.x, _rect.size.y)), black)
		_paint.draw_rect(Rect2(Vector2(_rect.end.x, _rect.position.y), Vector2(outer.end.x - _rect.end.x, _rect.size.y)), black)

func location_title() -> String:
	var id := area()
	if AREAS.has(id):
		return String(AREAS[id])
	return "THE ARENA" if id == "field" else "PHOENIX · BREECIA"

func story_status_text() -> String:
	var body := party.controlled_name() if party != null else "your own body"
	if not has_flag("greeted") and not has_flag("arrived"):
		return "On the Breecian warship's bridge. Malko is waiting for you. You are in %s." % body
	if not has_flag("arrived"):
		return "Go down the ladder, through the hold and out the ramp. Malko waits on the pad. You are in %s." % body
	if not has_flag("parade_done"):
		return "The parade: follow Malko up the Grand Avenue to the palace square. You are in %s." % body
	if not has_flag("gregorio_met"):
		return "President Gregorio is waiting for you in the palace. You are in %s." % body
	if dinner_on():
		return "Dinner with Gregorio and the KUD in the banquet hall: through the great hall's east door and the portrait corridor. Sit at your place to start. You are in %s." % body
	if not back_from_rock77():
		return "Gregorio is taking you to Rock 77 to meet the Sokoli. You are in %s." % body
	if aftermath.started():
		return aftermath.status() + " You are in %s." % body
	if fleet_home.started():
		return fleet_home.status() + " You are in %s." % body
	if council.chamber_open():
		return council.status() + " You are in %s." % body
	if confrontation.active() and has_flag("veki_left"):
		return confrontation.status() + " You are in %s." % body
	if homecoming.active():
		return homecoming.status() + " You are in %s." % body
	if has_flag("kids_asked"):
		return preparation.status() + " You are in %s." % body
	return "Back in Phoenix. You are in %s." % body

func has_flag(id: String) -> bool:
	return GameState.defeated_persistent_enemies.has(FLAG_PREFIX + id)

func set_flag(id: String) -> void:
	if not has_flag(id):
		GameState.defeated_persistent_enemies.append(FLAG_PREFIX + id)
		GameState.military_changed.emit()

## True between the greeting on the bridge and the pad: the party walks out of
## the warship by its ladder and ramp, and those are the only links open.
func warship_way_out() -> bool:
	return has_flag("greeted") and not has_flag("arrived")

## True from the meeting in the great hall until the courier's news: the
## guests are at the table and the party is expected for dinner.
func dinner_on() -> bool:
	return has_flag("gregorio_met") and not has_flag("dinner_done")

## True once Rock 77 is over (Rock77World adds "rock77_done").
func back_from_rock77() -> bool:
	return GameState.defeated_persistent_enemies.has("rock77_done")

## True from Malko's greeting until the party is on the palace square.
func parade_on() -> bool:
	return has_flag("arrived") and not has_flag("parade_done")

## A saved position counts only inside the city, the field or one of the
## areas; the space between them is open on the walk grid but nobody can get there.
func _safe_loaded_position(saved: Vector2) -> Vector2:
	if saved.is_finite() and area(saved) != "" and tiled_loader.is_walkable_position(saved):
		return saved
	return marker("arrival")

func capture_player_position() -> void:
	GameState.remember_player_position(player.global_position)

func apply_loaded_state() -> void:
	preparation.stop_training()
	council.stop_flight()
	fleet_home.stop()
	aftermath.stop()
	opto_leaves.stop()
	player.global_position = _safe_loaded_position(GameState.player_position)
	player.velocity = Vector2.ZERO
	GameState.player_position = player.global_position
	_sync_party()
	for pair: Array in [["donat", party_donat], ["opto", party_opto], ["olgra", party_olgra]]:
		if is_instance_valid(pair[1]):
			if pair[0] == "olgra":
				pair[1].revive(pair[1].max_health)
			GameState.apply_companion_health(pair[0], pair[1])
	_lines_played.clear()
	_look_back()
	_sync_story()
	refresh_camera()
	if fleet_home.active():
		fleet_home.resume.call_deferred()
	elif aftermath.active():
		aftermath.resume.call_deferred()
	elif council.in_flight():
		council.resume_flight.call_deferred()
	elif not has_flag("greeted") and not has_flag("arrived"):
		bridge_scene.call_deferred()
	elif not has_flag("arrived"):
		if area() == "city":
			pad_scene.call_deferred()
	elif has_flag("parade_done") and not has_flag("gregorio_met"):
		meeting_scene.call_deferred()
	elif back_from_rock77() and not has_flag("kids_asked"):
		study_scene.call_deferred()
	elif council.active():
		council.resume.call_deferred()
	elif confrontation.active():
		confrontation.resume.call_deferred()
	elif opto_leaves.active():
		opto_leaves.resume.call_deferred()
	elif homecoming.active():
		homecoming.resume.call_deferred()
	elif dinner_on() and area() == "banquet_hall":
		_seat_party()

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

## Invisible places to use: the doors, stairs, ramps and ladders between the
## areas, and things to look at.
class PhoenixSpot extends Node2D:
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
	for id: String in SPOTS:
		_add_spot(id, SPOTS[id])
	# The bolted doors on the KinderYouth school's floors (PhoenixCrater.try_door).
	for id: String in markers:
		if (id.begins_with("kbolt_") or id.begins_with("kshut_")) and not id.ends_with("_side"):
			_add_spot(id, "Try the door")

func _add_spot(id: String, text: String) -> void:
	var spot := PhoenixSpot.new()
	spot.name = "Spot_" + id
	spot.spot_id = id
	spot.text = text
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
	# Before the dinner Donat and Opto keep their seats in the banquet hall, and
	# follow the player again anywhere else.
	if dinner_on() and is_instance_valid(party_donat):
		if area(to) == "banquet_hall":
			_seat_party()
		else:
			for companion: RaidSoldier in [party_donat, party_opto]:
				if companion.order == "hold":
					companion.set_order("follow")
	refresh_camera()
	var ui := _ui()
	if ui != null:
		ui.refresh_location()

## Uses spot `id`: through a door, up or down stairs, a ramp or a ladder to
## the other end of its link, the library's books, or a look at something.
func _on_spot(id: String) -> void:
	if id.begins_with("kbolt_") or id.begins_with("kshut_"):
		storm.crater.try_door(id)
		return
	if aftermath.use_spot(id):
		return
	if fleet_home.use_spot(id):
		return
	if council.use_spot(id):
		return
	if ghetto.use_spot(id):
		return
	if storm.use_spot(id):
		return
	if id == "upper_stairs" and confrontation.stairs_shut():
		GameState.notify("The stairs are shut: the KUD are between you and them.")
		return
	if LINKS.has(id) and warship_way_out() and WARSHIP_WAY.has(id):
		move_player(marker(LINKS[id]))
		if id == "hold_ramp":
			pad_scene()
		return
	if id == "seat_mc":
		if dinner_on():
			dinner_scene()
		else:
			_tell("", "Your chair at the head table, beside the President's. The cushion still has the shape of you in it.")
		return
	if LINKS.has(id) and has_flag("parade_done"):
		move_player(marker(LINKS[id]))
		if id == "corridor_banquet" and dinner_on():
			welcome_scene()
		return
	if LINKS.has(id):
		if not has_flag("parade_done"):
			GameState.notify("Not now: Malko is waiting, and so is the whole city.")
			return
		move_player(marker(LINKS[id]))
		return
	if id == "field_centre" and has_flag("donat_left") and not preparation.training_complete():
		preparation.start_training()
		return
	match id:
		"lasta_door": talk_to_veki()
		"library_shelves", "library_shelves_e": open_library()
		_:
			if LOOKS.has(id):
				_tell("", LOOKS[id])

## The President's Library: Breecia's own account of its founding, of
## Gregorio and of the war, told the way the State wants it told.
func open_library() -> void:
	var ui := _ui()
	if ui != null:
		ui.open_service("phoenix_library", "The President's Library")

# ---------- people ----------

func _ui() -> GameUI:
	return get_tree().get_first_node_in_group("game_ui") as GameUI

func _line(speaker: String, text: String) -> Dictionary:
	var focus: Node2D = null
	# At the fleet's return the speakers stand at the spaceport, wherever else
	# the story has them.
	if fleet_home != null and fleet_home.scene_on():
		focus = fleet_home.focus(speaker)
		if focus != null:
			return {"speaker": speaker, "text": text, "focus": focus}
	if aftermath != null:
		focus = aftermath.focus(speaker)
		if focus != null:
			return {"speaker": speaker, "text": text, "focus": focus}
	match speaker:
		"Veki": focus = veki
		"Malko": focus = malko if malko.visible else null
		"Gregorio": focus = gregorio if gregorio.visible else (balcony_gregorio if balcony_gregorio.visible else null)
		"Donat": focus = party_donat if is_instance_valid(party_donat) else null
		"Opto": focus = party_opto if is_instance_valid(party_opto) else null
		"MC": focus = player
	for id: String in WALKERS:
		if WALKERS[id]["name"] == speaker and walkers.has(id):
			focus = walkers[id]
	for id: String in KEEPERS:
		if KEEPERS[id]["name"] == speaker and keepers.has(id):
			focus = keepers[id]
	for id: String in GUESTS:
		if GUESTS[id]["name"] == speaker and guests.has(id) and (guests[id] as Node2D).visible:
			focus = guests[id]
	if speaker == "Soldier" and courier != null and courier.visible:
		focus = courier
	if focus == null and council != null:
		focus = council.focus(speaker)
	if focus == null and ghetto != null:
		focus = ghetto.focus(speaker)
	if focus == null and opto_leaves != null:
		focus = opto_leaves.focus(speaker)
	if focus == null and confrontation != null:
		focus = confrontation.focus(speaker)
	if focus == null and storm != null:
		focus = storm.focus(speaker)
	return {"speaker": speaker, "text": text, "focus": focus}

func _lines(pairs: Array) -> Array:
	return pairs.map(func(pair: Array) -> Dictionary: return _line(String(pair[0]), String(pair[1])))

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

## The next line in turn for `who`, counting talks since the world loaded.
func next_line(who: String, lines: Array) -> String:
	var count: int = _talks.get(who, 0)
	_talks[who] = count + 1
	return String(lines[count % lines.size()])

func _spawn_admins() -> void:
	malko = ParadeGuide.new()
	malko.name = "Malko"
	malko.configure("phoenix:malko", "Malko", ART + "malko.png", marker("malko_post"))
	actors_root.add_child(malko)
	malko.world = self
	malko.service_requested.connect(func(_id: String, _title: String) -> void: talk_to_malko())
	malko.arrived.connect(_on_malko_arrived)
	gregorio = StationStaff.new()
	gregorio.name = "Gregorio"
	gregorio.configure("phoenix:gregorio", "Gregorio", ART + "gregorio.png", marker("hall_gregorio"))
	actors_root.add_child(gregorio)
	gregorio.service_requested.connect(func(_id: String, _title: String) -> void: talk_to_gregorio())
	# On the balcony he stands in front of the palace sprite, which is sorted by its bottom edge.
	var feet := marker("balcony_gregorio")
	balcony_gregorio = Sprite2D.new()
	balcony_gregorio.name = "BalconyGregorio"
	balcony_gregorio.texture = load(ART + "gregorio.png") as Texture2D
	balcony_gregorio.centered = false
	balcony_gregorio.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	balcony_gregorio.position = feet - Vector2(balcony_gregorio.texture.get_width() * 0.5, balcony_gregorio.texture.get_height() - 2)
	balcony_gregorio.z_index = 100 + int(marker("palace_bottom").y) + 1
	balcony_gregorio.visible = false
	actors_root.add_child(balcony_gregorio)

func _soldier(id: String, at: Vector2, index: int, lines: Array) -> StationStaff:
	var soldier := StationStaff.new()
	soldier.name = id
	soldier.configure("phoenix:" + id, "Soldier", ART + String(SOLDIER_ART[index % SOLDIER_ART.size()]) + ".png", at)
	actors_root.add_child(soldier)
	soldier.service_requested.connect(func(_id: String, _title: String) -> void:
		# After Opto's send-off the palace's guards give one answer (PhoenixOptoLeaves).
		if id.begins_with("SquareGuard") and opto_leaves.talk_palace("Soldier"):
			return
		_tell("Soldier", next_line(id, lines)))
	return soldier

func _spawn_soldiers() -> void:
	var honour_lines := ["(He stares straight ahead and does not move.)"]
	var square_lines := [
		"Welcome to Phoenix. Keep to the avenue, please.",
		"The President's guard. We don't talk on duty. (He just did.)",
		"Long live the Flame of Breecia! (He looks round to check that somebody heard him.)",
	]
	var checkpoint_lines := [
		"Guests of the President may cross. Mind your pockets on the other side.",
		"Lenovijans stay that side of the bridge after dark. Orders.",
	]
	var index := 0
	while markers.has("honour_guard_%02d" % index):
		honour_guard.append(_soldier("HonourGuard%02d" % index, marker("honour_guard_%02d" % index), index, honour_lines))
		index += 1
	index = 0
	while markers.has("square_guard_%02d" % index):
		guards.append(_soldier("SquareGuard%02d" % index, marker("square_guard_%02d" % index), index, square_lines))
		index += 1
	for k in 2:
		var guard := StationStaff.new()
		var id := "Checkpoint%d" % k
		guard.name = id
		guard.configure("phoenix:" + id, "Soldier", ART + String(SOLDIER_ART[k % SOLDIER_ART.size()]) + ".png", marker("checkpoint_%d" % k))
		actors_root.add_child(guard)
		# Closed from the offers after Krpa on (PhoenixGhetto).
		guard.service_requested.connect(func(_id: String, _title: String) -> void:
			if not ghetto.talk_checkpoint():
				_tell("Soldier", next_line(id, checkpoint_lines)))
		guards.append(guard)
	var crew_lines := [
		"Welcome aboard. Sorry about the guns. We point them at everybody.",
		"Mind the ladder. The rungs get hot when we come in through the ash.",
		"The ones who killed Julius, on my bridge. My mother won't believe it.",
	]
	for k in 3:
		guards.append(_soldier("BridgeCrew%d" % k, marker("bridge_crew_%d" % k), k, crew_lines))

## The crowd along the parade route: citizens who cheer and hop while the
## parade passes, and cannot be talked to.
func _spawn_crowd() -> void:
	# The builder leaves out crowd places on ground nobody can reach, so the numbers have gaps.
	var ids: Array = markers.keys().filter(func(id: String) -> bool: return id.begins_with("crowd_"))
	ids.sort()
	for index in ids.size():
		var person := Node2D.new()
		person.name = "Crowd%02d" % index
		person.global_position = marker(ids[index])
		person.z_index = 100 + int(person.global_position.y)
		var sprite := Sprite2D.new()
		sprite.texture = load(ART + "citizen_%d.png" % (index % 8)) as Texture2D
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sprite.centered = false
		sprite.position = Vector2(-sprite.texture.get_width() * 0.5, -sprite.texture.get_height() + 2)
		sprite.flip_h = index % 2 == 1
		person.add_child(sprite)
		person.set_meta("phase", float(index) * 1.7)
		actors_root.add_child(person)
		crowd.append(person)

func _spawn_walkers() -> void:
	for id: String in WALKERS:
		var info: Dictionary = WALKERS[id]
		var walker := PhoenixWalker.new()
		walker.name = "Walker_" + id
		var stops: Array = []
		for stop: String in info["route"]:
			stops.append({"at": marker(stop), "wait": 3.0 + float(stops.size())})
		walker.configure("phoenix:" + id, String(info["name"]), ART + String(info["art"]) + ".png", stops[0]["at"])
		actors_root.add_child(walker)
		walker.start_route(self, stops, 1.0 + float(walkers.size()))
		walker.service_requested.connect(func(_id: String, _title: String) -> void: _tell(String(info["name"]), next_line(id, info["lines"])))
		walkers[id] = walker

func _spawn_keepers() -> void:
	for id: String in KEEPERS:
		var info: Dictionary = KEEPERS[id]
		var keeper := StationStaff.new()
		keeper.name = "Keeper_" + id
		keeper.configure("phoenix:" + id, String(info["name"]), ART + String(info["art"]) + ".png", _walkable(marker(id)))
		actors_root.add_child(keeper)
		keeper.service_requested.connect(func(_id: String, _title: String) -> void: _tell(String(info["name"]), next_line(id, info["lines"])))
		keepers[id] = keeper

## The dinner's people: the guests at their seats, the staff, the dancers in
## the kolo and the musicians on the stage, and the courier (hidden until the
## news comes).
func _spawn_dinner() -> void:
	for id: String in GUESTS:
		var info: Dictionary = GUESTS[id]
		var guest := StationStaff.new()
		guest.name = "Guest_" + id
		guest.configure("phoenix:" + id, String(info["name"]), ART + String(info["art"]) + ".png", marker("seat_" + id))
		actors_root.add_child(guest)
		guest.service_requested.connect(func(_id: String, _title: String) -> void:
			if id == "olgra" and not dinner_on() and olgra_at_palace():
				talk_to_olgra()
			else:
				_tell(String(info["name"]), next_line(id, info["lines"])))
		guests[id] = guest
	for at: String in STAFF:
		var row: Array = STAFF[at]
		var person := StationStaff.new()
		person.name = "Staff_" + at
		person.configure("phoenix:" + at, String(row[0]), ART + String(row[1]) + ".png", marker(at))
		actors_root.add_child(person)
		person.service_requested.connect(func(_id: String, _title: String) -> void:
			if not opto_leaves.talk_palace(String(row[0])):
				_tell(String(row[0]), next_line(at, row[2])))
		staff[at] = person
	for k in 6:
		dancers.append(_figure("Dancer%d" % k, "dancer_woman" if k % 2 == 0 else "dancer_man", marker("dinner_dance")))
	for k in 3:
		var musician := _figure("Musician%d" % k, "musician", marker("musician_%d" % k))
		(musician.get_child(0) as Sprite2D).flip_h = k == 1
		musicians.append(musician)
	_place_dancers()
	courier = StationStaff.new()
	courier.name = "Courier"
	courier.configure("phoenix:courier", "Soldier", ART + "courier.png", marker("banquet_door_at"))
	actors_root.add_child(courier)

## A person who is only a picture: a sprite standing with its feet at `at`.
func _figure(id: String, art: String, at: Vector2) -> Node2D:
	var person := Node2D.new()
	person.name = id
	person.global_position = at
	person.z_index = 100 + int(at.y)
	var sprite := Sprite2D.new()
	sprite.texture = load(ART + art + ".png") as Texture2D
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.centered = false
	sprite.position = Vector2(-sprite.texture.get_width() * 0.5, -sprite.texture.get_height() + 2)
	person.add_child(sprite)
	person.visible = false
	actors_root.add_child(person)
	return person

## The dancers on the ring at the kolo's current angle, a little hop in step.
func _place_dancers() -> void:
	var centre := marker("dinner_dance")
	for k in dancers.size():
		var angle := _kolo_angle + TAU * k / dancers.size()
		var dancer := dancers[k]
		dancer.global_position = centre + Vector2(cos(angle) * KOLO_RADII.x, sin(angle) * KOLO_RADII.y)
		dancer.z_index = 100 + int(dancer.global_position.y)
		var sprite := dancer.get_child(0) as Sprite2D
		sprite.position.y = -sprite.texture.get_height() + 2 - absf(sin(_kolo_angle * 6.0 + k)) * 2.0
		sprite.flip_h = sin(angle) > 0.0

## Donat and Opto at their places at the table: they stay there while the
## player walks round the hall, until the dinner is over.
func _seat_party() -> void:
	for pair: Array in [[party_donat, "seat_donat"], [party_opto, "seat_opto"]]:
		var body := pair[0] as RaidSoldier
		if is_instance_valid(body):
			body.global_position = marker(pair[1])
			body.velocity = Vector2.ZERO
			body.set_order("hold")

## Shows `who` at marker `at`, or hides them when `at` is "".
func _place(who: Node2D, at: String) -> void:
	var on := at != ""
	who.visible = on
	if on:
		who.global_position = marker(at)
		who.z_index = 100 + int(who.global_position.y)
		if not who.is_in_group("interactable"):
			who.add_to_group("interactable")
	elif who.is_in_group("interactable"):
		who.remove_from_group("interactable")

func _show(who: Node2D, on: bool) -> void:
	who.visible = on
	who.set_process(on)
	if on and not who.is_in_group("interactable"):
		who.add_to_group("interactable")
	elif not on and who.is_in_group("interactable"):
		who.remove_from_group("interactable")

## Puts everyone where the story has them.
func _sync_story() -> void:
	var cheering := not has_flag("parade_done")
	for person in crowd:
		person.visible = cheering
	for soldier in honour_guard:
		_show(soldier, cheering)
	for walker: PhoenixWalker in walkers.values():
		_show(walker, has_flag("gregorio_met"))
	balcony_gregorio.visible = false
	if _wave_tween != null:
		_wave_tween.kill()
	if not has_flag("greeted") and not has_flag("arrived"):
		_place(malko, "bridge_malko")
		malko.stop()
	elif not has_flag("arrived"):
		_place(malko, "malko_post")
		malko.stop()
	elif not has_flag("parade_done"):
		_place(malko, "malko_post")
		malko.start(_nearest_parade_index())
	elif not has_flag("gregorio_met"):
		_place(malko, "hall_malko")
		malko.stop()
	else:
		_place(malko, "square_malko")
		malko.stop()
	_place(gregorio, "upper_gregorio" if has_flag("gregorio_met") else "hall_gregorio")
	var dinner := dinner_on()
	for id: String in guests:
		_place(guests[id], "seat_" + id if dinner else "")
	if not dinner and olgra_at_palace():
		_place(guests["olgra"], "hall_olgra")
		if not has_flag("speech_done"):
			guests["olgra"].global_position = _walkable(PhoenixHomecoming.STEPS_PARTY + OLGRA_ON_STEPS)
			guests["olgra"].z_index = 100 + int(guests["olgra"].global_position.y)
	for sprite: Node2D in dancers + musicians:
		sprite.visible = dinner
	_kolo_on = true
	if _courier_tween != null:
		_courier_tween.kill()
	_place(courier, "")
	if dinner:
		_place(gregorio, "seat_gregorio")
		_place(malko, "seat_malko")
		_place(veki, "seat_veki")
	else:
		veki.global_position = marker("veki_post")
		veki.z_index = 100 + int(veki.global_position.y)
	preparation.sync()
	homecoming.sync()
	ghetto.sync()
	opto_leaves.sync()
	confrontation.sync()
	escape.sync()
	storm.sync()
	if council != null:
		council.sync()
	if fleet_home != null:
		fleet_home.sync()
	if aftermath != null:
		aftermath.sync()

## The parade point where Malko picks up the parade on a load: the one
## nearest the player, so a save halfway up the avenue goes on from there.
func _nearest_parade_index() -> int:
	var at := player.global_position
	var best := 0
	for i in PARADE.size():
		if marker(PARADE[i]).distance_to(at) < marker(PARADE[best]).distance_to(at):
			best = i
	return best

func talk_to_veki() -> void:
	if ghetto.talk_veki():
		return
	if homecoming.talk_veki():
		return
	if preparation.talk_veki():
		return
	if dinner_on():
		_tell("Veki", next_line("veki_dinner", [
			"They gave me a fork for every course. I've used one. I'm going to keep using one.",
			"The Lasta's under guard. Their guard. I counted them twice before I came up.",
		]))
		return
	if not has_flag("gregorio_met"):
		_tell("Veki", "I'm staying with the Lasta. Three Breecian mechanics have already asked to look at the engine. Go on, they're waiting for you.")
		return
	_tell("Veki", next_line("veki", [
		"We're not going anywhere until the President says what he wants. I don't like owing favours to people with warships.",
		"Somebody tried to put a red-and-white flag on the Lasta while you were away. I took it down.",
		"The hull's fine. The air in this place is not. Everything tastes of ash.",
	]))

func talk_to_malko() -> void:
	# Once Veki has gone in the Needle, Malko talks about her flight; before
	# that, after Opto's send-off, he is too busy to talk about Opto.
	if ghetto.talk_malko():
		return
	if opto_leaves.talk_malko():
		return
	if homecoming.talk_malko():
		return
	if not has_flag("greeted") and not has_flag("arrived"):
		bridge_scene()
		return
	if not has_flag("arrived"):
		pad_scene()
		return
	if parade_on():
		_tell("Malko", "Stay close! The avenue's long and the people have waited all morning.")
		return
	if not has_flag("gregorio_met"):
		_tell("Malko", "The President is waiting. Don't keep him.")
		return
	if dinner_on():
		_tell("Malko", next_line("malko_dinner", [
			"Your place is at the head table, next to the President. Do you know how many ministers would give a hand for that chair?",
			"Eat! The pig was running about this morning. Well, walking.",
			"Olgra's the only one in the KUD who tells me when I'm wrong. I hate it. Don't tell her.",
		]))
		return
	_tell("Malko", next_line("malko", [
		"Walk where you like. Phoenix is yours. Only the ghetto I'd skip; there's nothing to see there but ash.",
		"The arena's dark this season, but I'll get you seats when it opens. Best fights in six planets.",
		"Julius. Ha! I'd have given a lot to see his face. If he had one, at the end.",
	]))

func talk_to_gregorio() -> void:
	if opto_leaves.talk_gregorio():
		return
	if homecoming.talk_gregorio():
		return
	if preparation.talk_gregorio():
		return
	if dinner_on():
		_tell("Gregorio", "Sit, sit! Your chair is the one beside mine. General won't bite. Probably.")
		return
	if has_flag("kids_asked"):
		_tell("Gregorio", next_line("gregorio_kids", [
			"Think about it. The handover won't wait for us, and neither will the children.",
			"A small ship, a small crew. That is what it needs. Not a warship.",
		]))
		return
	_tell("Gregorio", next_line("gregorio", [
		"Rest. Eat. See the city. When I need you, Malko will find you.",
		"Twenty years. I would like it to end in my lifetime. With your help it might.",
	]))

func talk_to_donat() -> void:
	if aftermath.talk_companion("donat"):
		return
	if council.talk_companion("donat"):
		return
	if storm.talk_donat():
		return
	if parade_on():
		_tell("Donat", next_line("donat_parade", [
			"Smile and wave. I've done this before. It never ends well.",
			"A parade for us. Somebody wants something.",
		]))
		return
	if dinner_on():
		_tell("Donat", next_line("donat_dinner", [
			"I'm not hungry.",
			"Watch the ministers. Every time he laughs, they laugh a second later.",
		]))
		return
	if has_flag("kids_asked"):
		_tell("Donat", next_line("donat_kids", [
			"I said no. I meant it. Ask me again and I'll say it slower.",
			"If those kids need saving, ask yourself who put them where they needed saving.",
		]))
		return
	_tell("Donat", next_line("donat", [
		"I said I'd come as far as Breecia. Well, here we are.",
		"He would have liked the bridges. He'd have hated everything else.",
		"Everyone here salutes. Even the kids. Have you noticed?",
	]))

func talk_to_opto() -> void:
	if aftermath.talk_companion("opto"):
		return
	if council.talk_companion("opto"):
		return
	if storm.talk_opto():
		return
	if homecoming.talk_opto():
		return
	if parade_on():
		_tell("Opto", next_line("opto_parade", [
			"Nobody in Skamp ever cheered for me. Except Dad, once, when I caught a big one.",
			"Should I wave? I'm waving. Is this right?",
		]))
		return
	if dinner_on():
		_tell("Opto", next_line("opto_dinner", [
			"There's a dog with medals. Nobody told me there'd be a dog with medals.",
			"Do you think the dancers get to eat after?",
		]))
		return
	if has_flag("kids_asked"):
		_tell("Opto", next_line("opto_kids", [
			"They're kids. Somebody has to go. Why not us?",
			"Donat will come round. Won't he?",
		]))
		return
	_tell("Opto", next_line("opto", [
		"Kids with powers, like me. Taken from their families. I keep thinking about it.",
		"The whole planet is on fire, and they built a city on it anyway.",
		"Davor would have known what to say to the President. I just stood there.",
	]))

# ---------- the story ----------

## In orbit the party crosses from the Lasta to the warship's bridge, and
## Malko greets them there. The warship takes the Lasta in tow and lands at the
## spaceport; then Malko goes ahead to the pad.
func bridge_scene() -> void:
	var ui := _ui()
	if ui != null and ui.scene_playing():
		return
	_look_back()
	_sync_story()
	move_player(marker("bridge_party"))
	screen_flash(Color.BLACK, 0.8, 0.2)
	_scene(_lines([
		["", "The warship comes alongside the Lasta and runs a boarding tube across. Veki stays with her ship. You, Donat and Opto cross over, with Breecian soldiers in front and behind."],
		["", "The warship's bridge: rows of consoles, sailors in red and white, and a window full of the red planet below."],
		["", "At the window stands a big man in a red-and-white kilt, with a feathered bonnet and a broadsword on his back. He turns round and opens his arms."],
		["Malko", "There they are! The ones who brought down Julius! Welcome aboard, my friends. Welcome to Breecia!"],
		["Malko", "Malko. I serve President Gregorio. Forgive the guns. Out here we stop every ship; the Republic sends its spies in all sorts of them."],
		["Donat", "You stopped us with a warship to say hello."],
		["Malko", "(He laughs.) I came up to say it myself! We heard the stories all the way out here: the Parrots, the Kiwis, Ambar. All of it."],
		["Opto", "Everyone knows? About us?"],
		["Malko", "Everyone in Breecia, lad. And there's no better news than a dead Julius. The President wants to thank you himself."],
		["", "The warship takes the Lasta in tow and goes down through the ash clouds. Below, a city of red stone and black obsidian spreads over the foot of a volcano, with lava running through it in channels."],
		["Malko", "Phoenix! The capital. We'll set down side by side, and your Lasta will be under guard the whole time."],
		["", "The two ships land at the spaceport. Through the window you can see an honour guard forming up in two rows on the pad."],
		["Malko", "The city wants to see you first. Down the ladder, through the hold and out the ramp. I'll be waiting for you on the pad!"],
	]), func() -> void:
		set_flag("greeted")
		_sync_story()
		GameState.notify("Go down the ladder and out through the hold to the pad."))

## Out of the warship's hold, on the pad: the honour guard, and Malko starts the parade.
func pad_scene() -> void:
	var ui := _ui()
	if ui != null and ui.scene_playing():
		return
	_scene(_lines([
		["", "At the foot of the ramp the honour guard stands to attention, and somewhere a band starts up. The air smells of sulphur, and the ash falls like snow."],
		["Malko", "There you are! Now, stay close to me. It's a long way up the avenue, and the whole city has turned out."],
		["Opto", "A parade? For us?"],
		["Malko", "For you!"],
	]), func() -> void:
		set_flag("arrived")
		_sync_story()
		malko.start(0)
		GameState.notify("Follow Malko up the Grand Avenue."))

func _on_malko_arrived(index: int) -> void:
	if PARADE_LINES.has(index) and not _lines_played.has(index):
		_lines_played[index] = true
		_scene(_lines(PARADE_LINES[index]))
	if index == PARADE.size() - 1:
		square_scene()

## On the palace square, Gregorio waves from the balcony and Malko takes the party inside.
func square_scene() -> void:
	set_flag("parade_done")
	malko.stop()
	balcony_gregorio.visible = true
	_wave()
	# The camera looks up from the square to the balcony.
	if _camera != null:
		if _look_tween != null:
			_look_tween.kill()
		_look_tween = create_tween()
		_look_tween.tween_property(_camera, "offset", BALCONY_LOOK, LOOK_SECONDS).set_trans(Tween.TRANS_SINE)
	_scene(_lines([
		["", "On the palace square the crowd goes quiet. A man in a hussar's red coat, a white plume on his fur cap, steps out onto the palace balcony."],
		["", "He raises a hand, and the whole square roars."],
		["Malko", "President Gregorio, the Flame of Breecia. He doesn't come out for many. Come, he'll see you inside."],
	]), func() -> void:
		meeting_scene())

## Gregorio waves from the balcony: the sprite turns from side to side.
func _wave() -> void:
	if _wave_tween != null:
		_wave_tween.kill()
	_wave_tween = balcony_gregorio.create_tween().set_loops(6)
	_wave_tween.tween_callback(func() -> void: balcony_gregorio.flip_h = not balcony_gregorio.flip_h)
	_wave_tween.tween_interval(0.35)

## In the great hall Gregorio thanks the party, offers his condolences for
## Davor, tells how Breecia was founded, tells his side of the war and of the
## KinderYouth, and says he will ask a favour later.
func meeting_scene() -> void:
	var ui := _ui()
	if ui != null and ui.scene_playing():
		return
	_look_back()
	_sync_story()
	move_player(marker("hall_party"))
	screen_flash(Color.BLACK, 0.8, 0.2)
	_scene(_lines([
		["", "The great hall is red stone and black obsidian, lit by braziers. At the far end, on the steps of an obsidian throne, Gregorio waits. He comes down to meet you."],
		["Gregorio", "So you are the ones. Sit, if you like. No? Then I'll say it standing. Thank you."],
		["Gregorio", "Julius took a great deal from Breecia. You took Julius from the world. You are welcome here, all of you, for as long as you want to stay."],
		["Donat", "That's generous, for a man who doesn't know us."],
		["Gregorio", "I know what you did. That's enough to be going on with."],
		["Gregorio", "(His voice drops.) And I know what it cost you. Davor. I'm sorry."],
		["Gregorio", "I knew him, a long time ago, before the Fall. He was a great man. There were not many like him in the Order, and now there is one fewer in the world."],
		["Donat", "(He says nothing. He looks at the floor.)"],
		["Gregorio", "You should understand where you are. When the Old Republic fell, the Order of Admins fell apart with it. Most of them went off to build their New Republic on the ruins."],
		["Gregorio", "Five of us did not. We were Breecians before we were Admins. So we left the Order and came home, to our own people, our own language, our own songs."],
		["Gregorio", "Here we founded the Independent State of Breecia. A state for Breecians, answering to no one in a far-off capital."],
		["Gregorio", "The Republic has never forgiven us for it. For twenty years they have been trying to destroy us. Twenty years of war, on six planets."],
		["Gregorio", "We were five then. We are four now. The Republic killed the fifth in the first year of the war, and we buried him here, in Breecian ground."],
		["Gregorio", "We are not the bigger side. So we paid for help. Julius had hackers, and we paid him a fortune to send them to the front."],
		["Gregorio", "He took the money. Then he took our KinderYouth: children with hacker powers, the ones we gather and look after. He took them, and he asked a ransom for each."],
		["Opto", "Children? With powers?"],
		["Gregorio", "(He looks at Opto for a moment longer than at the others.) Like you, I'd say. Yes."],
		["Gregorio", "Julius is gone now. But the children are not home. Some of them, I fear, are still in the hands of what is left of his people."],
		["Gregorio", "I won't ask you for anything tonight. Rest. Eat. See Phoenix. When the time comes, I'll have a favour to ask, and I hope you will hear me out."],
		["Malko", "Rooms are ready for you in the palace, and the Lasta is under guard. No one will touch her."],
		["Donat", "(Under his breath.) That's what worries me."],
		["Malko", "And tonight you dine with the President and the KUD! The banquet hall is through the east door, past the portraits. Come when you're ready."],
	]), func() -> void:
		set_flag("gregorio_met")
		_sync_story()
		GameState.notify("Dinner is in the banquet hall: through the great hall's east door, by the braziers."))

# ---------- the dinner ----------

## Into the banquet hall for the first time: Gregorio waves the party to the
## head table, and Donat and Opto sit down. The player walks round and sits at
## their own place to start the dinner (dinner_scene).
func welcome_scene() -> void:
	var ui := _ui()
	if ui != null and ui.scene_playing():
		return
	_seat_party()
	_scene(_lines([
		["", "The banquet hall glows with candles. A long table in the shape of a U is set with roast pig, bread and wine, and on the checked floor in the middle six dancers turn in a ring while the band plays in the corner."],
		["", "At the head of the table sits Gregorio. Beside him, on a chair of his own, sits a big brown dog with a row of medals on a red ribbon."],
		["Gregorio", "There they are! Sit, sit. Your places are up here with me. This is General. He outranks most of my ministers, so be polite."],
		["", "Donat and Opto take their places. Your chair is the empty one between Opto and the President."],
	]), func() -> void: GameState.notify("Talk to the guests, or sit at your place at the head table to start the dinner."))

## The dinner: the toast, the KUD, Olgra; then the courier walks in across
## the dance floor with the news from Rock 77 (_courier_in, news_scene).
func dinner_scene() -> void:
	var ui := _ui()
	if ui != null and ui.scene_playing():
		return
	_seat_party()
	player.global_position = marker("seat_mc")
	player.velocity = Vector2.ZERO
	_scene(_lines([
		["", "You sit down. The band starts a faster tune, and the dancers join hands and stamp round the ring, faster and faster."],
		["Gregorio", "(He stands and raises his glass.) Friends! Ministers! KUD! To the ones who brought down Julius!"],
		["", "The whole table stands and drinks. The ministers drink a moment after the President, and sit down a moment after him."],
		["Gregorio", "And to Davor, who is not here to drink with us."],
		["Donat", "(He raises his glass, and does not drink.)"],
		["Gregorio", "You have met my KUD: the ones who hold Breecia together while I make the speeches. Malko you know. Štipki, Bojko: Admins, like me, from the old Order."],
		["Gregorio", "And Olgra. Olgra is not an Admin. She came to us as a child, through the KinderYouth, and today she is the best of us. Show them, Olgra."],
		["Olgra", "(She does not move.) Not at dinner, Mr President."],
		["Gregorio", "(He laughs, a little too loudly.) You see? She doesn't even obey me! That is what the KinderYouth makes: people who think for themselves."],
		["Opto", "(Quietly, to Olgra.) Were there others? From the KinderYouth, like you?"],
		["Olgra", "Many. (She looks down at her plate.) Some of them are with the Sokoli now."],
		["Gregorio", "Which is the favour I will ask of you. But not tonight. Tonight, eat! General, sit."],
		["", "General is already sitting. He gets a biscuit anyway."],
	]), _courier_in)

## The courier comes in at the hall door and walks straight across the dance
## floor to Gregorio; the dancers stop, and the news scene plays.
func _courier_in() -> void:
	_kolo_on = false
	_place(courier, "banquet_door_at")
	if _courier_tween != null:
		_courier_tween.kill()
	_courier_tween = create_tween()
	_courier_tween.tween_method(func(at: Vector2) -> void:
		courier.global_position = at
		courier.z_index = 100 + int(at.y), marker("banquet_door_at"), marker("dinner_soldier_stop"), COURIER_SECONDS)
	_courier_tween.tween_callback(news_scene)

## The news: the Sokoli are on Rock 77 and ask for a transfer of the children
## for money. Gregorio asks the Lastans to come with him, and they fly.
func news_scene() -> void:
	_scene(_lines([
		["", "The door at the far end opens. A soldier in a red coat and a black shako comes in and walks straight across the dance floor. The dancers stop. The music stops."],
		["", "He bends to Gregorio's ear and whispers. Gregorio's smile stays exactly where it was."],
		["Gregorio", "Thank you, Lieutenant. (To the table.) Forgive me. News, of a kind."],
		["Gregorio", "The Sokoli have landed on Rock 77, a dead rock a few hours from here. They are asking for a transfer: our children, for money."],
		["Treasury minister", "How much money, Mr President?"],
		["Gregorio", "Enough to make you cry, Minister."],
		["", "Nobody laughs. Then all the ministers laugh at once."],
		["Donat", "You're going to meet them."],
		["Gregorio", "I am. And I would like you to come with me, all of you. You have fought the Sokoli. They know your faces, and they will think twice with you beside me."],
		["Opto", "We're coming. Right? We're coming."],
		["Donat", "(A long look at Gregorio.) We'll come. To watch."],
		["Gregorio", "That's all I ask. Malko, the warship. Olgra, Štipki, Bojko, with me. Ministers, finish the pig."],
		["", "The KUD rises as one. Within the hour the warship lifts off from Phoenix, with the Lasta flying beside it."],
	]), func() -> void:
		set_flag("dinner_done")
		_sync_story()
		story_travel_requested.emit("rock77"))

## Back from Rock 77, where the Republic outbid him: late at night in his
## study Gregorio asks the party to find where the Sokoli hand the children
## over to the Republic, stop the handover and bring the children home. Opto
## says yes at once; Donat says no and walks out.
func study_scene() -> void:
	var ui := _ui()
	if ui != null and ui.scene_playing():
		return
	_look_back()
	_sync_story()
	move_player(_walkable(marker("upper_gregorio") + Vector2(0, 40)))
	screen_flash(Color.BLACK, 0.8, 0.2)
	_scene(_lines([
		["", "Back in Phoenix, late at night. Malko brings you, Donat and Opto up to the President's study. Gregorio is alone at his desk, the wings and the armour off, in his shirt."],
		["Gregorio", "You saw the rock. You saw what she can do."],
		["Gregorio", "The Republic outbid me. A million a head; Breecia cannot pay that. And if I could, I would not pay it to the Sokoli. Pay once for a child, and people learn that children can be sold."],
		["Gregorio", "So there will be a handover: the Sokoli bring the children, the Republic brings the rest of the gold. The Sokoli choose the place. If they see a Breecian warship anywhere near it, both of them will turn round, and we will never find the children again."],
		["Gregorio", "But you. A small ship, a small crew. Find out where the handover is. Stop it, and bring them home."],
		["Opto", "Yes. Of course, yes. They're kids."],
		["Donat", "No."],
		["Gregorio", "No?"],
		["Donat", "I came as far as Breecia. I watched your parade, your ministers laughing on cue, and you standing still on that rock with a spear at your throat. I'm not doing your work for you."],
		["Gregorio", "(Calmly.) It isn't my work. It's the children's lives."],
		["Donat", "Then send your KUD. (He turns to you.) I'm not going. You do what you want."],
		["", "Donat goes out to wait by the Lasta. The door closes quietly behind him."],
		["Gregorio", "Think about it, both of you. The handover won't wait for us, and neither will the children."],
	]), func() -> void:
		set_flag("kids_asked")
		_sync_story()
		GameState.notify("Gregorio asked you to stop the handover of the children to the Republic. Donat said no."))

## The camera back on the body the player is in, after the look up at the balcony.
func talk_to_olgra() -> void:
	if council.talk_companion("olgra"):
		return
	if storm.talk_olgra():
		return
	if escape.talk_olgra():
		return
	if opto_leaves.talk_olgra():
		return
	if homecoming.talk_olgra():
		return
	if olgra_at_palace():
		_tell("Olgra", next_line("olgra_palace", [
			"I'm back at my post. The palace has ears, and mine are the best of them.",
			"(She listens to something in the walls for a moment.) If you need me, I'm here in the hall.",
		]))
		return
	_tell("Olgra", "Spoken words, not thoughts. Get us close enough, and I'll listen. I'll fight beside you too.")

## The camera eases to `offset` from the player, as on the palace square.
func _look_to(offset: Vector2) -> void:
	if _camera == null:
		return
	if _look_tween != null:
		_look_tween.kill()
	_look_tween = create_tween()
	_look_tween.tween_property(_camera, "offset", offset, LOOK_SECONDS).set_trans(Tween.TRANS_SINE)

func _look_back() -> void:
	if _look_tween != null:
		_look_tween.kill()
	if _camera != null:
		_camera.offset = Vector2.ZERO

# ---------- the party ----------

## Party membership follows the saved story flags. Donat leaves at the
## farewell; Olgra joins after the briefing. Earlier saves retain Donat.
func _sync_party() -> void:
	if player == null:
		return
	if party == null:
		party = TravelParty.new(self)
		add_child(party)
		party_opto = OptoFighter.create(self, _walkable(player.global_position + Vector2(18, 14)), 1)
		actors_root.add_child(party_opto)
		party_opto._refresh_health_bar()
		party_opto.set_talk(talk_to_opto)
		party_opto.add_to_group("opto")
		party_opto.return_point = player.respawn_position
		party.add_companion(party_opto)
	# For the storm on the school Donat and Olgra fight beside the MC again,
	# and Opto comes back to the party once he is found (PhoenixStorm).
	var storming := storm.with_party()
	if (not has_flag("donat_left") or storming) and not is_instance_valid(party_donat):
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
		# Donat is first before the farewell, followed by Opto.
		party.companions.erase(party_donat)
		party.companions.push_front(party_donat)
		for i in party.companions.size():
			party.companions[i].slot = i
	# Opto goes to the KinderYouth school at the send-off (PhoenixOptoLeaves).
	if has_flag("opto_left") and not storm.opto_back() and is_instance_valid(party_opto):
		drop_opto()
	if storm.opto_back() and not is_instance_valid(party_opto):
		party_opto = OptoFighter.create(self, _walkable(player.global_position + Vector2(18, 14)), party.companions.size())
		actors_root.add_child(party_opto)
		party_opto._refresh_health_bar()
		party_opto.set_talk(talk_to_opto)
		party_opto.add_to_group("opto")
		party_opto.return_point = player.respawn_position
		party.add_companion(party_opto)
	if has_flag("donat_left") and not storming and is_instance_valid(party_donat):
		party.remove_companion(party_donat)
		party_donat.remove_from_group("donat")
		party_donat.remove_from_group("party_target")
		party_donat.queue_free()
		party_donat = null
	# Olgra follows the MC from the briefing until the children are home from Krpa;
	# after that she is back at the palace (olgra_at_palace). She fights beside
	# the Lastans again from the storm, until the flagship is taken: then she is
	# the President at the palace for good (PhoenixAftermath has her there).
	var president := has_flag(FlagshipWorld.DONE_FLAG)
	if ((not has_flag("mission_briefed") or olgra_at_palace()) and not storming or president) and is_instance_valid(party_olgra):
		drop_olgra()
	if ((has_flag("mission_briefed") and not olgra_at_palace()) or storming) and not president and not is_instance_valid(party_olgra):
		party_olgra = OlgraFighter.create(self, _walkable(player.global_position + Vector2(18, 14)))
		actors_root.add_child(party_olgra)
		party_olgra.set_talk(talk_to_olgra)
		party.add_companion(party_olgra)
		GameState.apply_companion_health("olgra", party_olgra)
	party.select(0)
	for companion: RaidSoldier in party.companions:
		if companion != party_olgra:
			companion.revive(companion.max_health)
		companion.global_position = _walkable(player.global_position + RaidSoldier.FOLLOW_SLOTS[companion.slot])
		companion.set_order("follow")
	party.player_order = "follow"

## True once the KUD is home from Krpa: Olgra has left the party and is in the
## palace, on the steps for the speech and in the great hall after it.
func olgra_at_palace() -> bool:
	return has_flag("kids_home")

func drop_olgra() -> void:
	if not is_instance_valid(party_olgra):
		return
	party.remove_companion(party_olgra)
	party_olgra.remove_from_group("olgra")
	party_olgra.remove_from_group("party_target")
	party_olgra.queue_free()
	party_olgra = null

## Opto leaves the party for good.
func drop_opto() -> void:
	if not is_instance_valid(party_opto):
		return
	party.remove_companion(party_opto)
	party_opto.remove_from_group("opto")
	party_opto.remove_from_group("party_target")
	party_opto.queue_free()
	party_opto = null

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
	if party != null and player != null and not player.ui_is_open() and not get_tree().paused:
		if party.handle_input(event):
			get_viewport().set_input_as_handled()
			var ui := _ui()
			if ui != null:
				ui.refresh_location()
			return
	super._unhandled_input(event)

## HeavyLance rings slow the party (Bojko's Heavy Lance).
func movement_factor(at: Vector2, mover: Node = null) -> float:
	return HeavyLance.factor(get_tree(), at, mover)

## True while a defeat must not load the last save (the KUD fight).
func fight_blocks_reload() -> bool:
	return confrontation != null and confrontation.blocks_reload()

func drive_player_body(body: Player, delta: float) -> bool:
	if fight_ai != null and confrontation.fighting():
		fight_ai.step(body, self, delta)
		return true
	return party != null and party.drive_player_body(body, delta)

func _process(delta: float) -> void:
	_hop_time += delta
	if _kolo_on and not dancers.is_empty() and dancers[0].visible:
		_kolo_angle += delta * KOLO_SPEED
		_place_dancers()
	if not has_flag("parade_done"):
		for person in crowd:
			var sprite := person.get_child(0) as Sprite2D
			var phase := float(person.get_meta("phase"))
			sprite.position.y = -sprite.texture.get_height() + 2 - absf(sin(_hop_time * HOP_SPEED + phase)) * HOP_HEIGHT

## When the body the player is in changes areas, the camera limits and the
## title follow.
func _physics_process(_delta: float) -> void:
	if _camera != null and player != null:
		var id := area()
		if id != _camera_area:
			_camera_area = id
			refresh_camera()
			var ui := _ui()
			if ui != null:
				ui.refresh_location()

## Malko on the parade: he walks from parade point to parade point, waits
## while the player is more than PARADE_LEAD behind, and stands still while a
## scene or a menu is open. `arrived` gives the index of each point he reaches.
class ParadeGuide extends StationStaff:
	signal arrived(index: int)
	var world: PhoenixWorld
	var index := -1
	var walking := false
	var _path := PackedVector2Array()
	var _path_index := 0

	func start(from_index: int) -> void:
		index = from_index
		walking = true
		global_position = world.marker(PhoenixWorld.PARADE[index])
		z_index = 100 + int(global_position.y)
		_path = PackedVector2Array()

	func stop() -> void:
		walking = false
		_path = PackedVector2Array()

	func _process(delta: float) -> void:
		if not walking or world == null:
			return
		var ui := get_tree().get_first_node_in_group("game_ui") as GameUI
		if ui != null and (ui.scene_playing() or ui.modal_overlay.visible):
			return
		step(delta)

	func step(delta: float) -> void:
		if index >= PhoenixWorld.PARADE.size() - 1:
			return
		if world.controlled_actor().global_position.distance_to(global_position) > PhoenixWorld.PARADE_LEAD:
			return
		var goal := world.marker(PhoenixWorld.PARADE[index + 1])
		if _path.is_empty():
			var loader := world.tiled_loader
			_path = loader.get_walk_path(loader.nearest_walkable_position(global_position), loader.nearest_walkable_position(goal))
			_path.append(goal)
			_path_index = 0
		var budget := PhoenixWorld.MALKO_SPEED * delta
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
		z_index = 100 + int(global_position.y)
		if _path_index >= _path.size():
			global_position = goal
			index += 1
			_path = PackedVector2Array()
			arrived.emit(index)

## A citizen on a round: they walk from stop to stop and wait at each for a
## while, and stand still while a scene or a menu is open.
class PhoenixWalker extends StationStaff:
	const WALK_SPEED := 30.0
	var world: PhoenixWorld
	## Each stop is {"at": Vector2 in map pixels, "wait": seconds}.
	var route: Array = []
	var stop_index := 0
	var wait_left := 0.0
	var _path := PackedVector2Array()
	var _path_index := 0
	var _path_goal := Vector2.INF

	func start_route(owner_world: PhoenixWorld, stops: Array, first_wait: float) -> void:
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
