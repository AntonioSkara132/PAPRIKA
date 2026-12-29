class_name CruiserEscape
extends Node

## The escape from Greblo's cruiser, after BugBeard's ship hits it (CruiserBrig.DONE_FLAG). A
## child of DijkhavenWorld (`escape`). The brig is the map's "brig" area; the rest of the ship is
## "deck" (tools/create_cruiser_deck.py, concept: tools/create_cruiser_escape_concept.py).
##
## Opto opens the cell and leads the escape. MC and Donat need Greblo's cuff keys.
## 4. The bunks: a locust fight (BUNKS_FLAG).
## 5. The catwalk over the great hall (HALL_FLAG): BugBeard, Hank, Žeravica and Raja against
##    Sevina, Miško and three of her Admins (HallBrawl). The Lastans only watch. Hank lets slip
##    that Sevina told them where the Lastans were. BugBeard sends Raja after Donat. The fight
##    in the hall goes on; who wins it is not shown.
## 6. The sick bay: Veki, unconscious. Opto lifts her onto Donat's shoulder (VEKI_FLAG); until
##    then the sick bay's back door is shut.
## 7. The forward passage: a locust fight (FORWARD_FLAG).
## 8. The galley: Raja turns into a tiger man and fights (RajaTiger). At half his health
##    Žeravica's fire reaches the stores and the sprinklers come on; he runs (RAJA_FLAG). Until
##    then the hangar door is shut.
## 9. The hangar: Greblo waits by the escort with the keys (a Krizman). When he withdraws, the
##    key ring stays behind (GREBLO_FLAG): the cuffs come off and Donat has his sword again. If
##    Opto joined Sevina he stays behind here (OPTO_LEFT_FLAG).
## 10. Boarding the escort (ESCAPED_FLAG); EscortFlight has the flight.

const HAMMER_FLAG := "cruiser_hammer"
const PLATFORM_FLAG := "cruiser_platform"
const CAGE_FLAG := "cruiser_cage"
const HAND_FLAG := "cruiser_hand"
const GAP := Rect2(1144, 144, 72, 78)
const GEAR_FLAG := "cruiser_gear_back"
const CELL_FLAG := "cruiser_cell_open"
const DECK_FLAG := "cruiser_on_deck"
const BUNKS_FLAG := "cruiser_bunks_locusts"
const HALL_FLAG := "cruiser_hall_watched"
const VEKI_FLAG := "cruiser_veki_carried"
const FORWARD_FLAG := "cruiser_forward_locusts"
const RAJA_FLAG := "cruiser_raja_soaked"
const GREBLO_FLAG := "cruiser_greblo_beaten"
const OPTO_LEFT_FLAG := "cruiser_opto_stayed"
const ESCAPED_FLAG := "cruiser_escaped"
const FIGHT := "cruiser_"

const ART := "res://assets/art/bugbeard/%s.png"
const ADMIN_ART := "res://assets/art/flagship/admins/%s.png"
const MISKO_ART := "res://assets/art/republic/clerk_admin.png"
const KRIZMANI_ART := "res://assets/art/krizmani/%s.png"

## Rooms of the deck in the area's own pixels (create_cruiser_deck.ROOMS); a room's step starts
## when the party's leader walks into it.
const ROOMS := {
	"bunks": Rect2(608, 112, 164, 124),
	"sickbay": Rect2(1328, 112, 272, 200),
	"forward": Rect2(1328, 332, 622, 52),
	"galley": Rect2(1328, 404, 304, 200),
	"hangar": Rect2(1664, 392, 376, 432),
}
## The catwalk: crossing x WATCH_X on it starts the hall scene.
const CATWALK := Rect2(808, 144, 488, 78)
const WATCH_X := 960.0
## Doors that stay shut until a step is done (create_cruiser_deck.DOORS), widened into the walls.
const SICK_BACK_DOOR := Rect2(1430, 306, 64, 32)
const HANGAR_DOOR := Rect2(1626, 462, 44, 60)
## Where the swarm crawls: the deck's rooms (and the brig's corridor, after the hit).
const SWARM_ROOMS := [Rect2(608, 260, 164, 160), Rect2(608, 460, 164, 364), Rect2(20, 500, 280, 308), Rect2(324, 500, 248, 140),
	Rect2(324, 664, 248, 160), Rect2(1328, 332, 622, 52), Rect2(1328, 628, 304, 208), Rect2(1628, 128, 188, 184), Rect2(608, 112, 164, 124)]
const BRIG_SWARM := [Rect2(20, 196, 520, 70)]
const VEKI_BED := Vector2(1528, 158)
## The deck's rooms for RoomShade, as tools/create_cruiser_deck.py draws them (the brig drawn on
## the deck is never walked, so it stays dark). The hall reaches up to BugBeard's ship.
const VIEW_ROOMS := {
	"bunks": Rect2(608, 112, 164, 124),
	"passage": Rect2(608, 260, 164, 160),
	"lower": Rect2(608, 460, 164, 364),
	"wardroom": Rect2(20, 500, 280, 308),
	"laundry": Rect2(324, 500, 248, 140),
	"pumps": Rect2(324, 664, 248, 160),
	"hall": Rect2(808, 0, 488, 824),
	"sickbay": Rect2(1328, 112, 272, 200),
	"chart": Rect2(1628, 128, 188, 184),
	"forward": Rect2(1328, 332, 622, 52),
	"galley": Rect2(1328, 404, 304, 200),
	"stores": Rect2(1328, 628, 304, 208),
	"hangar": Rect2(1664, 392, 376, 432),
	"bridge": Rect2(1868, 128, 128, 184),
}
## The gaps in the bulkheads between them (the deck tool's DOORS and the hall's east door).
const VIEW_DOORS := [Rect2(668, 236, 44, 24), Rect2(668, 420, 44, 40), Rect2(572, 556, 36, 40), Rect2(572, 736, 36, 40),
	Rect2(300, 556, 24, 40), Rect2(300, 716, 24, 40), Rect2(772, 168, 36, 40), Rect2(1296, 168, 32, 40),
	Rect2(1440, 312, 44, 20), Rect2(1440, 384, 44, 20), Rect2(1700, 312, 44, 20), Rect2(1460, 604, 44, 24),
	Rect2(1632, 470, 32, 44), Rect2(1884, 312, 48, 20), Rect2(1296, 744, 32, 40)]

## The rain of the sprinklers: the galley and the stores.
const SPRINKLED := Rect2(1328, 404, 304, 432)

