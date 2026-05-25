class_name SpellGravityWell
extends Area2D
## Pulls physics bodies toward the center for a short duration.

@export var pull_strength: float = 280.0
@export var duration: float = 2.5
@export var damage_per_second: int = 4

var _time_left: float
var is_hookwell_relic: bool = false


func _ready() -> void:
	_time_left = duration
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	monitoring = true
	monitorable = true


func launch(_direction: Vector2) -> void:
	pass


func _physics_process(delta: float) -> void:
	_time_left -= delta
	if _time_left <= 0.0:
		_expire()
		return
	for body in get_overlapping_bodies():
		if body is RigidBody2D:
			var rigid_body: RigidBody2D = body as RigidBody2D
			if rigid_body.is_in_group("player"):
				continue
			var pull: Vector2 = (global_position - rigid_body.global_position).normalized()
			rigid_body.apply_central_force(pull * pull_strength * rigid_body.mass)


func _expire() -> void:
	RelicEffects.on_well_expired(self)
	queue_free()


func _on_body_entered(body: Node2D) -> void:
	if body.has_method("take_damage"):
		body.set_meta("gravity_well_ticks", 0.0)


func _on_body_exited(body: Node2D) -> void:
	if body.has_meta("gravity_well_ticks"):
		body.remove_meta("gravity_well_ticks")


func _process(delta: float) -> void:
	for body in get_overlapping_bodies():
		if not body.has_method("take_damage"):
			continue
		if body.is_in_group("crate"):
			body.take_damage(damage_per_second)
			continue
		var ticks: float = body.get_meta("gravity_well_ticks", 0.0)
		ticks += delta
		if ticks >= 1.0:
			var brittle_mult: float = RelicEffects.get_brittle_damage_multiplier(body)
			var hit_dir := CombatDamage.hit_direction_from_source(global_position, body)
			CombatDamage.apply_to(body, damage_per_second, brittle_mult, false, hit_dir)
			RelicEffects.on_well_tick_enemy(body)
			ticks = 0.0
		body.set_meta("gravity_well_ticks", ticks)
