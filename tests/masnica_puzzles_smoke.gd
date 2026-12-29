extends SceneTree

## MasnicaPuzzles: every stored puzzle of both kinds has the answer it promises. Prints a few to read. Run: godot --headless -s tests/masnica_puzzles_smoke.gd

func _init() -> void:
	var bad := 0
	var names := ["red", "blue", "green", "yellow", "purple", "white"]
	var spread := {}
	var counts := MasnicaPuzzles.pool("count")
	for n in counts.size():
		var p: Dictionary = counts[n]
		spread[p["answer"]] = int(spread.get(p["answer"], 0)) + 1
		if MasnicaPuzzles.count_answers(p["tags"], p["k"]) != [p["answer"]]:
			bad += 1
		if n < 3:
			print("k=%d answer=%s" % [p["k"], names[p["answer"]]])
			for i in 5:
				print("   %s: %s" % [names[i], MasnicaPuzzles.says(p["tags"][i], names)])
	print("count puzzles: %d, %d bad, answers %s" % [counts.size(), bad, spread])
	spread = {}
	var ribbon := MasnicaPuzzles.pool("ribbon")
	for n in ribbon.size():
		var p: Dictionary = ribbon[n]
		spread[p["answer"]] = int(spread.get(p["answer"], 0)) + 1
		var left: Array = p["left"]
		if left.size() != 2 or not left.has(p["answer"]) or MasnicaPuzzles.ribbon_answers(p["tags"], p["ribbons"]).filter(func(at: int) -> bool: return not left.has(at)).size() > 0:
			bad += 1
		for x: int in left:
			if MasnicaPuzzles.decides("inside", x, p["tags"], p["ribbons"]) or not MasnicaPuzzles.decides("other", x, p["tags"], p["ribbons"]):
				bad += 1
			# "Would the other ribbon say he's inside you?" is always answered with the opposite.
			if MasnicaPuzzles.answer("other", x, p["answer"], p["honest"], p["ribbons"]) == (x == p["answer"]):
				bad += 1
		if n < 3:
			print("ribbons %s left=%s answer=%s honest=%s" % [p["ribbons"], left, p["answer"], p["honest"]])
			for i in 6:
				print("   %s: %s" % [names[i], MasnicaPuzzles.says(p["tags"][i], names)])
	print("ribbon puzzles: %d, %d bad in all, answers %s" % [ribbon.size(), bad, spread])
	quit(1 if bad > 0 else 0)
