extends Node

## Plays every KySummitScenes cutscene against a small fake controller (the
## accessors listed at the top of scripts/world/ky_summit_scenes.gd, with
## plain figures for the people) and a real GameUI whose scene box is clicked
## on every frame. Checks that each scene finishes, that the Oath Seal holds
## Olgra after the arrival and lets her go in the ending, that the Needle hangs
## at ks_ship after low_point, and that the scene-only soldiers and escorts are
## gone by then.

const SCENE_LIMIT := 60.0

## The fake controller: points on a small terrace, figures for the people.
class FakeSummit extends Node2D:
	var world: Node = null
	var people := {}
	var children_list: Array = []
	var mast_cut := false
	const POINTS := {
		"ks_stair_at": Vector2(200, 400), "ks_gregorio": Vector2(400, 150), "ks_pulpit": Vector2(400, 140),
		"ks_throat": Vector2(400, 330), "ks_ship": Vector2(150, 230), "ks_ramp": Vector2(190, 260),
		"ks_kids_knoll": Vector2(170, 300), "ks_mast_cut": Vector2(560, 220), "ks_mast_end": Vector2(230, 290),
		"ks_olgra": Vector2(190, 380), "ks_wait_0": Vector2(190, 400), "ks_wait_1": Vector2(215, 400),
	}

	func _ready() -> void:
		var at := {"mc": Vector2(230, 380), "donat": Vector2(210, 390), "opto": Vector2(250, 390), "olgra": Vector2(190, 380),
			"gregorio": Vector2(400, 150), "malko": Vector2(420, 230), "bojko": Vector2(500, 330), "stipki": Vector2(560, 200)}
		for id: String in at:
			people[id] = _person(id, at[id])
		for k in 4:
			children_list.append(_person("kid%d" % k, Vector2(150 + k * 10, 300)))

	func _person(id: String, at: Vector2) -> Node2D:
		var body := Node2D.new()
		body.name = id
		var sprite := Sprite2D.new()
		sprite.texture = load("res://assets/art/phoenix/soldier_cossack.png") as Texture2D
		body.add_child(sprite)
		add_child(body)
		body.global_position = at
		return body

	func point(id: String) -> Vector2:
		return POINTS.get(id, Vector2(300, 300))

	func actor(id: String) -> Node2D:
		return people.get(id, null)

	func kids() -> Array:
		return children_list

	func cut_mast() -> void:
		mast_cut = true

var ui: GameUI
var ctx: FakeSummit
var failures := 0
var checks := 0
var _done := false

func _ready() -> void:
	call_deferred("_run")

func _process(_delta: float) -> void:
	if ui != null and ui.scene_playing():
		ui.advance_scene()

func _run() -> void:
	ui = GameUI.new()
	add_child(ui)
	ctx = FakeSummit.new()
	add_child(ctx)
	await get_tree().process_frame

	await _play("arrival", KySummitScenes.arrival.bind(ctx))
	_check(OathSeal.holds(ctx.actor("olgra")), "the Oath Seal holds Olgra after the arrival")
	for id: String in ["malko", "bojko", "stipki"]:
		await _play("kud_surrender " + id, KySummitScenes.kud_surrender.bind(ctx, ctx.actor(id)))
	_check(KySummitScenes._kud_id("Štipki") == "stipki", "a KUD id with the š is read as stipki")
	await _play("kud_surrender by id", KySummitScenes.kud_surrender.bind(ctx, "Štipki"))
	await _play("gregorio_steps_in", KySummitScenes.gregorio_steps_in.bind(ctx))
	await _play("stage_two", KySummitScenes.stage_two.bind(ctx))
	_check(ctx.get_node_or_null(KySummitScenes.GLOW_NAME) != null, "stage_two leaves the lava glow")
	await _play("low_point", KySummitScenes.low_point.bind(ctx))
	var needle := KySummitScenes.needle(ctx)
	_check(needle != null and needle.global_position.distance_to(ctx.point("ks_ship")) < 1.0, "the Needle hangs at ks_ship after low_point")
	await _frames(90)
	var leftovers := 0
	for child in ctx.get_children():
		if String(child.name).begins_with("KsSoldier") or String(child.name).begins_with("KsLadder") or String(child.name).begins_with("KsEscort"):
			leftovers += 1
	_check(leftovers == 0, "no soldiers, ladders or escorts left after low_point (%d)" % leftovers)
	await _play("brine_cutter", KySummitScenes.brine_cutter.bind(ctx))
	await _play("ending", KySummitScenes.ending.bind(ctx))
	_check(not OathSeal.holds(ctx.actor("olgra")), "the Oath Seal lets Olgra go in the ending")
	_check(ctx.mast_cut, "the ending cuts the mast")
	var aboard := true
	for kid: Node2D in ctx.kids():
		aboard = aboard and not kid.visible
	_check(aboard, "the children are aboard the Needle")
	_finish()

## Starts the scene and waits for it, at most SCENE_LIMIT seconds.
func _play(label: String, scene: Callable) -> void:
	var state := {"done": false}
	var start := Time.get_ticks_msec()
	var frames := 0
	_run_scene(scene, state)
	while not state["done"] and frames < int(SCENE_LIMIT * 60.0):
		await get_tree().process_frame
		frames += 1
	_check(state["done"], "%s finishes (%d frames)" % [label, frames])
	print("scene %s: %d frames, %d ms" % [label, frames, Time.get_ticks_msec() - start])

func _run_scene(scene: Callable, state: Dictionary) -> void:
	await scene.call()
	state["done"] = true

func _frames(count: int) -> void:
	for k in count:
		await get_tree().process_frame

func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("FAILED: " + what)
	print(("ok   " if ok else "FAIL ") + what)

func _finish() -> void:
	print("ky_summit_scenes_smoke: %d checks, %d failures" % [checks, failures])
	get_tree().quit(1 if failures > 0 else 0)
