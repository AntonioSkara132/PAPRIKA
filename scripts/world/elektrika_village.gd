extends Node2D

const Route := preload("res://scripts/world/elektrika_route.gd")
const SIDE := preload("res://assets/art/oliver/tram.png")
const END := preload("res://assets/art/oliver/tram_end.png")
const NAMES := ["Fields", "Glasshouses", "Forge", "Turbine Hall", "Market"]
const TITLES := {"town":"ALDERSTREAM", "lab":"RESEARCH GREENHOUSES", "smith":"COPPERCOIL FORGE"}
const GOLD := Color("ffcc73")
const COPPER := Color("dd8343")
const TIMBER := Color("72493c")
const WATER := Color("defff5")
var world: Node
var tram := Sprite2D.new()
var wagon := Sprite2D.new()
var time := 0.0
var segment := 0
var wait := 1.0
var riding := false
var bell := AudioStreamPlayer2D.new()

func setup(host: Node) -> void:
	world = host
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tram.texture = SIDE
	tram.position = Route.TRACK[0]
	tram.offset.y = -19
	wagon.texture = preload("res://assets/art/oliver/cultivator.png")
	add_child(tram)
	add_child(wagon)
	tram.add_child(bell)
	bell.stream = preload("res://assets/art/oliver/tram_bell.wav")
	bell.max_distance = 185
	bell.volume_db = -8
	world._spot("town_bridge", "Cross to Alderstream", "", travel.bind("town", "town_entry"))
	world._spot("meadow", "Back to the landing meadow", "", travel.bind("elektrika", "town_bridge"))
	for door in ["lab_door", "west_door"]:
		world._spot(door, "Visit the greenhouses", "", travel.bind("lab", "lab_entry"))
	world._spot("smith_door", "Enter Coppercoil forge", "", travel.bind("smith", "smith_entry"))
	for room in ["lab", "smith"]:
		world._spot(room + "_exit", "Outside", "", travel.bind("town", room + "_door"))
	for i in Route.STOPS.size():
		world._spot("tram_%d" % Route.STOPS[i], "Ride to " + NAMES[(i+1)%NAMES.size()], "", board.bind(i))
	shop("baker", 4, "north_food", "Orchard bakery")
	shop("tailor", 5, "elektrika_clothing", "Reed & Thread")
	shop("smith_shop", 1, "elektrika_forge", "Coppercoil forge")
	world._spot("farmer", "Talk to the farmer", "oliver/local_0", world._say.bind([
		["You", "On Paprika they gave me a hoe. I did a whole field by hand."],
		["Farmer", "I used to do that too. Then my daughter brought home her school project."],
		["You", "The wagon?"], ["Farmer", "Just the little rake on the back. We built the rest together."]]))
	talk("keeper", 4, "Station keeper", "One dynamo runs the tram. The other charges the field wagons. When the river runs low, the ridge mills take over.")
	talk("botanist", 1, "Reed-Bell teacher", "Hear the reeds? Our first years can tell you when to bring the washing in. Usually before I can.")
	talk("mechanic", 2, "Turbine Hall student", "Your pilot called. We've pointed the school aerial at the cruiser. I'll stay here and listen.")
	talk("swimmer", 3, "Swimmer", "See the line of floats? Stay on this side. Beyond it the current will take your shoes.")
	talk("gardener", 4, "Gardener", "I plant a blue seed by every bend in the path. Makes the walk home after dark a bit easier.")
	talk("pupil", 5, "Pupil", "The water in the fountain comes from a spring under the square. I checked. We put beet juice in the millrace.")
	talk("driver", 2, "Conductor", "Look for the green T. The tram goes round and round, and you never have to pay.")
	talk("drink", -1, "Drinking fountain", "Cold spring water. You cup your hands under the spout and take a long drink.")
	talk("lab_loft", 4, "Researcher", "Watch the chain when the wind picks up. It lifts the glass so the seedlings don't cook.")
	talk("smith_loft", 3, "Apprentice", "I drew those gears. The big one slows the wheel down so the smith can turn the iron between blows.")
	talk("plant_0", -1, "Chime-reed", "Each hanging bell has a different pitch. A rising wind plays the smallest ones first.")
	talk("plant_1", -1, "Aqualume", "Fine roots catch river silt. Above the clean water, a single blue seed shines.")
	talk("plant_2", -1, "Coppercoil", "The curled leaves collect static. A blue ring lights up just before a storm.")

func talk(id: String, art: int, title: String, text: String) -> void:
	var prompt := "Talk to the " + title.to_lower() if art >= 0 else title
	world._spot(id, prompt, "oliver/local_%d" % art if art >= 0 else "", world._say.bind([[title, text]]))

func shop(id: String, art: int, service: String, title: String) -> void:
	world._spot(id, title, "oliver/local_%d" % art, func() -> void: world._ui().open_service(service, title))

