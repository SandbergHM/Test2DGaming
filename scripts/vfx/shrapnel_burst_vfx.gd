class_name ShrapnelBurstVfx
extends Node2D
## Brief visual for Shrapnel Core — radiating lines that expand and fade.

const LIFETIME := 0.22
const RAY_COUNT := 8
const MAX_LENGTH := 56.0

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
	var vfx := ShrapnelBurstVfx.new()
	for _i in RAY_COUNT:
		var angle: float = TAU * float(_i) / float(RAY_COUNT) + randf_range(-0.08, 0.08)
		vfx._rays.append(Vector2.RIGHT.rotated(angle))
	parent.add_child(vfx)
	vfx.global_position = world_position


func _ready() -> void:
	top_level = true
	z_index = 30


func _process(delta: float) -> void:
	_elapsed += delta
	modulate.a = 1.0 - clampf(_elapsed / LIFETIME, 0.0, 1.0)
	queue_redraw()
	if _elapsed >= LIFETIME:
		queue_free()


func _draw() -> void:
	var t: float = clampf(_elapsed / LIFETIME, 0.0, 1.0)
	var length: float = lerpf(18.0, MAX_LENGTH, t)
	var core := Color(1.0, 0.72, 0.25, modulate.a * 0.9)
	var tip := Color(1.0, 0.45, 0.12, modulate.a * 0.35)
	for dir: Vector2 in _rays:
		var end: Vector2 = dir * length
		draw_line(Vector2.ZERO, end, tip, 2.0)
		draw_line(Vector2.ZERO, end * 0.55, core, 3.5)
