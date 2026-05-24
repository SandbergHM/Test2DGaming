class_name DamageHealthBar
extends Node2D
## World-space HP bar — visible only while current health is below max.

@export var bar_width: float = 30.0
@export var bar_height: float = 5.0
@export var y_offset: float = -22.0

@export var background_color: Color = Color(0.12, 0.12, 0.14, 0.9)
@export var fill_color: Color = Color(0.88, 0.22, 0.28, 1.0)
@export var border_color: Color = Color(0.05, 0.05, 0.06, 1.0)

var _health: Health
var _owner_body: Node2D


func _ready() -> void:
	top_level = true
	_owner_body = get_parent() as Node2D
	_health = _find_health()
	if _health == null:
		push_warning("DamageHealthBar: no Health node found on parent.")
		return
	_health.health_changed.connect(_on_health_changed)
	_update_visibility(_health.current_health, _health.max_health)
	_sync_transform()


func _process(_delta: float) -> void:
	if _owner_body and is_instance_valid(_owner_body):
		_sync_transform()


func _sync_transform() -> void:
	global_position = _owner_body.global_position + Vector2(0.0, y_offset)
	global_rotation = 0.0


func _find_health() -> Health:
	if _owner_body == null:
		return null
	if _owner_body.has_node("Health"):
		return _owner_body.get_node("Health") as Health
	return null


func _on_health_changed(current: int, maximum: int) -> void:
	_update_visibility(current, maximum)
	queue_redraw()


func _update_visibility(current: int, maximum: int) -> void:
	visible = current < maximum and current > 0


func _draw() -> void:
	if _health == null or not visible:
		return
	var ratio: float = float(_health.current_health) / float(maxi(_health.max_health, 1))
	var origin := Vector2(-bar_width * 0.5, -bar_height * 0.5)
	draw_rect(Rect2(origin, Vector2(bar_width, bar_height)), border_color)
	var inner_pos := origin + Vector2(1.0, 1.0)
	var inner_size := Vector2(bar_width - 2.0, bar_height - 2.0)
	draw_rect(Rect2(inner_pos, inner_size), background_color)
	draw_rect(Rect2(inner_pos, Vector2(inner_size.x * ratio, inner_size.y)), fill_color)
