class_name PhysicsShielderEnemy
extends PhysicsEnemy

var _shield_visual: Polygon2D


func configure(definition: EnemyDefinition, max_health: int) -> void:
	super.configure(definition, max_health)
	_ensure_shield_visual()


func _ensure_shield_visual() -> void:
	if _shield_visual:
		return
	_shield_visual = Polygon2D.new()
	_shield_visual.name = "ShieldPlate"
	_shield_visual.color = Color(0.55, 0.75, 0.95, 0.75)
	_shield_visual.polygon = PackedVector2Array([
		Vector2(8, -18), Vector2(28, -14), Vector2(30, 0), Vector2(28, 14), Vector2(8, 18),
	])
	_shield_visual.position = Vector2(10, 0)
	_shield_visual.scale = Vector2.ONE * _definition.visual_scale
	add_child(_shield_visual)


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	_orient_shield()


func _orient_shield() -> void:
	var player := _get_player()
	if player == null or _shield_visual == null:
		return
	var direction: Vector2 = (player.global_position - global_position).normalized()
	_shield_visual.rotation = direction.angle()
	visual.rotation = direction.angle()


func take_damage(
	amount: int,
	popup_style: DamageNumber.Style = DamageNumber.Style.NORMAL,
	is_critical: bool = false,
	hit_direction: Vector2 = Vector2.ZERO,
) -> void:
	var adjusted := amount
	if _definition.frontal_damage_reduction > 0.0 and not hit_direction.is_zero_approx():
		var player := _get_player()
		if player != null:
			var face: Vector2 = (player.global_position - global_position).normalized()
			var incoming: Vector2 = -hit_direction.normalized()
			var half_arc: float = deg_to_rad(_definition.frontal_arc_degrees * 0.5)
			if face.dot(incoming) >= cos(half_arc):
				adjusted = maxi(
					1,
					int(float(amount) * (1.0 - _definition.frontal_damage_reduction)),
				)
	super.take_damage(adjusted, popup_style, is_critical, hit_direction)