const BREAK_START := [
	["", "The cruiser shudders. Through the porthole you can see the bow of BugBeard's ship buried in the hull."],
	["You", "I tried glitching out. The cuffs stopped me."],
]
const OPTO_MEETS := [
	["", "Footsteps in the corridor. Opto runs up to the bars, still in his Republic coat."],
	["Donat", "Kid. You said yes to her."],
	["Opto", "I did. I didn't say I'd leave you here to drown in locusts."],
]
const KEY_IDEA := [
	["Donat", "Well, unless one of you can make a key, we're staying here."],
	["Opto", "Say that again."],
	["Donat", "We're staying here."],
	["Opto", "The other bit. I keep trying to make a whole shield. What if I make one small enough to fit inside the lock?"],
]
const BREAK_DONE := [
	["", "A sliver of light curls inside Opto's cuff. Each pin leaves a notch in it. Opto turns his wrist. Click."],
	["Opto", "Now the door. Same pins, only bigger."],
]
const OPEN_LINES := [
	["", "The cell door swings open. Opto tries the key on Donat's cuffs. It snaps."],
	["Opto", "Yours have a second lock behind the first. I can't reach it. Yours too, Captain."],
	["Donat", "Greblo keeps the little keys on his belt. Until we find him, you're in front."],
]
const LOCKER_LINES := [
	["", "Opto finds the weapons and armour in the guards' locker. He helps you buckle your armour over the chain and slings the weapons over his shoulder."],
	["You", "You lead, Opto. We'll follow your orders."],
]
const DESK_DONE := [["", "The log book. The last line, in a hurry: \"22:40. Prisoners quiet.\""]]
const DOOR_GEAR := [["Donat", "My sword's still in that locker. So's the Captain's armour."]]
const DECK_LINES := [
	["", "Outside the brig the corridor is full of smoke and noise. Locusts crawl on the ceiling, hundreds of them, and drop onto anything that moves."],
	["Donat", "BugBeard's pets. Where he goes, they go first."],
]
const DECK_PLAN := [
	["Opto", "Veki first. Then a ship."],
	["Donat", "A cruiser carries escorts, in a hangar at the front. Through the bunks and over the hall is the quickest way. If she's on the way, all the better."],
]
const BUNKS_LINES := [
	["", "The blankets rise. A swarm of locusts spills out from every bunk."],
	["Donat", "What's that in your hand?"],
	["Opto", "A very large argument."],
	["", "Shield Hammer: press F to take it out, SPACE to swing it, and F again to put it away. It takes up 50 of your 100 shield material while you hold it."],
]
const BUNKS_WON := [["Donat", "I'd clap, but."]]
const HALL_LINES := [
	["", "The catwalk runs above the cruiser's great hall. The hull over it is torn open, and the green bow of BugBeard's ship sticks in through the hole. Below, on the hall floor, people are fighting."],
	["", "BugBeard himself, with locusts pouring off him like smoke. Hank with his cigarette, Žeravica laughing, with fire in both hands, and Raja, crouching low."],
	["", "Against them: Sevina, her sword out, and Miško, and three of her Admins: the Samurai, the Shieldmaiden and the Warden."],
	["Hank", "(He blows a ring of smoke the size of a door.) Damn hackers everywhere! Can't board a ship any more without some hacker in your face!"],
	["Žeravica", "Burn, burn, burn! Oh, look, they've got curtains!"],
	["Sevina", "BugBeard! This wasn't the deal!"],
	["Hank", "Lady, you said the Lastans were in your brig. You didn't say the brig came with a navy!"],
	["Donat", "(Very quietly.) She told them where we were."],
	["BugBeard", "Where is he? WHERE'S MY DONAT? Raja! Find him. Bring him to me with all his fingers on."],
	["Raja", "(He lifts his nose and sniffs.) Up there. He smells of fear and beer."],
	["", "Raja leaves the fight on all fours, out through the hall's east door."],
	["Donat", "Move. Now. The sick bay's at the end of the catwalk."],
	["", "A blast tears the next section of grating loose. It crashes into the hall below."],
	["Opto", "Wait. If a shield can take a hit, it can take our weight. Let me lay one across."],
]
const SICK_LINES := [
	["", "The sick bay. Three beds, two of them empty. In the third lies Veki, with a bandage round her head and a drip in her arm."],
	["Donat", "Veki. Veki!"],
	["", "She doesn't wake up. But she's breathing."],
]
const LIFT_LINES := [
	["Donat", "Give her to me. Cuffs or no cuffs, I can carry her."],
	["", "Opto takes the drip out and lifts her onto Donat's shoulder."],
	["Veki", "(Without opening her eyes.) ...forty pieces... thirty-nine..."],
	["Donat", "She's counting engine parts. She's fine."],
]
const SICK_DOOR := [["Donat", "Not without Veki."]]
const FORWARD_LINES := [["", "The forward passage is a river of locusts, and the river turns towards you."]]
const FORWARD_WON := [["Donat", "The galley's next, then the hangar. Mind the floor, it's greasy."]]
const RAJA_LINES := [
	["", "The galley. Pots on the floor, and at the duck rack, with his back to you, Raja, eating a cold roast duck with both hands."],
	["Raja", "(Without turning round.) Republic ducks. Dry. No respect for the duck."],
	["Raja", "(He turns round. Grease on his chin, and his eyes have gone yellow.) Donat. The captain wants you with all your fingers. He didn't say anything about the rest of you."],
	["Opto", "He's not going anywhere with you."],
	["Raja", "Good. I hoped you'd say that."],
	["", "Raja's back cracks. He grows, and stripes come up on his skin, and his hands are claws. He always said he was a tiger. Now he looks like one."],
	["Raja", "RRRAAAH!"],
	["Opto", "Donat, get Veki back. I'm putting bars around him."],
	["", "Shield Cage: hold B to aim and release to trap anyone inside the circle. It takes up 50 material while it stands. Raja can break out."],
]
const SPRINKLER_LINES := [
	["", "Smoke rolls in under the stores door: Žeravica's fire has come down the passage from the hall. A bell rings, and the ceiling opens."],
	["", "Water. Cold water, out of every sprinkler at once."],
	["Raja", "NO! No, no, no, no! WET! I'm WET!"],
	["Raja", "(He runs for the stores on all fours, shaking each paw.) This isn't over! When I'm dry, this isn't over!"],
	["Donat", "Tigers hate water. Who knew."],
	["", "Click. The galley lights go out. Under the hiss of the sprinklers, you hear the hangar door slide open."],
	["Donat", "Wait. Something's wrong."],
	["You", "The fire knocked out the lights?"],
	["Donat", "Then who opened the door for us?"],
]
const HANGAR_DOOR_SHUT := [["Donat", "The tiger first. He'd follow us in."]]
const GREBLO_LINES := [
	["", "A red light sweeps across the hangar. One escort has its ramp down."],
	["Donat", "Door open. Ramp down. All we're missing is somebody to wave us off."],
	["Greblo", "You're not getting away."],
	["Donat", "There he is."],
	["Greblo", "See these, Opto? (He rattles the keys on his belt.) You'll have to come and get them."],
	["You", "I know that crossbow."],
	["Greblo", "Dvornik's. He left it behind when he ran off to Breecia. Our armourers made a few improvements."],
	["", "The light swings back. For a moment you see Greblo in two places at once."],
	["Opto", "I can reach both of you from here."],
	["", "Shield Hand: press Y to take it out, SPACE to shove enemies or loose cargo and knock down doubles, and Y again to put it away. It takes up 50 material while you hold it."],
]
const GREBLO_OPTO := [
	["Greblo", "And you, boy. The Admin will hear about this."],
	["Opto", "Then tell her."],
]
const GREBLO_SURRENDER := [
	["Greblo", "Enough! I yield."],
	["", "Greblo unhooks the key ring from his belt and tosses it onto the deck. It lands with a clatter."],
	["Greblo", "Take the keys. Take the escort. Just let me walk out of here."],
]
const GREBLO_BEATEN := [
	["", "Greblo staggers back. Opto catches his belt with a shield as he goes, and the key ring flies off it and rings on the floor."],
	["Greblo", "(From the far end of the hangar.) Keep them. You won't get far. The whole navy knows your faces."],
	["", "He drinks, and fades, and is gone."],
]
const KEYS_LINES := [
	["", "Two little keys on the ring. Donat's cuffs click open first."],
	["Donat", "(He rubs his wrists, and holds out his hand for his sword.) Thank you, kid."],
]
const KEYS_MC := [
	["", "Opto turns the other key and the cuffs fall from your wrists."],
	["You", "Thanks, Opto. Come on. Let's get aboard."],
]
const OPTO_STAYS := [
	["", "Opto puts the keys in your palm and closes your fingers over them."],
	["Opto", "This is where I get off. Go without me."],
	["Donat", "Kid..."],
	["Opto", "If I go with you, Sevina has no reason to keep her word about Skamp. If I stay, Dalibor is safe. I'll tell them you got past me. It'll even be true."],
	["Opto", "Go. Before I change my mind. Either way."],
	["", "He walks back into the smoke of the forward passage, and doesn't turn round."],
]
const KEYS_END := [["Donat", "Veki in first, then you. I'll fly it, if it's got a wheel."]]
const BOARD_LINES := [
	["", "The escort drops out of the cruiser's hangar into the dark. Behind you the cruiser burns along its side, BugBeard's green ship still stuck in it, and the fight inside still going."],
	["Donat", "Nobody's following. Yet."],
	["", "The escort turns away from Nizina, into the open sky."],
]
const LOST_LINES := [["", "You go down, and the locusts swarm over you. Then you're up again, and so are they."]]
const RAJA_LOST := [["Raja", "Up! Up! I'm not finished playing!"]]
const GREBLO_LOST := [["Greblo", "Up. I want the Admin to hear that I beat you standing."]]
const LOOKS := {
	"cruiser_wardroom": ["Look at the officers' table", "deck_wardroom_at", [
		["", "The officers' wardroom. Dinner was laid for twelve: silver, white cloth, a whole cheese from Dijkhaven. The locusts got here first."],
		["Donat", "They've left the cheese. No taste."]]],
	"cruiser_laundry": ["Look at the machines", "deck_laundry_at", [
		["", "The laundry. Navy uniforms go round and round in the machines, slowly, with a locust in every window."]]],
	"cruiser_pumps": ["Look at the fire pumps", "deck_pumps_at", [
		["", "The fire pumps. A brass gauge on the main pipe reads SPRINKLERS: ARMED, and a bell hangs over it, ready to ring."]]],
	"cruiser_chart": ["Look at the charts", "deck_chart_at", [
		["", "The chart room. A pencil line runs west from Nizina to the Republic Base, with the hour they meant to get there."]]],
	"cruiser_stores": ["Look at the stores", "deck_stores_at", [
		["", "Flour, tins, and crates of frozen ducks from a farm outside Dijkhaven. One crate has been opened with claws."]]],
	"cruiser_bridge": ["Look at the bridge stairs", "deck_bridge_stairs_at", [
		["", "The stairs up to the bridge, shut behind a blast door. Through it, the alarm, and a voice on the speakers calling every man to the hall."]]],
	"cruiser_lower": ["Look at the sign", "deck_lower_at", [
		["", "Pipes and steam. A painted sign points forward: ESCORT HANGAR."]]],
}

