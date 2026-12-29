extends Node

const NpcEncyclopedia = preload("res://scripts/data/npc_encyclopedia.gd")

var checks := 0
var failures := 0

func _ready() -> void:
	call_deferred("_run")

func check(value: bool, description: String) -> void:
	checks += 1
	if not value:
		failures += 1
		printerr("FAIL: " + description)

func _run() -> void:
	var entries := NpcEncyclopedia.entries()
	var ids := {}
	for entry in entries:
		var id: String = entry["id"]
		var listing := "%s in %s" % [id, entry["category"]]
		check(not ids.has(listing), "Duplicate entry " + listing)
		ids[listing] = true
		ids[id] = true
		check(ResourceLoader.exists(entry["image"]), "Missing image " + id)
		check(not String(entry["intro"]).is_empty(), "Missing introduction " + id)
		check(NpcEncyclopedia.CATEGORIES.has(entry["category"]), "Unknown category " + id)
		check(not NpcEncyclopedia.stats(entry).is_empty(), "Missing facts " + id)
	# Ruff's decoy is described in Ruff's entry, Two-Tone's copies in Two-Tone's
	# and Donat's duel in Donat's.
	for enemy_id in GameData.ENEMIES:
		check(ids.has(enemy_id) or enemy_id in ["bandit", "camp_bandit", "parrot_ruff_decoy", "donat_duel", "martin_admin", "ledomat_two_tone_copy",
				# The KUD in the council-room fight: the person entries (Malko, Bojko, Štipki, Olgra) describe them.
				"kud_malko", "kud_bojko", "kud_stipki", "kud_olgra",
				# The flagship (FlagshipWorld): Sevina's, Miško's and Dvornik's person entries
				# describe their fights there; the Breecian soldiers fight on the player's side.
				"boss_sevina", "admin_misko", "flagship_dvornik", "flagship_breecian",
				# The storm of the school: the person entries describe Bojko and Štipki. Greblo's copy
				# and Raja on the cruiser are in Greblo's and Raja's entries. Mašnica's fight and her
				# presents are left out of the page so that it gives nothing away.
				"storm_bojko", "storm_stipki", "greblo_double", "raja_tiger", "masnica_boss", "gift_snapper"], "Missing hostile " + enemy_id)
	for id in ["donat", "kreso", "fishbowl", "floppy", "fivecap", "plug", "bonbon", "martin", "voice_in_the_dark", "otpornik_foreman", "klara_rog", "opto", "dalibor", "skamp_villager", "bavarin_villager", "touch_bugbeard", "masnica", "kroon", "joost", "touch_master", "touch_smith"]:
		check(ids.has(id), "Missing person " + id)
	check(NpcEncyclopedia.subgroups("Julius Organization").has("Purple Parrots"), "Purple Parrots under Julius")
	check(_find(entries, "julius")["category"] == "Julius Organization" and _find(entries, "julius")["subgroup"] == "Julius" and NpcEncyclopedia.subgroups("Julius Organization")[0] == "Julius", "Julius heads his own organisation's list")
	check(String(_find(entries, "julius")["intro"]).contains("offer stays open"), "Julius's entry tells of his offer on Skamp")
	check(NpcEncyclopedia.subgroups("Sea of Propuh").has("Purple Parrots"), "Purple Parrots also in the Sea of Propuh")
	check(NpcEncyclopedia.subgroups("Sea of Propuh").has("Bordeu Kiwis"), "Bordeu Kiwis in the Sea of Propuh")
	check(_find(entries, "opto")["subgroup"] == "Companions" and NpcEncyclopedia.stats(_find(entries, "opto")).contains("Health 120"), "Opto is a companion with 120 health")
	check(NpcEncyclopedia.stats(_find(entries, "opto")).contains("Small Ring 14 damage") and NpcEncyclopedia.stats(_find(entries, "opto")).contains("Golden Armor: armor 10 for 6 s") and String(_find(entries, "opto")["intro"]).contains("C Golden Armor"), "Opto's entry lists his trained powers and keys")
	check(["donat", "davor", "opto"].all(func(id: String) -> bool: return NpcEncyclopedia.stats(_find(entries, id)).contains("food revives him")), "Donat's, Davor's and Opto's entries say food gets them up")
	check(NpcEncyclopedia.subgroups("Sea of Propuh").has("Skamp") and String(_find(entries, "dalibor")["intro"]).contains("official of the Old Republic") and not String(_find(entries, "dalibor")["intro"]).contains("Admin"), "Dalibor is listed under Skamp as a Republic official")
	check(NpcEncyclopedia.stats(_find(entries, "kiwi_burrow")).contains("Level 12") and NpcEncyclopedia.stats(_find(entries, "kiwi_burrow")).contains("Reward 160"), "Burrow's stats: level 12, reward 160")
	check(String(_find(entries, "kiwi_flaps")["intro"]).contains("from 14 damage for the first to 22"), "Flaps' entry gives his combo numbers")
	var listed_hackers := {}
	for entry in entries:
		if entry["category"] == "Other hostiles" and entry["subgroup"] == "Hackers":
			listed_hackers[entry["id"]] = true
	for id in ["hacker", "phase_hacker", "void_hacker", "hacker_trooper", "roko", "parrot_puffa", "parrot_ruff", "parrot_luster", "kiwi_scoot", "kiwi_snoot", "kiwi_burrow", "kiwi_flaps", "julius", "donat", "fishbowl", "floppy", "fivecap", "plug", "bonbon", "ky_valach"]:
		check(listed_hackers.has(id), "Hacker listed under Other hostiles, Hackers: " + id)
	check(_find(entries, "donat")["category"] == "Allies", "Donat keeps his own entry under Allies")
	check(_find(entries, "klara_rog")["subgroup"] == "Chvarak" and _find(entries, "klara_rog")["category"] == "Cauliflower Confederation", "Klara Rog, the diplomatic ship's pilot, is listed under Chvarak")
	check(NpcEncyclopedia.stats(_find(entries, "hacker")).contains("150 health, 24 damage"), "Chvarak hacker stats")
	check(NpcEncyclopedia.stats(_find(entries, "villager")).contains("Health 12"), "Civilian stats")
	check(NpcEncyclopedia.stats(_find(entries, "councillor")).contains("not defined"), "Undefined civilian combat stats")
	var main: Node2D = load("res://scripts/main.gd").new()
	main._ensure_input_actions()
	check(InputMap.has_action("encyclopedia"), "Shortcut is registered")
	var ui := GameUI.new()
	add_child(ui)
	await get_tree().process_frame
	ui.open_encyclopedia()
	check(ui.modal_overlay.visible, "Encyclopedia opens")
	check(ui._active_service_id == "encyclopedia_categories", "Category page")
	ui._show_encyclopedia_list("Wildlife")
	check(ui._active_service_id == "encyclopedia_list", "List page")
	ui._show_encyclopedia_entry(_find(entries, "wolf"))
	check(ui._active_service_id == "encyclopedia_entry", "Detail page")
	check(ui.modal_content.get_node_or_null("EntryImage") != null, "Detail image")
	ui.close_modal()
	check(not ui.modal_overlay.visible, "Encyclopedia closes")
	var key := InputEventAction.new()
	key.action = "encyclopedia"
	key.pressed = true
	ui._input(key)
	check(ui._active_service_id == "encyclopedia_categories", "Shortcut opens category page")
	ui._input(key)
	check(not ui.modal_overlay.visible, "Shortcut toggles encyclopedia off")
	ui.scene_panel.visible = true
	ui._input(key)
	check(not ui.modal_overlay.visible, "Shortcut does not interrupt dialogue")
	ui.scene_panel.visible = false
	ui.order_bar.visible = true
	ui._input(key)
	check(not ui.modal_overlay.visible, "Shortcut does not interrupt typed orders")
	main.free()
	print("NPC encyclopedia: %d checks, %d failures" % [checks, failures])
	get_tree().quit(0 if failures == 0 else 1)

func _find(entries: Array[Dictionary], id: String) -> Dictionary:
	for entry in entries:
		if entry["id"] == id:
			return entry
	return {}
