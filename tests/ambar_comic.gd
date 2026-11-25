extends "res://tests/ambar_smoke.gd"

## Runs the Ambar smoke test and saves screenshots for the Ambar comic at
## chosen checks. Needs a display (xvfb-run) and AMBAR_COMIC_DIR.
##
## Each picture is drawn on the spot with RenderingServer.force_draw, from a
## camera of its own placed over the action, so it shows the world exactly as
## it is when the check runs. Next to each PNG goes a JSON file with the
## screen positions of the named people, for the speech bubble tails.
##
## The game's own camera is not used because on Ambar it stays on the body it
## was last moved to: _apply_mc_away puts it on Opto in the ballroom, and
## party.select(0) afterwards does not bring it back (AmbarWorld has no
## _camera_on), so from the cap walk on it shows the city edge nearest the
## ballroom slot instead of the MC.

## Check message (start of it) -> [label, what to centre on].
## Centre: "mc" the body the player is in, "cap2" the cap Nikola falls
## through, or a name from _people().
## A [name, name] pair centres between the two.
const SHOTS := {
	"Julius meets the Lastans": ["01_julius", ["mc", "Julius"]],
	"the hackers take damage": ["02_market", "mc"],
	"Luster fires his bolts": ["03_luster", ["mc", "Luster"]],
	"four pink copies of his ring": ["03b_luster_pink", ["mc", "Luster"]],
	"Ruff's chain catches someone": ["04_eastgate", "mc"],
	"a second wave comes down the stairs": ["05_hall", "mc"],
	"five palace guards wait in the hall": ["05a_hall", "mc"],
	"the cook is Colonel Pjeskers": ["06_kitchen_reveal", ["mc", "Pjeskers"]],
	"then the stove goes off": ["06b_kitchen_stove", "mc"],
	"he bats an arrow straight back": ["06c_kitchen_bat", ["mc", "Pjeskers"]],
	"Sandro and Fidger lie dead": ["07a_gallery_dead", "mc"],
	"Pumpoo sprays ice on the floor": ["07_gallery_ice", ["mc", "Pumpoo"]],
	"after walking over ice his wet footprints": ["07b_gallery_prints", ["mc", "Cena"]],
	"Julius, Flasta and Pumpoo have their say": ["08_ballroom_meet", ["mc", "Julius"]],
	"Nikola carries the MC into the wall": ["08b_wall", "Nikola"],
	"Opto keeps behind Donat": ["09_ballroom_fight", ["mc", "Flasta"]],
	"her pink echo hits": ["09b_echo", ["mc", "Flasta"]],
	"then her second form": ["09c_flasta_rage", ["mc", "Flasta"]],
	"after the ballroom Nikola has the MC": ["10_caps_roko", ["mc", "Nikola"]],
	"a red line shows his swoop": ["10b_swoop", ["mc", "Nikola"]],
	"and a red ring his dive": ["10c_dive", ["mc", "Nikola"]],
	"he walks up and punches the MC": ["10d_punch", ["mc", "Nikola"]],
	"and tears a piece out of it": ["10e_bite", "mc"],
	"the next smash knocks out a whole cap": ["10f_smash", "mc"],
	"at low health Nikola throws the MC": ["10g_throw", "mc"],
	"the MC falls into the market": ["10h_melons", "mc"],
	"Davor comes into the market": ["11_davor_comes", ["mc", "Davor"]],
	"he flies": ["11b_flies", ["mc", "Nikola"]],
	"a dive smashes a stall flat": ["11c_stall", "mc"],
	"a body thrown into a house knocks a hole": ["11d_hole", "mc"],
	"Nikola pulls a whole house out of the ground": ["11e_lift", "Nikola"],
	"he rips up a stall or a house and throws it": ["11f_throw", ["mc", "Nikola"]],
	"at half the fight stops": ["12_julius_steps", ["mc", "Julius"]],
	"Julius stands in the market": ["12b_julius_market", ["mc", "Julius"]],
	"the ground glitches under the MC and sets into gold": ["12c_gold", ["mc", "Julius"]],
	"then Davor fights Nikola alone": ["13_davor_alone", ["Davor", "Nikola"]],
	"Davor goes down, and Julius knows him": ["13b_davor_down", ["Davor", "Julius"]],
	"the MC breaks out of the gold into the air": ["14_breakout", ["mc", "Julius"]],
	"Julius kills Davor, and the air fight starts": ["14b_air_start", "mc"],
	"Nikola is in the air": ["15_air", ["mc", "Nikola"]],
	"at a quarter he pulls back over the caps": ["15b_air_caps", "Nikola"],
	"at the end he falls": ["16_falls", "Nikola"],
	"through the cap under him": ["16b_through", "Nikola"],
	"Nikola is beaten": ["16c_beaten", "cap2"],
	"and the MC is on the ground again": ["16d_cap_hole", "cap2"],
	"Davor lies in the market after Nikola falls": ["17_body", ["mc", "DavorBody"]],
	"by Davor the MC finds the Banishing arrow": ["17b_arrow", ["mc", "DavorBody"]],
	"Julius comes back": ["18_julius_back", ["mc", "Julius"]],
	"he pins the MC with the ground glitch": ["18b_pinned", ["mc", "Julius"]],
	"Julius dares the MC to shoot": ["18c_dare", ["mc", "Julius"]],
	"the MC pushes the arrow into the cobbles": ["19_push", ["mc", "Julius"]],
	"it comes up under Julius's feet": ["20_under", ["mc", "Julius"]],
	"the MC's streak stays on the street": ["20b_streak", ["mc", "Julius"]],
	"Julius is erased": ["21_erased", "mc"],
	"the MC is free, and Julius is gone for good": ["21b_free", "mc"],
}