var world: DijkhavenWorld
var raja: RajaTiger
var greblo: HangarGreblo
var galley_lights: HangarGreblo.EmergencyLights
var hangar_lights: HangarGreblo.EmergencyLights
var _greblo_intro: Node2D
var _greblo_copy: Node2D
var brawl: HallBrawl
var swarm: Swarm
var rain: Rain
var shade: RoomShade
var _human_raja: Node2D
var _veki_bed: Node2D
var _veki_carried: Node2D
var _cuffs: Dictionary = {}     # body -> Cuffs
var _blocks: Dictionary = {}    # id -> StaticBody2D
var key: ShieldKey
var bridge: Crossing
var _busy := false
var _sick_seen := false
var _spawned := 0
var _fight_spot := Vector2.ZERO
## The party's health when they first came to Greblo, for a retry ({} until then).
var _greblo_health: Dictionary = {}

func setup(owner_world: DijkhavenWorld) -> void:
	world = owner_world
	name = "Escape"
	for body in [world.player, world.party_donat, world.party_opto]:
		var cuffs := Cuffs.new()
		cuffs.name = "Cuffs"
		cuffs.visible = false
		body.add_child(cuffs)
		_cuffs[body] = cuffs
	_blocks["sick_back"] = _blocker(SICK_BACK_DOOR)
	_blocks["hangar"] = _blocker(HANGAR_DOOR)
	key = ShieldKey.new()
	key.hide()
	world.party_opto.add_child(key)
	bridge = Crossing.new()
	bridge.position = deck(GAP.position)
	bridge.z_index = 80
	world.add_child(bridge)
	_blocks["gap"] = _blocker(GAP)
	world._spot("cruiser_platform", "Make a Shield Platform", "deck_watch_at")
	world.spots["cruiser_platform"].global_position = deck(Vector2(1136, 188))
	brawl = HallBrawl.new()
	brawl.name = "HallBrawl"
	brawl.position = deck(Vector2.ZERO)
	brawl.escape = self
	world.actors_root.add_child(brawl)
	swarm = Swarm.new()
	swarm.name = "Swarm"
	world.add_child(swarm)
	rain = Rain.new()
	rain.name = "Sprinklers"
	rain.area = Rect2(deck(SPRINKLED.position), SPRINKLED.size)
	rain.visible = false
	world.add_child(rain)
	galley_lights = _emergency_lights("galley")
	hangar_lights = _emergency_lights("hangar")
	_greblo_intro = _figure(KRIZMANI_ART % "greblo", deck(Vector2(1824, 506)))
	_greblo_copy = _figure(KRIZMANI_ART % "greblo", deck(Vector2(1912, 506)))
	_greblo_copy.modulate.a = 0.65
	shade = RoomShade.new()
	shade.name = "RoomShade"
	shade.escape = self
	shade.position = deck(Vector2.ZERO)
	shade.visible = false
	world.add_child(shade)
	_human_raja = _figure(ART % "raja", deck(Vector2(1560, 536)))
	_veki_bed = _figure(DijkhavenWorld.VEKI_ART, deck(VEKI_BED), true)
	var blanket := ColorRect.new()
	blanket.color = Color("dce6f0")
	blanket.position = Vector2(-9, -8)
	blanket.size = Vector2(18, 12)
	_veki_bed.add_child(blanket)
	_veki_carried = Node2D.new()
	_veki_carried.name = "CarriedVeki"
	var carried := Sprite2D.new()
	carried.texture = load(DijkhavenWorld.VEKI_ART)
	carried.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	carried.rotation = -PI / 2.0
	_veki_carried.add_child(carried)
	_veki_carried.position = Vector2(2, -30)
	_veki_carried.visible = false
	world.party_donat.add_child(_veki_carried)
	world._spot("cruiser_locker", "Open the weapons locker", "brig_guard_4_at")
	world.spots["cruiser_locker"].global_position = brig(Vector2(270, 118))
	world._spot("cruiser_desk", "Read the log book", "brig_guard_4_at")
	world.spots["cruiser_desk"].global_position = brig(Vector2(276, 244))
	world._spot("cruiser_out", "Go out of the brig", "brig_door_out_at")
	world._spot("cruiser_veki", "Lift Veki", "deck_veki_side_at")
	world._spot("cruiser_escort", "Board the escort", "deck_escort_at")
	for id: String in LOOKS:
		world._spot(id, String(LOOKS[id][0]), String(LOOKS[id][1]))

func _blocker(rect: Rect2) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.collision_layer = 1
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = rect.size
	shape.shape = box
	shape.position = deck(rect.get_center())
	body.add_child(shape)
	world.add_child(body)
	return body

## A figure standing still with its feet at `at`; `lying` puts it on a bed (no lift).
func _figure(art: String, at: Vector2, lying: bool = false) -> Node2D:
	var node := Node2D.new()
	var sprite := Sprite2D.new()
	sprite.texture = load(art)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.position.y = 0.0 if lying else -sprite.texture.get_height() * 0.5 + 2.0
	node.add_child(sprite)
	node.position = at
	node.z_index = 100 + int(at.y) + (120 if lying else 0)
	node.visible = false
	world.actors_root.add_child(node)
	return node

func has(id: String) -> bool:
	return world.has_flag(id)

func deck(local: Vector2) -> Vector2:
	return world.marker("deck_rect_origin") + local

func brig(local: Vector2) -> Vector2:
	return world.marker("brig_rect_origin") + local

func at(id: String) -> Vector2:
	return world.marker("deck_%s_at" % id)

## From BugBeard's hit until the escort leaves.
func running() -> bool:
	return has(CruiserBrig.DONE_FLAG) and not has(ESCAPED_FLAG)

func opto_joined() -> bool:
	return world.brig.opto_gone()

func opto_here() -> bool:
	return not opto_joined() or (running() and not has(OPTO_LEFT_FLAG))

func cuffed(body: Node) -> bool:
	if not has(CruiserBrig.SURRENDER_FLAG) or has(GREBLO_FLAG):
		return false
	if body == world.party_opto:
		return not opto_joined() and not has(CELL_FLAG)
	return body == world.player or body == world.party_donat

## Not in the escape's fights: cuffed, or not with the party.
func sits_out(body: Node) -> bool:
	if not running():
		return false
	return cuffed(body) or (body == world.party_opto and not opto_here())

## Only walking and talking: in the cuffs, and until the weapons are back.
func unarmed() -> bool:
	return not has(GEAR_FLAG)

func gear_line() -> String:
	if not has(CELL_FLAG):
		return "YOUR GEAR: taken | Anti-Hacker Handcuffs"
	return "YOUR GEAR: in the guards' locker" if unarmed() else ""

