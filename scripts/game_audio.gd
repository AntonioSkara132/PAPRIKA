extends Node

const SETTINGS := "user://audio.cfg"
const MUSIC := "Music"
const EFFECTS := "Sound effects"
const CLIPS := {
	"zombie": [preload("res://assets/sfx/voices/zombie_1.wav"), preload("res://assets/sfx/voices/zombie_2.wav")],
	"zombie_down": [preload("res://assets/sfx/voices/zombie_down.wav")],
	"grunt": [preload("res://assets/sfx/voices/grunt_1.wav"), preload("res://assets/sfx/voices/grunt_2.wav")],
	"gasp": [preload("res://assets/sfx/voices/gasp_1.wav"), preload("res://assets/sfx/voices/gasp_2.wav")],
	"wolf": [preload("res://assets/sfx/voices/wolfman.wav")],
	"beast": [preload("res://assets/sfx/voices/ogre1.wav"), preload("res://assets/sfx/voices/ogre2.wav")],
	"snap": [preload("res://assets/sfx/voices/bite-small.wav")],
	"click": [preload("res://assets/sfx/ui/click1.wav")],
	"swing": [preload("res://assets/sfx/weapons/swish_2.wav"), preload("res://assets/sfx/weapons/swish_3.wav"), preload("res://assets/sfx/weapons/swish_4.wav")],
	"bow": [preload("res://assets/sfx/weapons/Bow.wav")],
	"hit": [preload("res://assets/sfx/world/hit_01.ogg"), preload("res://assets/sfx/world/hit_02.ogg")],
	"coin": [preload("res://assets/sfx/rpg/coin.wav"), preload("res://assets/sfx/rpg/coin2.wav")],
	"paper": [preload("res://assets/sfx/world/paper_01.ogg"), preload("res://assets/sfx/world/paper_02.ogg")],
	"engine": [preload("res://assets/sfx/ships/spaceEngineLarge_000.ogg")],
	"launch": [preload("res://assets/sfx/ships/thrusterFire_000.ogg")],
	"chain": [preload("res://assets/sfx/rpg/chainmail1.wav")],
	"blast": [preload("res://assets/sfx/ships/explosionCrunch_001.ogg"), preload("res://assets/sfx/ships/lowFrequency_explosion_000.ogg")],
	"hull": [preload("res://assets/sfx/ships/impactMetal_000.ogg"), preload("res://assets/sfx/ships/impactMetal_002.ogg")],
}
var _settings := ConfigFile.new()
var _rng := RandomNumberGenerator.new()
var _last_sound := {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_settings.load(SETTINGS)
	for channel in [MUSIC, EFFECTS]:
		var index := AudioServer.get_bus_index(channel)
		if index == -1:
			index = AudioServer.bus_count
			AudioServer.add_bus()
			AudioServer.set_bus_name(index, channel)
		AudioServer.set_bus_mute(index, _settings.get_value("mute", channel.replace(" ", "_"), false))

func muted(channel: String) -> bool:
	return AudioServer.is_bus_mute(AudioServer.get_bus_index(channel))

func bind_option(button: Button, channel: String) -> void:
	button.name = channel.replace(" ", "") + "Toggle"
	button.text = _label(channel)
	button.pressed.connect(func() -> void:
		var mute := not muted(channel)
		AudioServer.set_bus_mute(AudioServer.get_bus_index(channel), mute)
		button.text = _label(channel)
		_settings.set_value("mute", channel.replace(" ", "_"), mute)
		if _settings.save(SETTINGS) != OK:
			push_warning("Could not save audio settings.")
		if channel == EFFECTS and not mute:
			play("click"))

func _label(channel: String) -> String:
	return channel + (": Off" if muted(channel) else ": On")

func hurt(kind: String, down: bool) -> void:
	match kind:
		"zombie", "armed_zombie", "armored_zombie":
			play("zombie_down" if down else "zombie", 300)
		"zombie_bear":
			play("zombie_down" if down else "zombie", 300, 0.72)
		"wolf":
			play("wolf", 250)
		"forest_beast", "lake_maw", "river_serpent", "sea_creature":
			play("beast", 280)
		"dijk_locust", "silo_locust", "touch_jumper", "touch_shellback", "touch_spitter", "gift_snapper", "finling":
			play("snap", 180)
		"boss_sevina", "admin_shieldmaiden", "kud_olgra", "masnica_boss", "heemob_boss", "coyote_dolly":
			play("gasp", 400)
		"parrot_ruff_decoy", "ledomat_two_tone_copy", "turtle_snowman":
			play("hit")
		_:
			play("grunt", 400)

func play(cue: String, spacing_ms: int = 80, pitch: float = 1.0) -> void:
	if muted(EFFECTS) or get_child_count() >= 10:
		return
	# Several barrels in one volley can explode on the same frame.
	var now := Time.get_ticks_msec()
	if now - int(_last_sound.get(cue, -spacing_ms)) < spacing_ms:
		return
	_last_sound[cue] = now
	var clips: Array = CLIPS[cue]
	var sound := AudioStreamPlayer.new()
	sound.stream = clips[_rng.randi_range(0, clips.size() - 1)]
	sound.bus = EFFECTS
	sound.pitch_scale = pitch * _rng.randf_range(0.95, 1.05)
	sound.volume_db = _rng.randf_range(-15.0, -13.0) if cue != "click" else -20.0
	add_child(sound)
	sound.finished.connect(sound.queue_free)
	sound.play()
