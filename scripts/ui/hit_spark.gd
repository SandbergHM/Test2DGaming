class_name HitSpark
extends Node2D
## Tiny burst at bolt impact — a few short lines, gone in ~3 frames.

const LIFETIME := 0.09
const LINE_COUNT := 4

var _elapsed: float = 0.0
var _rays: PackedVector2Array = PackedVector2Array()


static func spawn(world_position: Vector2) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	var parent: Node = tree.get_first_node_in_group("combat_room")
	if parent == null:
		parent = tree.current_scene
	if parent == null:
		return
	var spark := HitSpark.new()
	for _i in LINE_COUNT:
		var angle: float = randf() * TAU
		var length: float = randf_range(5.0, 11.0)
		spark._rays.append(Vector2.RIGHT.rotated(angle) * length)
	parent.add_child(spark)
	spark.global_position = world_position


func _ready() -> void:
	top_level = true
	z_index = 31


func _process(delta: float) -> void:
	_elapsed += delta
	modulate.a = 1.0 - clampf(_elapsed / LIFETIME, 0.0, 1.0)
	queue_redraw()
	if _elapsed >= LIFETIME:
		queue_free()


func _draw() -> void:
	var color := Color(0.75, 0.92, 1.0, modulate.a)
	for ray: Vector2 in _rays:
		draw_line(Vector2.ZERO, ray, color, 2.0)