func status_text() -> String:
	if not has(CELL_FLAG):
		return "Shield Key: press F to shape the key, fit the teeth and turn it."
	if unarmed():
		return "Collect the weapons and armour from the guards' locker."
	if not has(DECK_FLAG):
		return "Get out of the brig."
	if not has(HALL_FLAG):
		return "Find Veki and the way to the hangar, at the front of the cruiser. Through the bunks and over the hall."
	if not has(PLATFORM_FLAG):
		return "Press E at the broken edge to make a Shield Platform."
	if not has(VEKI_FLAG):
		return "Cross the catwalk to the sick bay."
	if not has(RAJA_FLAG):
		return "Carry Veki out through the forward passage and the galley."
	if not has(GREBLO_FLAG):
		return "The hangar, and an escort. Greblo has the keys to the cuffs."
	if not has(ESCAPED_FLAG):
		return "Board the escort."
	return world.flight.status_text() if world.flight.aboard() else "Board the escort."

func _step(flag: String) -> void:
	world.set_flag(flag)
	sync()
	world._save()
	GameState.notify(status_text())

# ---------- who is where ----------

func reset() -> void:
	_busy = false
	_greblo_health = {}
	key.hide()
	key.teeth = 0
	if has("cruiser_meter_broken"):
		world.set_flag(CELL_FLAG)
		for pair in [[BUNKS_FLAG, HAMMER_FLAG], [HALL_FLAG, PLATFORM_FLAG], [RAJA_FLAG, CAGE_FLAG], [GREBLO_FLAG, HAND_FLAG]]:
			if has(pair[0]):
				world.set_flag(pair[1])
		world.brig.sync()
	sync()

## Everything to where the flags put it (after CruiserBrig.sync, for each area).
func sync() -> void:
	var on_deck := world.area == "deck"
	var in_brig := world.area == "brig"
	# In the brig MC's armor is in the guards' locker until he gets to it.
	if has(GEAR_FLAG):
		GameState.take_armor_from_locker()
	elif in_brig and has(CruiserBrig.SURRENDER_FLAG):
		GameState.lock_away_armor()
	for body: Node2D in _cuffs:
		(_cuffs[body] as Node2D).visible = cuffed(body) and (in_brig or on_deck)
	for body: RaidSoldier in [world.party_opto, world.party_donat]:
		if in_brig or on_deck:
			body.show_gear(not cuffed(body) and (on_deck or not has(CruiserBrig.SURRENDER_FLAG)))
		# In the cuffs they only walk with the party: no blows, no powers.
		body.fights = not (cuffed(body) and (in_brig or on_deck))
	_blocks["sick_back"].process_mode = Node.PROCESS_MODE_INHERIT if on_deck and not has(VEKI_FLAG) else Node.PROCESS_MODE_DISABLED
	_blocks["hangar"].process_mode = Node.PROCESS_MODE_INHERIT if on_deck and not has(RAJA_FLAG) else Node.PROCESS_MODE_DISABLED
	bridge.visible = on_deck and has(HALL_FLAG)
	bridge.built = has(PLATFORM_FLAG)
	bridge.queue_redraw()
	var broken := bridge.visible and not bridge.built
	_blocks["gap"].process_mode = Node.PROCESS_MODE_INHERIT if broken else Node.PROCESS_MODE_DISABLED
	var spot_on := {
		"cruiser_platform": broken,
		"cruiser_locker": in_brig and has(CELL_FLAG) and not has(GEAR_FLAG),
		"cruiser_desk": in_brig and has(CELL_FLAG),
		"cruiser_out": in_brig and has(CELL_FLAG),
		"cruiser_veki": on_deck and has(HALL_FLAG) and not has(VEKI_FLAG),
		"cruiser_escort": on_deck and has(GREBLO_FLAG),
	}
	for id: String in LOOKS:
		spot_on[id] = on_deck
	for id: String in spot_on:
		world.spots[id].visible = bool(spot_on[id])
	brawl.visible = on_deck and running()
	brawl.set_process(brawl.visible)
	brawl.raja_left = has(HALL_FLAG)
	swarm.rooms.clear()
	if on_deck and running():
		for room: Rect2 in SWARM_ROOMS:
			swarm.rooms.append(Rect2(deck(room.position), room.size))
	elif in_brig and running():
		for room: Rect2 in BRIG_SWARM:
			swarm.rooms.append(Rect2(brig(room.position), room.size))
	swarm.restart()
	rain.visible = on_deck and has(RAJA_FLAG)
	galley_lights.visible = on_deck and has(RAJA_FLAG) and not has(GREBLO_FLAG)
	hangar_lights.visible = galley_lights.visible
	_greblo_intro.hide()
	_greblo_copy.hide()
	shade.visible = on_deck
	shade.refresh(true)
	_human_raja.visible = false
	_veki_bed.visible = on_deck and not has(VEKI_FLAG)
	_veki_carried.visible = on_deck and has(VEKI_FLAG)
	if not (in_brig or on_deck) or not has(CruiserBrig.SURRENDER_FLAG):
		return
	var opto := world.party_opto
	var here := opto_here()
	opto.visible = here
	opto.process_mode = Node.PROCESS_MODE_INHERIT if here else Node.PROCESS_MODE_DISABLED
	var free := has(GREBLO_FLAG)
	var leading := running() and has(CELL_FLAG) and not free
	world.party.player_playable = not leading
	world.party.set_playable(world.party_donat, free and on_deck)
	world.party.set_playable(opto, here and (leading or (free and on_deck)))
	if leading:
		if opto.down:
			opto.revive(opto.max_health)
		world.party.select(2)
	world.party.set_takes_orders(world.party_donat, on_deck)

func arrive() -> void:
	sync()
	if world.flight.aboard():
		world.flight.arrive()
		return
	if not running() or _busy:
		return
	if world.area == "brig" and not has(CELL_FLAG):
		begin()
	elif world.area == "deck" and not has(DECK_FLAG):
		_deck_scene()

func begin() -> void:
	world.brig.sync()
	sync()
	var lines := BREAK_START.duplicate(true)
	if opto_joined():
		var door := world.marker("brig_cell_door_at")
		world.party_opto.place(door)
		world.party_opto.hold_at(door, "hold")
		lines.append_array(OPTO_MEETS)
	lines.append_array(KEY_IDEA)
	world._play(lines, func() -> void:
		key.teeth = 0
		key.show()
		key.queue_redraw()
		GameState.notify(status_text())
		world._refresh_status())

func handle_input(event: InputEvent) -> bool:
	if not key.visible or world._scene_on or get_tree().paused or world.player.ui_is_open():
		return false
	if not event.is_action_pressed("glitch_trap"):
		return false
	key.teeth += 1
	key.queue_redraw()
	if key.teeth == 3:
		key.hide()
		var lines: Array = [] if opto_joined() else BREAK_DONE.duplicate(true)
		if not opto_joined():
			lines[0].append(func() -> void: _cuffs[world.party_opto].hide())
		lines.append_array(OPEN_LINES)
		world._play(lines, _open_cell)
	return true

func use_spot(id: String) -> bool:
	if LOOKS.has(id):
		world._play(LOOKS[id][2])
		return true
	match id:
		"cruiser_locker":
			world._play(LOCKER_LINES, func() -> void: _step(GEAR_FLAG))
		"cruiser_desk":
			world._play(DESK_DONE)
		"cruiser_platform":
			if bridge.visible and not bridge.built:
				_step(PLATFORM_FLAG)
		"cruiser_out":
			if not has(GEAR_FLAG):
				world._play(DOOR_GEAR)
			else:
				_to_deck()
		"cruiser_veki":
			world._play(LIFT_LINES, func() -> void: _step(VEKI_FLAG))
		"cruiser_escort":
			if has(ESCAPED_FLAG):
				world.flight.enter()
			else:
				_board()
		_:
			return false
	return true

func _open_cell() -> void:
	world.set_flag(CELL_FLAG)
	world.brig.sync()
	for body: RaidSoldier in [world.party_donat, world.party_opto]:
		if body.visible:
			body.set_order("follow")
	_step(CELL_FLAG)

func _to_deck() -> void:
	world.enter("deck", "deck_mc_at")
	world.brig.sync()
	sync()
	if not has(DECK_FLAG):
		_deck_scene()

