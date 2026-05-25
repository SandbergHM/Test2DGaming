class_name SpellForceBurst
extends Node2D
## Radial knockback burst after a short wind-up (lets physics settle before the query).

@export var radius: float = 120.0
@export var impulse_strength: float = 650.0
@export var damage: int = 8
@export var detonate_delay: float = 0.14

var _detonated: bool = false
var _telegraph: Polygon2D
var _telegraph_elapsed: float = 0.0


func launch(direction: Vector2) -> void:
	_telegraph_elapsed = 0.0
	if not direction.is_zero_approx():
		rotation = direction.angle()
	_spawn_telegraph()
	var timer := get_tree().create_timer(detonate_delay)
	timer.timeout.connect(_detonate)


func _spawn_telegraph() -> void:
	_telegraph = Polygon2D.new()
	_telegraph.color = Color(0.95, 0.55, 0.2, 0.35)
	var points: PackedVector2Array = []
	for i in 16:
		var angle := TAU * float(i) / 16.0
		points.append(Vector2.RIGHT.rotated(angle) * radius * 0.35)
	_telegraph.polygon = points
	add_child(_telegraph)


func _process(delta: float) -> void:
	if _telegraph == null or _detonated:
		return
	_telegraph_elapsed += delta
	var t: float = clampf(_telegraph_elapsed / detonate_delay, 0.0, 1.0)
	_telegraph.scale = Vector2.ONE * lerpf(0.35, 1.0, t)
	_telegraph.color.a = lerpf(0.35, 0.55, t)


func _detonate() -> void:
	if _detonated:
		return
	_detonated = true
	if _telegraph:
		_telegraph.queue_free()
		_telegraph = null
	# Wait one physics frame so positions and collisions are stable.
	call_deferred("_apply_burst_and_finish")


func _apply_burst_and_finish() -> void:
	_apply_burst(global_position)
	RelicEffects.on_burst_cast(self)
	queue_free()


func _apply_burst(center: Vector2) -> void:
	var space := get_world_2d().direct_space_state
	if space == null:
		return
	var shape := CircleShape2D.new()
	shape.radius = radius
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.transform = Transform2D(0.0, center)
	query.collide_with_areas = false
	query.collide_with_bodies = true
	for result in space.intersect_shape(query, 32):
		var collider: Object = result.collider
		if collider is Node and (collider as Node).is_in_group("player"):
			continue
		var hit_dir := Vector2.UP
		if collider is Node2D:
			hit_dir = CombatDamage.hit_direction_from_source(center, collider as Node2D)
		if collider is RigidBody2D:
			var body: RigidBody2D = collider as RigidBody2D
			body.apply_impulse(hit_dir * impulse_strength, center - body.global_position)
		if collider.is_in_group("enemy") and collider.has_method("take_damage"):
			var target := collider as Node2D
			var brittle_mult: float = RelicEffects.get_brittle_damage_multiplier(target)
			CombatDamage.apply_to(collider, damage, brittle_mult, false, hit_dir)
			RelicEffects.on_burst_hit_enemy(collider)
		elif collider.is_in_group("crate") and collider.has_method("take_damage"):
			var crate_damage: int = maxi(1, int(float(damage) * 0.75))
			collider.take_damage(crate_damage)