var _dir := ""
var _taken := {}

func _ready() -> void:
	_dir = OS.get_environment("AMBAR_COMIC_DIR")
	super._ready()

func _check(ok: bool, message: String) -> void:
	if not _dir.is_empty() and world != null and is_instance_valid(world):
		for key: String in SHOTS:
			if message.begins_with(key) and not _taken.has(key):
				_taken[key] = true
				var shot: Array = SHOTS[key]
				_grab(String(shot[0]), shot[1])
	super._check(ok, message)

## The smoke test's own captures (the ending) go through here too.
func _capture(label: String) -> void:
	if not _dir.is_empty():
		_grab("x_" + label, ["mc", "Julius"])

func _people() -> Dictionary:
	var people := {}
	if not is_instance_valid(world):
		return people
	people["MC"] = world.player
	if is_instance_valid(world.party_davor):
		people["Davor"] = world.party_davor
	if is_instance_valid(world.party_donat):
		people["Donat"] = world.party_donat
	if is_instance_valid(world.party_opto):
		people["Opto"] = world.party_opto
	if is_instance_valid(world.julius) and world.julius.visible:
		people["Julius"] = world.julius
	if is_instance_valid(world._julius_figure):
		people["Julius"] = world._julius_figure
	if is_instance_valid(world._davor_body):
		people["DavorBody"] = world._davor_body
	if is_instance_valid(world.cook) and world.cook.visible:
		people["Pjeskers"] = world.cook
	for cast_name: String in world._ballroom_cast:
		var figure := world._ballroom_cast[cast_name] as Node2D
		if is_instance_valid(figure) and figure.visible:
			people[cast_name] = figure
	for turtle in world.turtles:
		if is_instance_valid(turtle):
			people[String(AmbarWorld.TURTLE_NAMES.get(turtle.kind(), turtle.kind()))] = turtle
	for kind: String in world.turtle_staff:
		var staff := world.turtle_staff[kind] as Node2D
		var turtle_name := String(AmbarWorld.TURTLE_NAMES.get(kind, kind))
		if is_instance_valid(staff) and staff.visible and not people.has(turtle_name):
			people[turtle_name] = staff
	var counts := {}
	for foe in world.foes:
		if not is_instance_valid(foe):
			continue
		var foe_name := String(foe.enemy_id)
		if foe is FlastaBoss:
			foe_name = "Flasta"
		elif foe is PjeskersBoss:
			foe_name = "Pjeskers"
		elif foe is CenaBoss:
			foe_name = "Cena"
		elif foe is NikolaBoss:
			foe_name = "Nikola"
		elif foe_name == "parrot_luster":
			foe_name = "Luster"
		elif foe_name == "parrot_puffa":
			foe_name = "Puffa"
		elif foe_name == "parrot_ruff":
			foe_name = "Ruff"
		if people.has(foe_name):
			counts[foe_name] = int(counts.get(foe_name, 1)) + 1
			foe_name += "_%d" % counts[foe_name]
		people[foe_name] = foe
	return people