func _deck_scene() -> void:
	var lines: Array = DECK_LINES.duplicate(true)
	lines.append_array(DECK_PLAN)
	world._play(lines, func() -> void: _step(DECK_FLAG))

# ---------- the rooms of the deck ----------

func _room(id: String) -> Rect2:
	var rect: Rect2 = ROOMS[id]
	return Rect2(deck(rect.position), rect.size)

func _physics_process(_delta: float) -> void:
	if world == null or world.player == null or world.area != "deck" or not running():
		return
	if world._scene_on or _busy or world.jobs.fight != "" or get_tree().paused or not has(DECK_FLAG):
		return
	var leader := world.party_leader().global_position
	if not has(BUNKS_FLAG) and _room("bunks").has_point(leader):
		start_fight("bunks")
	elif not has(HALL_FLAG) and Rect2(deck(CATWALK.position), CATWALK.size).has_point(leader) and leader.x >= deck(Vector2(WATCH_X, 0)).x:
		_hall_scene()
	elif not has(VEKI_FLAG) and not _sick_seen and _room("sickbay").has_point(leader):
		_sick_seen = true
		world._play(SICK_LINES)
	elif has(VEKI_FLAG) and not has(FORWARD_FLAG) and _room("forward").has_point(leader):
		start_fight("forward")
	elif has(FORWARD_FLAG) and not has(RAJA_FLAG) and _room("galley").has_point(leader):
		_raja_scene()
	elif has(RAJA_FLAG) and not has(GREBLO_FLAG) and _room("hangar").has_point(leader):
		_greblo_scene()
	elif not has(VEKI_FLAG) and _near(leader, deck(SICK_BACK_DOOR.get_center()), 30.0) and has(HALL_FLAG):
		_push_back(SICK_DOOR, deck(SICK_BACK_DOOR.get_center()) + Vector2(0, -30))
	elif has(VEKI_FLAG) and not has(RAJA_FLAG) and _near(leader, deck(HANGAR_DOOR.get_center()), 30.0):
		_push_back(HANGAR_DOOR_SHUT, deck(HANGAR_DOOR.get_center()) + Vector2(-34, 0))

func _near(a: Vector2, b: Vector2, distance: float) -> bool:
	return a.distance_to(b) <= distance

func _push_back(lines: Array, to: Vector2) -> void:
	world.move_player(world._walkable(to))
	world._play(lines)

# ---------- the fights ----------

## A fight of the escape's: the party's free hands only, the cuffed out of the way.
func start_fight(id: String) -> void:
	var jobs := world.jobs
	_fight_spot = world.party_leader().global_position
	match id:
		"bunks":
			world.set_flag(HAMMER_FLAG)
			jobs._begin_fight(FIGHT + id, Vector2.ZERO, true, false)
			jobs.foes.append_array(jobs._spawn_locusts(5, deck(Vector2(690, 160)), 50.0))
			_held(BUNKS_LINES)
		"forward":
			jobs._begin_fight(FIGHT + id, Vector2.ZERO, true, false)
			jobs.foes.append_array(jobs._spawn_locusts(4, deck(Vector2(1700, 356)), 40.0))
			jobs.foes.append_array(jobs._spawn_locusts(3, deck(Vector2(1820, 356)), 30.0))
			_held(FORWARD_LINES)
		"raja":
			world.set_flag(CAGE_FLAG)
			_fight_spot = deck(Vector2(1470, 460))
			jobs._begin_fight(FIGHT + id, _fight_spot)
			_spawned += 1
			raja = RajaTiger.new()
			raja.configure("raja_tiger", ART % "raja_tiger", world._walkable(deck(Vector2(1560, 536))), "story_raja_%d" % _spawned)
			raja.escaped.connect(_on_raja_runs, CONNECT_DEFERRED)
			jobs._add_foe(raja)
			jobs.foes.append(raja)
		"greblo":
			world.set_flag(HAND_FLAG)
			# No healing first: they come to Greblo as the ship left them. A retry starts them
			# again with the health they came with.
			_fight_spot = world._walkable(at("hangar"))
			if _greblo_health.is_empty():
				_greblo_health = {world.player: GameState.health}
				for body: RaidSoldier in [world.party_donat, world.party_opto]:
					_greblo_health[body] = body.health
			else:
				GameState.health = int(_greblo_health[world.player])
				GameState.health_changed.emit(GameState.health, GameState.max_health)
				for body: RaidSoldier in [world.party_donat, world.party_opto]:
					body.revive(int(_greblo_health[body]))
			jobs._begin_fight(FIGHT + id, _fight_spot, false, true, false)
			_spawned += 1
			greblo = HangarGreblo.new()
			greblo.configure("greblo", KRIZMANI_ART % "greblo", world._walkable(at("greblo")), "story_cruiser_greblo_%d" % _spawned)
			greblo.exit_point = deck(Vector2(1960, 420))
			greblo.dvornik_crossbow = true
			greblo.cover_bounds = _room("hangar")
			hangar_lights.figures.clear()
			hangar_lights.keys = Vector2.INF
			greblo.lights = hangar_lights
			# The same footprints and positions the map builder uses for the cargo and escort.
			var cover: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://maps/dijkhaven_cover.json"))
			if cover is Dictionary:
				for rect: Array in cover.get("rects", []):
					greblo.cover_rects.append(Rect2(deck(Vector2(rect[0], rect[1])), Vector2(rect[2], rect[3])))
				for point: Array in cover.get("points", []):
					var pos := deck(Vector2(point[0], point[1]))
					if world.tiled_loader.is_walkable_position(pos):
						greblo.cover_points.append(pos)
			greblo.surrender_offered.connect(_on_greblo_surrenders.bind(greblo), CONNECT_DEFERRED)
			greblo.escaped.connect(_on_greblo_withdraws, CONNECT_DEFERRED)
			jobs._add_foe(greblo)
			jobs.foes.append(greblo)
			if cover is Dictionary:
				for double: Dictionary in cover.get("doubles", []):
					_spawned += 1
					var dummy := GrebloDouble.new()
					dummy.mechanical = bool(double.get("mechanical", false))
					dummy.armed = bool(double.get("armed", false))
					var start: Array = double["from"]
					var end: Array = double["to"]
					dummy.rail_end = deck(Vector2(end[0], end[1]))
					dummy.configure("greblo_double", KRIZMANI_ART % "greblo", deck(Vector2(start[0], start[1])), "story_cruiser_double_%d" % _spawned)
					dummy.add_to_group("greblo_double")
					jobs._add_foe(dummy)
					greblo.lights.figures.append(dummy)
					# Doubles distract and shoot, but only Greblo's defeat wins the fight.
	world._refresh_status()

func _held(lines: Array) -> void:
	world.jobs._hold_fight(true)
	world._play(lines, func() -> void:
		world.jobs._hold_fight(false)
		world._refresh_status())

## DijkhavenJobs, when the foes of an escape's fight are down.
func fight_won(which: String) -> void:
	var jobs := world.jobs
	match which.trim_prefix(FIGHT):
		"bunks":
			world._play(BUNKS_WON, func() -> void:
				jobs._end_fight()
				_step(BUNKS_FLAG))
		"forward":
			world._play(FORWARD_WON, func() -> void:
				jobs._end_fight()
				_step(FORWARD_FLAG))
		_:
			jobs._end_fight()

## DijkhavenJobs, when the player goes down: up again, and the same fight from its start.
func fight_lost(which: String) -> void:
	var jobs := world.jobs
	var id := which.trim_prefix(FIGHT)
	jobs._end_fight()
	if id != "greblo":
		GameState.restore_health()
	world.move_player(world._walkable(_fight_spot))
	var lines: Array = LOST_LINES
	if id == "raja":
		lines = RAJA_LOST
	elif id == "greblo":
		hangar_lights.keys = Vector2.INF
		hangar_lights.figures.clear()
		lines = GREBLO_LOST
	world._play(lines, func() -> void: start_fight(id))

# ---------- 5. the hall ----------

