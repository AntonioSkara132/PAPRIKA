class_name SokolEnemy
extends Enemy

## One of the Sokoli, Julius's elite four, in a fight he does not finish.
## When a hit would take him to escape_share of his health or below, he stops
## there instead, `escaped` is emitted and he stands still; AmbarWorld then
## plays his escape and ends the fight. He comes back later in the ballroom.
## An escape_share of 0 lets him be beaten as usual.

signal escaped

const ESCAPE_SHARE := 1.0 / 3.0
## The name label sits over a 36-pixel sprite.
const LABEL_Y := -46.0
const SHOUT_COLOR := Color("ffe680")

var escape_share := ESCAPE_SHARE
var has_escaped := false
var _shout: Label

func configure(kind: String, texture_path: String, position_in_world: Vector2, stable_id: String) -> void:
	super.configure(kind, texture_path, position_in_world, stable_id)
	_label.position.y = LABEL_Y

## The health he runs off at.
func escape_health() -> int:
	return ceili(max_health * escape_share)

func take_damage(amount: int, source_position: Vector2 = Vector2.ZERO) -> void:
	if health <= 0 or has_escaped:
		return
	var applied := GameData.armored_damage(amount, int(definition.get("armor", 0)))
	if escape_share > 0.0 and applied > 0 and health - applied <= escape_health():
		health = escape_health()
		_label.visible = true
		_label.text = "%s  Lv.%d  %d/%d" % [_display_name(), int(definition.get("level", 1)), health, max_health]
		has_escaped = true
		velocity = Vector2.ZERO
		state = State.IDLE
		_attack_target = null
		_sprite.modulate = _base_modulate()
		escaped.emit()
		return
	super.take_damage(amount, source_position)

func _physics_process(delta: float) -> void:
	if has_escaped:
		velocity = Vector2.ZERO
		return
	super._physics_process(delta)

## Gives `amount` health back to `ally` (any Enemy), up to its whole health.
static func heal(ally: Enemy, amount: int) -> void:
	if not is_instance_valid(ally) or ally.health <= 0:
		return
	ally.health = mini(ally.max_health, ally.health + amount)
	if ally._label != null:
		ally._label.text = "%s  Lv.%d  %d/%d" % [ally._display_name(), int(ally.definition.get("level", 1)), ally.health, ally.max_health]
	if ally._sprite != null:
		ally._sprite.modulate = Color(0.6, 1.0, 0.6)
		ally.create_tween().tween_property(ally._sprite, "modulate", ally._base_modulate(), 0.4)

## A few words over his head that float up and fade.
func shout(text: String) -> void:
	if is_instance_valid(_shout):
		_shout.queue_free()
	_shout = Label.new()
	_shout.text = text
	_shout.position = Vector2(-60, LABEL_Y - 12)
	_shout.size = Vector2(120, 14)
	_shout.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_shout.add_theme_font_size_override("font_size", 8)
	_shout.add_theme_color_override("font_color", SHOUT_COLOR)
	_shout.add_theme_color_override("font_shadow_color", Color("1c1730"))
	_shout.add_theme_constant_override("shadow_offset_x", 1)
	_shout.add_theme_constant_override("shadow_offset_y", 1)
	add_child(_shout)
	var tween := _shout.create_tween()
	tween.tween_property(_shout, "position:y", LABEL_Y - 22, 1.4)
	tween.parallel().tween_property(_shout, "modulate:a", 0.0, 1.4).set_delay(0.6)
	tween.tween_callback(_shout.queue_free)

func _teams() -> ArenaTeams:
	var world := get_tree().get_first_node_in_group("game_world") if is_inside_tree() else null
	var teams = world.get("teams") if world != null else null
	if teams is ArenaTeams and is_instance_valid(teams) and not (teams as ArenaTeams).entry_of(self).is_empty():
		return teams
	return null

## The standing fighters of his own team, himself left out.
func _allies() -> Array[Enemy]:
	var out: Array[Enemy] = []
	var teams := _teams()
	if teams == null:
		return out
	var team := teams.team_of(self)
	for entry in teams.fighters:
		var node: Node = entry["node"]
		if node == self or int(entry["team"]) != team or not node is Enemy or not is_instance_valid(node):
			continue
		if (node as Enemy).health > 0 and not node.is_queued_for_deletion():
			out.append(node as Enemy)
	return out

## The standing fighters of the other team.
func _hostiles() -> Array[Node2D]:
	var teams := _teams()
	return SmokvaBrawler._hostiles_of(get_tree(), teams, teams.team_of(self) if teams != null else -1)