func _centre(what: Variant, people: Dictionary) -> Vector2:
	var names: Array = what if what is Array else [what]
	var sum := Vector2.ZERO
	var n := 0
	for who: String in names:
		if who == "cap2":
			sum += world.cap_centre(2)
			n += 1
			continue
		var node: Node2D = world.controlled_actor() if who == "mc" else people.get(who, null)
		if node != null and is_instance_valid(node):
			sum += node.global_position
			n += 1
	if n == 0:
		return world.controlled_actor().global_position
	return sum / n + Vector2(0, -16)

## Draws the frame now from a camera over `what` and saves it with its JSON.
func _grab(label: String, what: Variant) -> void:
	var viewport := get_viewport()
	var people := _people()
	var at := _centre(what, people)
	var old := viewport.get_camera_2d()
	var game_camera_parent := str(old.get_parent().name) if old != null and old.get_parent() != null else ""
	var game_camera_at := [roundi(old.get_screen_center_position().x), roundi(old.get_screen_center_position().y)] if old != null else []
	var area_id: String = world.area(at)
	var rect: Rect2 = world.area_rects[area_id] if world.area_rects.has(area_id) else AmbarWorld.OUTSIDE_RECT
	var ui_was_visible := ui.visible
	ui.visible = false
	var spots_by_zoom := {}
	for zoom: float in [1.0, 2.0]:
		var camera := Camera2D.new()
		camera.position_smoothing_enabled = false
		camera.zoom = Vector2(zoom, zoom)
		var view := viewport.get_visible_rect().size / camera.zoom
		var grow := Vector2(maxf(0.0, view.x - rect.size.x), maxf(0.0, view.y - rect.size.y)) / 2.0
		camera.limit_left = int(rect.position.x - grow.x)
		camera.limit_right = int(rect.end.x + grow.x)
		camera.limit_top = int(rect.position.y - grow.y)
		camera.limit_bottom = int(rect.end.y + grow.y)
		world.add_child(camera)
		camera.global_position = at
		camera.make_current()
		camera.reset_smoothing()
		camera.force_update_scroll()
		RenderingServer.force_draw(false)
		var image := viewport.get_texture().get_image()
		var suffix := "_z%d" % int(zoom)
		image.save_png(_dir.path_join(label + suffix + ".png"))
		var scale := Vector2(image.get_width(), image.get_height()) / viewport.get_visible_rect().size
		var spots := {}
		for who: String in people:
			var node := people[who] as Node2D
			if node.visible or who == "MC":
				var p := node.get_global_transform_with_canvas() * _foot(node) * scale
				spots[who] = [roundi(p.x), roundi(p.y), node.visible]
		spots_by_zoom[suffix] = spots
		world.remove_child(camera)
		camera.queue_free()
	ui.visible = ui_was_visible
	if old != null:
		old.make_current()
		old.force_update_scroll()
	var line := {}
	if ui.scene_playing() and ui._scene_index >= 0 and ui._scene_index < ui._scene_lines.size():
		var current: Dictionary = ui._scene_lines[ui._scene_index]
		line = {"speaker": current.get("speaker", ""), "text": current.get("text", "")}
	var meta := {
		"label": label,
		"area": area_id,
		"people": spots_by_zoom,
		"line": line,
		"scene": _scene_texts() if ui.scene_playing() else "",
		"game_camera_parent": game_camera_parent,
		"game_camera_at": game_camera_at,
		"mc_at": [roundi(world.player.global_position.x), roundi(world.player.global_position.y)],
	}
	var file := FileAccess.open(_dir.path_join(label + ".json"), FileAccess.WRITE)
	file.store_string(JSON.stringify(meta, "  "))
	file.close()
	print("COMIC shot %s at %s (%s)" % [label, at, area_id])

## Where `node` stands, in its own space: story figures are Sprite2Ds drawn
## from their top-left corner, so their feet are at the bottom middle.
func _foot(node: Node2D) -> Vector2:
	var sprite := node as Sprite2D
	if sprite == null or sprite.centered or sprite.texture == null:
		return Vector2.ZERO
	return sprite.offset + Vector2(sprite.texture.get_width() * 0.5, sprite.texture.get_height() - 2)