func _hall_scene() -> void:
	_busy = true
	world.move_player(world._walkable(at("watch")))
	var lines: Array = HALL_LINES.duplicate(true)
	lines[3] = lines[3] + [func() -> void: brawl.burst("smoke")]
	lines[4] = lines[4] + [func() -> void: brawl.burst("fire")]
	lines[8] = lines[8] + [func() -> void: brawl.burst("swarm")]
	lines[10] = lines[10] + [brawl.send_raja_off]
	# The fight is below the catwalk, where the dialogue box would cover it: look down at it.
	var camera: Camera2D = world._camera
	var rest := camera.position
	var look := camera.create_tween()
	look.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	look.tween_property(camera, "position", rest + Vector2(0, 150), 0.6)
	world._play(lines, func() -> void:
		look.kill()
		camera.create_tween().tween_property(camera, "position", rest, 0.4)
		_busy = false
		_step(HALL_FLAG))

# ---------- 8. Raja ----------

func _raja_scene() -> void:
	_busy = true
	world.move_player(world._walkable(deck(Vector2(1470, 460))))
	_human_raja.position = world._walkable(deck(Vector2(1560, 536)))
	_human_raja.z_index = 100 + int(_human_raja.position.y)
	_human_raja.visible = true
	var lines: Array = RAJA_LINES.duplicate(true)
	lines[5] = lines[5] + [_transform]
	world._play(lines, func() -> void:
		_busy = false
		_human_raja.visible = false
		start_fight("raja"))

func _transform() -> void:
	var sprite := _human_raja.get_child(0) as Sprite2D
	world.shake_camera(0.4, 3.0)
	var tween := world.create_tween()
	tween.tween_property(sprite, "modulate", Color(2.0, 1.7, 1.2), 0.25)
	tween.tween_callback(func() -> void:
		sprite.texture = load(ART % "raja_tiger")
		sprite.position.y = -sprite.texture.get_height() * 0.5 + 2.0)
	tween.tween_property(sprite, "modulate", Color.WHITE, 0.35)

func _emergency_lights(room: String) -> HangarGreblo.EmergencyLights:
	var lamps := HangarGreblo.EmergencyLights.new()
	lamps.bounds = _room(room)
	lamps.visible = false
	lamps.process_mode = Node.PROCESS_MODE_ALWAYS
	world.add_child(lamps)
	return lamps

func _blackout() -> void:
	if is_instance_valid(raja):
		raja.hide()
	galley_lights.clock = 0.0
	hangar_lights.clock = 0.0
	galley_lights.visible = true
	hangar_lights.visible = true

func _on_raja_runs() -> void:
	var jobs := world.jobs
	jobs._hold_fight(true)
	_busy = true
	var lines: Array = SPRINKLER_LINES.duplicate(true)
	lines[5] = lines[5] + [_blackout]
	lines[1] = lines[1] + [func() -> void:
		rain.visible = true
		if is_instance_valid(raja):
			raja.soak()]
	lines[3] = lines[3] + [func() -> void:
		if is_instance_valid(raja):
			var tween := raja.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
			tween.tween_property(raja, "global_position", world._walkable(at("raja_out")), 0.6)
			tween.tween_property(raja, "global_position", world._walkable(at("stores")) + Vector2(0, 30), 0.6)
			tween.tween_callback(raja.hide)]
	world._play(lines, func() -> void:
		_busy = false
		jobs._end_fight()
		raja = null
		_step(RAJA_FLAG))

# ---------- 9. Greblo and the keys ----------

func _greblo_scene() -> void:
	_busy = true
	world.move_player(world._walkable(at("hangar")))
	var lines: Array = GREBLO_LINES.duplicate(true)
	lines[2] = lines[2] + [_greblo_intro.show]
	lines[7] = lines[7] + [_greblo_copy.show]
	if opto_joined():
		lines.append_array(GREBLO_OPTO)
	world._play(lines, func() -> void:
		_busy = false
		_greblo_intro.hide()
		_greblo_copy.hide()
		start_fight("greblo"))

func _on_greblo_surrenders(boss: HangarGreblo) -> void:
	if not is_instance_valid(boss) or boss != greblo or world.jobs.fight != FIGHT + "greblo":
		return
	_busy = true
	world.jobs._hold_fight(true)
	world._play(GREBLO_SURRENDER, func() -> void:
		_busy = false
		boss.surrender_pending = false
		world.jobs._hold_fight(false))

func _on_greblo_withdraws() -> void:
	var jobs := world.jobs
	_busy = true
	jobs._hold_fight(true)
	var lines: Array = GREBLO_BEATEN.duplicate(true)
	lines[2] = lines[2] + [func() -> void:
		if is_instance_valid(greblo):
			greblo.create_tween().tween_property(greblo, "modulate:a", 0.0, 0.4)]
	world._play(lines, func() -> void:
		jobs._end_fight()
		greblo = null
		world.set_flag(GREBLO_FLAG)
		_keys())

func _keys() -> void:
	var lines: Array = KEYS_LINES.duplicate(true)
	lines[1] = lines[1] + [func() -> void:
		(_cuffs[world.party_donat] as Node2D).visible = false
		world.party_donat.fights = true
		world.party_donat.show_gear(true)]
	var unlock := KEYS_MC.duplicate(true)
	unlock[0].append(func() -> void: _cuffs[world.player].hide())
	lines.append_array(unlock)
	if opto_joined():
		var stays: Array = OPTO_STAYS.duplicate(true)
		stays[5] = stays[5] + [func() -> void:
			var opto := world.party_opto
			var tween := opto.create_tween()
			tween.tween_property(opto, "modulate:a", 0.0, 0.8)
			tween.tween_callback(func() -> void:
				opto.visible = false
				opto.modulate.a = 1.0)]
		lines.append_array(stays)
	lines.append_array(KEYS_END)
	world._play(lines, func() -> void:
		_busy = false
		if opto_joined():
			world.set_flag(OPTO_LEFT_FLAG)
		world.party.player_playable = true
		world.party.select(0)
		_step(GREBLO_FLAG))

## Donat and Opto when the player talks to them, from BugBeard's hit on. True when it was the
## escape's to answer.
func companion_talk(id: String) -> bool:
	if not running() or not (world.area == "deck" or (world.area == "brig" and has(CELL_FLAG))):
		return false
	if world._scene_on or _busy:
		return true
	if id == "donat":
		if not has(CELL_FLAG):
			world._play([["Donat", "Desk. Keys. I'm not getting any younger in here."]])
		elif has(GREBLO_FLAG):
			world._play([["Donat", "Hands, sword, and a ship. Now I'm in a good mood."]])
		elif has(VEKI_FLAG):
			world._play([["Donat", "She's lighter than my sword. Don't tell her I said that."]])
		else:
			world._play([["Donat", "Veki first. Then I'll think about my hands."]])
	elif opto_joined():
		world._play([["Opto", "Don't look at me like that. I'm here, aren't I?"]])
	elif has(GREBLO_FLAG):
		world._play([["Opto", "Let's go, before Sevina's finished with BugBeard."]])
	else:
		world._play([["Opto", "Stay close."]])
	return true

func _board() -> void:
	world._play(BOARD_LINES, func() -> void:
		_step(ESCAPED_FLAG)
		world.flight.enter())

## Who speaks for a name during the escape; null: the world's own answer.
func speaker(who: String) -> Node2D:
	if world.area == "deck" and who == "Veki":
		return world.party_donat if has(VEKI_FLAG) else _veki_bed
	if who == "Voice":
		return world.player
	if who == "Raja" and is_instance_valid(raja):
		return raja
	if who == "Raja" and _human_raja.visible:
		return _human_raja
	if who == "Greblo" and world.area == "deck":
		if is_instance_valid(greblo) and greblo.surrender_pending:
			return greblo.bait
		return greblo if is_instance_valid(greblo) else _greblo_intro
	return brawl.figure(who)

# ---------- what is drawn ----------

## The steel cuffs on a prisoner's wrists.
class Cuffs extends Node2D:
	func _ready() -> void:
		z_index = 1

	func _draw() -> void:
		draw_rect(Rect2(-5, -11, 10, 3), Color("1c1730"))
		draw_rect(Rect2(-4, -10, 3, 1), Color("a8b0c4"))
		draw_rect(Rect2(1, -10, 3, 1), Color("a8b0c4"))
		draw_rect(Rect2(-1, -10, 2, 1), Color("5a6070"))

