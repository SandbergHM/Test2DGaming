class_name DamageNumber
extends Node2D
## Short-lived world-space damage popup.

enum Style { NORMAL, BRITTLE, CHAIN, CRIT }

const LIFETIME := 0.75
const LIFETIME_CRIT := 0.95
const RISE_SPEED := 52.0
const RISE_SPEED_CRIT := 62.0
const FONT_SIZE := 14
const FONT_SIZE_EMPHASIS := 15
const FONT_SIZE_CRIT := 24
const CRIT_LABEL := "CRIT!"
const CRIT_LABEL_SIZE := 13
const CRIT_LABEL_GAP := 5.0

var _amount: int = 0
var _style: Style = Style.NORMAL
var _elapsed: float = 0.0
var _drift_x: float = 0.0


static func spawn(
	world_position: Vector2,
	amount: int,
	style: Style = Style.NORMAL,
) -> void:
	if amount <= 0:
		return
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	var parent: Node = tree.get_first_node_in_group("combat_room")
	if parent == null:
		parent = tree.current_scene
	if parent == null:
		return
	var popup := DamageNumber.new()
	popup._amount = amount
	popup._style = style
	popup._drift_x = randf_range(-14.0, 14.0)
	parent.add_child(popup)
	popup.global_position = world_position + Vector2(randf_range(-6.0, 6.0), -20.0)


func _ready() -> void:
	top_level = true
	z_index = 32


func _get_lifetime() -> float:
	return LIFETIME_CRIT if _style == Style.CRIT else LIFETIME


func _process(delta: float) -> void:
	_elapsed += delta
	var rise := RISE_SPEED_CRIT if _style == Style.CRIT else RISE_SPEED
	global_position += Vector2(_drift_x, -rise) * delta
	var lifetime := _get_lifetime()
	modulate.a = 1.0 - clampf(_elapsed / lifetime, 0.0, 1.0)
	if _style == Style.CRIT:
		var pop_t: float = clampf(_elapsed / 0.14, 0.0, 1.0)
		scale = Vector2.ONE * lerpf(1.4, 1.0, pop_t)
	queue_redraw()
	if _elapsed >= lifetime:
		queue_free()


func _get_colors() -> Dictionary:
	var alpha: float = modulate.a
	match _style:
		Style.CRIT:
			return {
				"fill": Color(1.0, 0.32, 0.38, alpha),
				"outline": Color(0.25, 0.02, 0.05, alpha * 0.95),
			}
		Style.BRITTLE:
			return {
				"fill": Color(1.0, 0.58, 0.18, alpha),
				"outline": Color(0.2, 0.08, 0.02, alpha * 0.95),
			}
		Style.CHAIN:
			return {
				"fill": Color(0.95, 0.98, 1.0, alpha),
				"outline": Color(0.35, 0.5, 0.75, alpha * 0.95),
			}
		_:
			return {
				"fill": Color(1.0, 0.93, 0.55, alpha),
				"outline": Color(0.12, 0.06, 0.06, alpha * 0.95),
			}


func _draw_outlined_text(
	font: Font,
	pos: Vector2,
	text: String,
	font_size: int,
	fill: Color,
	outline: Color,
) -> void:
	for offset: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		draw_string(font, pos + offset, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, outline)
	draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, fill)


func _draw() -> void:
	var text := str(_amount)
	var font: Font = ThemeDB.fallback_font
	var font_size: int = FONT_SIZE
	match _style:
		Style.CRIT:
			font_size = FONT_SIZE_CRIT
		Style.BRITTLE, Style.CHAIN:
			font_size = FONT_SIZE_EMPHASIS
	var size: Vector2 = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var pos := Vector2(-size.x * 0.5, size.y * 0.2)
	var colors: Dictionary = _get_colors()
	var fill: Color = colors["fill"]
	var outline: Color = colors["outline"]
	if _style == Style.CRIT:
		var label_fill := Color(1.0, 0.92, 0.35, fill.a)
		var label_outline := Color(0.35, 0.05, 0.08, outline.a)
		var label_size: Vector2 = font.get_string_size(
			CRIT_LABEL, HORIZONTAL_ALIGNMENT_LEFT, -1, CRIT_LABEL_SIZE,
		)
		var label_pos := Vector2(-label_size.x * 0.5, pos.y - label_size.y - CRIT_LABEL_GAP)
		_draw_outlined_text(font, label_pos, CRIT_LABEL, CRIT_LABEL_SIZE, label_fill, label_outline)
	_draw_outlined_text(font, pos, text, font_size, fill, outline)
