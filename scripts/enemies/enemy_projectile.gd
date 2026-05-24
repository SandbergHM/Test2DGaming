class_name EnemyProjectile
extends Area2D

const LIFETIME := 3.5

var _velocity: Vector2 = Vector2.ZERO
var _damage: int = 8


static func spawn(from: Vector2, direction: Vector2, speed: float, damage: int) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	var parent: Node = tree.get_first_node_in_group("combat_room")
	if parent == null:
		parent = tree.current_scene
	if parent == null:
		return
	var projectile := EnemyProjectile.new()
	projectile._velocity = direction.normalized() * speed
	projectile._damage = damage
	parent.add_child(projectile)
	projectile.global_position = from


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	monitoring = true
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 6.0
	shape.shape = circle
	add_child(shape)
	body_entered.connect(_on_body_entered)
	get_tree().create_timer(LIFETIME).timeout.connect(queue_free)


func _physics_process(delta: float) -> void:
	global_position += _velocity * delta
	queue_redraw()


func _draw() -> void:
	draw_circle(Vector2.ZERO, 5.0, Color(1.0, 0.35, 0.2, 0.95))


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player") and body.has_method("take_damage"):
		body.take_damage(_damage)
		queue_free()