class ShieldKey extends Node2D:
	var teeth := 0

	func _draw() -> void:
		var blue := Color("77f6ff")
		draw_rect(Rect2(-33,-56,66,23), Color("101833ed"))
		draw_string(ThemeDB.fallback_font, Vector2(-28,-40), "F", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, blue)
		draw_arc(Vector2(-9,-45), 5, 0, TAU, 16, blue, 2)
		draw_line(Vector2(-4,-45), Vector2(24,-45), blue, 3)
		for i in 3:
			draw_rect(Rect2(3+i*8,-44,4,4+i%2*2), blue if i < teeth else Color("48608d"))

class Crossing extends Node2D:
	var built := false

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, GAP.size), Color("171225"))
		for x in [0, 72]:
			for y in range(3,78,9):
				draw_line(Vector2(x,y), Vector2(x + (1 if x == 0 else -1)*(y%7+3),y+3), Color("ad7350"), 2)
		if built:
			for x in range(-4,76,10):
				var panel := Rect2(x, 3, 10, 72)
				draw_rect(panel, Color("286ec9cf"))
				draw_rect(panel, Color("86faff"), false, 1)
				draw_line(panel.position+Vector2(0,30), panel.position+Vector2(10,42), Color("85dafa"), 2)

class Swarm extends Node2D:
	const PER_ROOM := 9
	var rooms: Array[Rect2] = []
	var _bugs: Array = []
	var _t := 0.0

	func _ready() -> void:
		z_index = 60

	func restart() -> void:
		_bugs.clear()
		var seed_value := 7
		for room in rooms:
			for i in PER_ROOM:
				seed_value = (seed_value * 1103515245 + 12345) & 0x7fffffff
				var u := float(seed_value % 1000) / 1000.0
				var v := float(int(seed_value / 1000.0) % 1000) / 1000.0
				_bugs.append({"home": room.position + Vector2(8, 8) + Vector2(u, v) * (room.size - Vector2(16, 16)), "phase": u * TAU, "speed": 0.6 + v * 0.9})
		visible = not _bugs.is_empty()
		queue_redraw()

	func _process(delta: float) -> void:
		if not visible:
			return
		_t += delta
		queue_redraw()

	func _draw() -> void:
		for bug: Dictionary in _bugs:
			var phase: float = bug["phase"]
			var speed: float = bug["speed"]
			var walk := Vector2(sin(_t * speed + phase) * 10.0, cos(_t * speed * 0.7 + phase * 1.3) * 6.0)
			var hop := maxf(0.0, sin(_t * 2.3 + phase * 3.0) - 0.93) * 40.0
			var at: Vector2 = (Vector2(bug["home"]) + walk + Vector2(0, -hop)).round()
			draw_rect(Rect2(at + Vector2(-2, -1), Vector2(4, 2)), Color("3c5228"))
			draw_rect(Rect2(at + Vector2(1, -1), Vector2(1, 1)), Color("8cc850"))
			if int(_t * 8.0 + phase * 5.0) % 2 == 0:
				draw_rect(Rect2(at + Vector2(-3, 1), Vector2(1, 1)), Color("1c1730"))
				draw_rect(Rect2(at + Vector2(2, 1), Vector2(1, 1)), Color("1c1730"))

## On the deck only the room the party's leader is in can be seen, and in a doorway the rooms on
## both sides of it; the rest of the deck is dark. A mask a quarter of the deck's size, redrawn
## when the leader goes into another room, with a short fade between the two.
class RoomShade extends Node2D:
	const CELL := 4
	const SIZE := Vector2i(2100, 880)
	## The bulkhead and brass edge round a room, shown with it.
	const WALL := 6.0
	const DARK := Color(0.02, 0.02, 0.05, 1.0)
	const FADE := 0.18
	var escape: CruiserEscape
	var _shown: Array = []
	var _now: Sprite2D
	var _old: Sprite2D
	var _fade: Tween

	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS
		z_index = 4090
		_old = _layer()
		_now = _layer()

	func _layer() -> Sprite2D:
		var sprite := Sprite2D.new()
		sprite.centered = false
		sprite.scale = Vector2(CELL, CELL)
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		add_child(sprite)
		return sprite

	func _process(_delta: float) -> void:
		if visible:
			refresh(false)

	## The rooms the leader can see; `now` skips the fade (on coming into the deck).
	func refresh(now: bool) -> void:
		if not visible or escape == null or escape.world.player == null:
			return
		var ids := rooms_at(escape.world.party_leader().global_position - position)
		if ids.is_empty() or (ids == _shown and not now):
			return
		_shown = ids
		var texture := _mask(ids)
		if _fade != null and _fade.is_valid():
			_fade.kill()
		if now or _now.texture == null:
			_now.texture = texture
			_now.modulate.a = 1.0
			_old.visible = false
			return
		_old.texture = _now.texture
		_old.modulate.a = 1.0
		_old.visible = true
		_now.texture = texture
		_now.modulate.a = 0.0
		_fade = create_tween()
		_fade.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		_fade.set_parallel(true)
		_fade.tween_property(_now, "modulate:a", 1.0, FADE)
		_fade.tween_property(_old, "modulate:a", 0.0, FADE)

	## The room `at` (deck coordinates) is in; in a doorway, the rooms on both sides of it.
	static func rooms_at(at: Vector2) -> Array:
		var out: Array = []
		for id: String in VIEW_ROOMS:
			if (VIEW_ROOMS[id] as Rect2).grow(2.0).has_point(at):
				out.append(id)
		if not out.is_empty():
			return out
		for door: Rect2 in VIEW_DOORS:
			if door.grow(4.0).has_point(at):
				for id: String in VIEW_ROOMS:
					if (VIEW_ROOMS[id] as Rect2).grow(WALL + 2.0).intersects(door) and not out.has(id):
						out.append(id)
		return out

	func _mask(ids: Array) -> ImageTexture:
		var image := Image.create(SIZE.x / CELL, SIZE.y / CELL, false, Image.FORMAT_RGBA8)
		image.fill(DARK)
		var open: Array = []
		for id: String in ids:
			var room: Rect2 = VIEW_ROOMS[id]
			open.append(room.grow(WALL))
			# The doors out of it, so the way on can be seen.
			for door: Rect2 in VIEW_DOORS:
				if room.grow(WALL + 2.0).intersects(door):
					open.append(door)
		for rect: Rect2 in open:
			var from := Vector2i(floori(rect.position.x / CELL), floori(rect.position.y / CELL))
			var to := Vector2i(ceili(rect.end.x / CELL), ceili(rect.end.y / CELL))
			image.fill_rect(Rect2i(from, to - from), Color(0, 0, 0, 0))
		return ImageTexture.create_from_image(image)

## The sprinklers over the galley and the stores.
class Rain extends Node2D:
	var area := Rect2()
	var _t := 0.0

	func _ready() -> void:
		z_index = 4000

	func _process(delta: float) -> void:
		if visible:
			_t += delta
			queue_redraw()

	func _draw() -> void:
		var drops := int(area.size.x * area.size.y / 900.0)
		for i in drops:
			var x := area.position.x + fmod(float(i) * 37.7, area.size.x)
			var y := area.position.y + fmod(float(i) * 53.3 + _t * 260.0, area.size.y)
			draw_line(Vector2(x, y), Vector2(x - 1, y + 5), Color(0.7, 0.85, 1.0, 0.55), 1.0)
		for i in 10:
			var x := area.position.x + fmod(float(i) * 97.0, area.size.x)
			var y := area.position.y + fmod(float(i) * 71.0, area.size.y)
			var r := 2.0 + fmod(_t * 3.0 + float(i), 1.0) * 4.0
			draw_arc(Vector2(x, y), r, 0.0, TAU, 10, Color(0.7, 0.85, 1.0, 0.4), 1.0)