func travel(room: String, point: String) -> void:
	world._place(room, world.markers[point])
	world._checkpoint(world.LANDED)

func enter(room: String) -> void:
	if riding:
		riding = false
		world.player.show()
		world.player.set_physics_process(true)
		world.player.set_process_unhandled_input(true)
	visible = TITLES.has(room)
	if visible:
		position = world.markers[room + "_rect_origin"]
	if room == "town":
		position.y += 96
	tram.visible = room == "town"
	wagon.visible = tram.visible

func board(index: int) -> void:
	if riding:
		return
	# The player waits at the sign. Keep their saved feet on the platform during the ride.
	segment = Route.STOPS[index]
	tram.position = Route.TRACK[segment]
	wait = 0.45
	riding = true
	world.player.set_physics_process(false)
	world.player.set_process_unhandled_input(false)
	world.player.hide()
	world._ui().set_interaction_prompt("")
	world._ui().refresh_location()

func _process(delta: float) -> void:
	if not visible:
		return
	time += delta
	queue_redraw()
	if not tram.visible:
		return
	wagon.position = Vector2(433 + pingpong(time * 46, 351), 664 + sin(time*19))
	wagon.flip_h = fmod(time*46,702) > 351
	var target: Vector2 = Route.TRACK[segment+1]
	var dir := tram.position.direction_to(target)
	tram.texture = END if absf(dir.y) > absf(dir.x) else SIDE
	if wait > 0:
		wait -= delta
		if wait <= 0:
			bell.play()
	else:
		tram.position = tram.position.move_toward(target, delta * (143 if riding else 76))
		if tram.position == target:
			segment = (segment+1) % (Route.TRACK.size()-1)
			if segment in Route.STOPS:
				wait = 1.5
				if riding:
					travel("town", "tram_%d" % segment)
	tram.z_index = 104 + int(tram.global_position.y)
	if riding:
		var half: Vector2 = world.get_viewport_rect().size / world._camera.zoom / 2
		var bounds: Rect2 = world._rect("town")
		world._camera.offset = tram.global_position.clamp(bounds.position+half, bounds.end-half) - world.player.position
	else:
		world._camera.offset = Vector2.ZERO

func wheel(at: Vector2, radius: float, speed: float, sails := false) -> void:
	var count := 4 if sails else 12
	for i in count:
		var axis := Vector2.from_angle(time*speed + TAU*i/count)
		var tip := at + axis*radius
		draw_line(at, tip, TIMBER, 4)
		draw_line(at, tip, COPPER, 2)
		if sails:
			var side := axis.orthogonal()*6
			var root := at + axis*9
			draw_colored_polygon(PackedVector2Array([root,tip,tip+side,root+side]), GOLD)
			for k in range(10,int(radius),5):
				var p := at + axis*k
				draw_line(p,p+side,TIMBER)
	draw_circle(at, 5, TIMBER)
	draw_circle(at, 3, GOLD)

func _draw() -> void:
	match world.area:
		"town":
			for base in Route.MILLS:
				wheel(base-Vector2(0,55), 33, .71, true)
			for hub in [Vector2(159,334), Vector2(740,322)]:
				wheel(hub, 23, 1.1, true)
			wheel(Vector2(504,145),30,.8)
			wheel(Vector2(162,66),11,2.4)
			wheel(Vector2(203,66),11,-2.4)
			for i in 23:
				var p := Vector2(79+i*13%39,23+fmod(i*29+time*75,65))
				draw_line(p,p+Vector2(0,7),WATER)
			for x in range(433,785,8):
				var planted := (x < wagon.position.x) != wagon.flip_h
				var p := Vector2(x,676)
				if planted:
					draw_polyline(PackedVector2Array([p+Vector2(-3,-5),p,p+Vector2(3,-4)]),Color("aacf54"),2)
				else:
					draw_line(p,p+Vector2(4,1),COPPER)
			for x in [110,198]:
				var p := Vector2(x, 176 if x==110 else 162)
				var end := p+Vector2(10,-6-5*sin(time))
				draw_line(p-Vector2(10,0),end,TIMBER,3)
				for k in range(0,18,3):
					draw_circle(end+Vector2(0,k),1,GOLD)
		"smith":
			wheel(Vector2(59,157),25,2)
			var y := 152 - absf(sin(time*3))*21
			draw_line(Vector2(63,157),Vector2(128,y),COPPER,5)
			draw_rect(Rect2(119,y-4,19,18),TIMBER)
			draw_rect(Rect2(119,y+10,19,4),GOLD)
		"lab":
			for x in [70,148,226]:
				var p := Vector2(x,132)
				draw_line(p,p+Vector2(0,10),COPPER,3)
				for j in 9:
					var t := fmod(time*1.7+j*.11,1)
					draw_circle(p+Vector2(24*t*sin(time*4-t),10+27*t*t),1,WATER)
