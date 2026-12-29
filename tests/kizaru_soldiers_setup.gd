class_name KizaruSoldiersSetup

## Story flags for a test that starts on the Lasta over Smokva with the Istrator
## ship on the hook's chain, as in tests/kizaru_inside_smoke.gd.
static func flags() -> void:
	GameState.defeated_persistent_enemies.append(GameState.PASSAGE_FLAG)
	for flag: String in SkoljkaWorld.FLAGS:
		GameState.defeated_persistent_enemies.append(flag)
	for flag: String in [GameState.OTPORNIK_UNLOCK_FLAG, GameState.ROCK_UNLOCK_FLAG, "otpornik_arrival", GameState.DAVOR_TAKEN_FLAG, GameState.SMOKVA_UNLOCK_FLAG,
			"smokva_parrots_beaten", "smokva_donat_joined", GameState.BAVARIN_UNLOCK_FLAG, "bavarin_martin_beaten", GameState.SKAMP_UNLOCK_FLAG,
			"smokva_flight_seen", "smokva_flight_done", "smokva_back_seen", "smokva_kizaru_news", "smokva_kiwi_warning"]:
		GameState.defeated_persistent_enemies.append(flag)
	for step: String in ["invited", "kitchen_met", "kiwis_spotted", "space_battle_won", "raid_started", "square_won", "opto_revealed", "kiwis_fled", "julius_met", "opto_joined", "farewell", "flight_started"]:
		GameState.defeated_persistent_enemies.append(SkampWorld.FLAG_PREFIX + step)
	for flag: String in ["seen", "moving_shield_done", "two_rings_done", "golden_armor_done", "repeat_done", "turtles_hooked", "turtles_done", "hook", "kizaru_ship_beaten"]:
		GameState.defeated_persistent_enemies.append(SmokvaWorld.SKAMP_FLIGHT_PREFIX + flag)
	GameState.defeated_persistent_enemies.append(OptoFighter.TRAINED_FLAG)
	GameState.defeated_persistent_enemies.append(GameState.GLITCH_FLAG_PREFIX + "1")
	GameState.max_health = GameState.GRADUATED_MAX_HEALTH
	GameState.become_brine()
	GameState.restore_health()