## The fight on the hall floor, under the catwalk: BugBeard, Hank, Žeravica (and Raja until he
## leaves) against Sevina, Miško and the Samurai, the Shieldmaiden and the Warden. Each figure
## sways about its place and goes at the one across from it; the effects are each one's power:
## Hank's smoke rings, Žeravica's fire, BugBeard's locust cloud, Miško's healing, the
## Shieldmaiden's shield, the swords' arcs. Nobody falls: who wins is not shown.
class HallBrawl extends Node2D:
	const FIGHTERS := {
		"BugBeard": ["bugbeard", Vector2(1052, 300), "Sevina"],
		"Hank": ["hank", Vector2(946, 316), "Samurai"],
		"Žeravica": ["zeravica", Vector2(1176, 318), "Shieldmaiden"],
		"Raja": ["raja", Vector2(1004, 292), "Warden"],
		"Sevina": ["*sevina", Vector2(1052, 372), "BugBeard"],
		"Samurai": ["@samurai", Vector2(918, 384), "Hank"],
		"Warden": ["@warden", Vector2(990, 396), "Raja"],
		"Shieldmaiden": ["@shieldmaiden", Vector2(1172, 390), "Žeravica"],
		"Miško": ["*misko", Vector2(1080, 446), "Sevina"],
	}
	var escape: CruiserEscape
	var raja_left := false
	var _nodes: Dictionary = {}
	var _fx: Array = []
	var _t := 0.0
	var _next_fx := 0.5
	var _flames: Array[Vector2] = []
	var _rng := RandomNumberGenerator.new()
	var _raja_off := false

	func _ready() -> void:
		z_index = 0
		_rng.seed = 23
		for who: String in FIGHTERS:
			var art: String = FIGHTERS[who][0]
			var path := ""
			if art == "*sevina":
				path = CruiserBrig.SEVINA_ART
			elif art == "*misko":
				path = CruiserEscape.MISKO_ART
			elif art.begins_with("@"):
				path = CruiserEscape.ADMIN_ART % art.substr(1)
			else:
				path = CruiserEscape.ART % art
			var node := Node2D.new()
			node.name = who
			var sprite := Sprite2D.new()
			sprite.texture = load(path)
			sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			sprite.position.y = -sprite.texture.get_height() * 0.5 + 2.0
			sprite.flip_h = Vector2(FIGHTERS[who][1]).y > 340.0
			node.add_child(sprite)
			add_child(node)
			_nodes[who] = node
		for i in 7:
			_flames.append(Vector2(1180 + i * 16, 330 + i * 60 + (i % 2) * 8))
		var fx := Effects.new()
		fx.brawl = self
		fx.name = "Effects"
		add_child(fx)

	func figure(who: String) -> Node2D:
		var node: Node2D = _nodes.get(who)
		return node if node != null and node.is_visible_in_tree() else null

	func send_raja_off() -> void:
		var node: Node2D = _nodes["Raja"]
		_raja_off = true
		var tween := node.create_tween()
		tween.tween_property(node, "position", Vector2(1290, 330), 0.9)
		tween.tween_property(node, "position", Vector2(1300, 764), 1.2)
		tween.tween_callback(func() -> void:
			raja_left = true
			node.visible = false)

	func burst(kind: String) -> void:
		match kind:
			"smoke":
				_add("ring", _home("Hank") + Vector2(0, -16), 1.4)
			"fire":
				for i in 5:
					_add("fire", _home("Žeravica") + Vector2(-20 + i * 10, -10 + (i % 2) * 8), 1.0)
			"swarm":
				_add("swarm", _home("BugBeard") + Vector2(0, 40), 2.0)

	func _home(who: String) -> Vector2:
		return Vector2(FIGHTERS[who][1])

	func _add(kind: String, where: Vector2, seconds: float) -> void:
		_fx.append({"kind": kind, "at": where, "left": seconds, "full": seconds})

	func _process(delta: float) -> void:
		if not visible:
			return
		_t += delta
		var i := 0
		for who: String in _nodes:
			var node: Node2D = _nodes[who]
			if who == "Raja":
				if raja_left:
					node.visible = false
					continue
				if _raja_off:
					continue
			var home := _home(who)
			var foe := _home(String(FIGHTERS[who][2]))
			var toward := (foe - home).normalized()
			var lunge := maxf(0.0, sin(_t * 2.1 + float(i) * 1.7)) * 10.0
			var sway := Vector2(sin(_t * 1.3 + float(i)) * 6.0, cos(_t * 1.1 + float(i) * 0.6) * 3.0)
			node.position = (home + sway + toward * lunge).round()
			node.visible = true
			if node.get_child_count() > 0:
				(node.get_child(0) as Sprite2D).flip_h = foe.x < home.x
			node.z_index = 100 + int(node.position.y + global_position.y)
			i += 1
		for entry: Dictionary in _fx.duplicate():
			entry["left"] = float(entry["left"]) - delta
			if float(entry["left"]) <= 0.0:
				_fx.erase(entry)
		_next_fx -= delta
		if _next_fx <= 0.0:
			_next_fx = _rng.randf_range(0.35, 0.8)
			var pick := _rng.randi_range(0, 5)
			match pick:
				0: _add("ring", _home("Hank") + Vector2(_rng.randf_range(-8, 8), -16), 1.4)
				1: _add("fire", _home("Žeravica") + Vector2(_rng.randf_range(-18, 18), _rng.randf_range(-14, 10)), 0.9)
				2: _add("swarm", _home("BugBeard") + Vector2(0, 36), 1.8)
				3: _add("heal", _home("Sevina") + Vector2(0, -20), 0.8)
				4: _add("shield", _home("Shieldmaiden") + Vector2(0, -14), 0.6)
				_:
					var pairs := [["Samurai", "Hank"], ["Sevina", "BugBeard"], ["Warden", "Hank"]]
					var pair: Array = pairs[_rng.randi_range(0, pairs.size() - 1)]
					_add("slash", (_home(String(pair[0])) + _home(String(pair[1]))) * 0.5 + Vector2(0, -14), 0.3)

	class Effects extends Node2D:
		var brawl: HallBrawl

		func _ready() -> void:
			z_as_relative = false
			z_index = 3500

		func _process(_delta: float) -> void:
			queue_redraw()

		func _draw() -> void:
			var t := brawl._t
			for spot in brawl._flames:
				var flick := roundf(sin(t * 9.0 + spot.x) * 1.5)
				draw_colored_polygon(PackedVector2Array([spot + Vector2(-4, 0), spot + Vector2(0, -9 - flick), spot + Vector2(4, 0)]), Color("ff9a3c"))
				draw_colored_polygon(PackedVector2Array([spot + Vector2(-2, 0), spot + Vector2(0, -5 - flick), spot + Vector2(2, 0)]), Color("ffe680"))
			for entry: Dictionary in brawl._fx:
				var share := 1.0 - float(entry["left"]) / float(entry["full"])
				var where: Vector2 = entry["at"]
				match String(entry["kind"]):
					"ring":
						var r := 6.0 + share * 26.0
						draw_arc(where + Vector2(share * 30.0, -share * 10.0), r, 0.0, TAU, 24, Color(0.85, 0.85, 0.9, 1.0 - share), 2.0)
					"fire":
						var r := 3.0 + share * 7.0
						draw_circle(where + Vector2(0, -share * 12.0), r, Color(1.0, 0.55, 0.15, 1.0 - share))
						draw_circle(where + Vector2(0, -share * 12.0), r * 0.5, Color(1.0, 0.95, 0.6, 1.0 - share))
					"swarm":
						for k in 26:
							var angle := float(k) * 2.4 + t * (1.5 + float(k % 3) * 0.4)
							var spread := 10.0 + share * 30.0 + float(k % 5) * 3.0
							var bug := where + Vector2(cos(angle), sin(angle) * 0.6) * spread
							draw_rect(Rect2(bug.round(), Vector2(2, 2)), Color(0.24, 0.32, 0.16, 1.0 - share * 0.6))
					"heal":
						var up := where + Vector2(0, -share * 14.0)
						draw_rect(Rect2(up + Vector2(-1, -3), Vector2(2, 6)), Color(0.4, 1.0, 0.5, 1.0 - share))
						draw_rect(Rect2(up + Vector2(-3, -1), Vector2(6, 2)), Color(0.4, 1.0, 0.5, 1.0 - share))
					"shield":
						draw_arc(where, 14.0, PI * 0.9, PI * 2.1, 14, Color(0.55, 0.75, 1.0, 1.0 - share), 2.0)
					"slash":
						draw_arc(where, 12.0, -PI * 0.2 + share * PI, PI * 0.5 + share * PI, 10, Color(1, 1, 1, 1.0 - share), 2.0)
