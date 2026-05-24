class_name PlayerSqueezePrevention
extends RefCounted
## Pops the player out when wedged between platforms with insufficient vertical clearance.


static func is_cramped(player: CharacterBody2D) -> bool:
	var half_height := _capsule_half_height(player)
	if half_height <= 0.0:
		return false
	var required := half_height * 2.0 + RunBalance.SQUEEZE_CLEARANCE_BUFFER
	return _measure_vertical_clearance(player, half_height) < required


static func resolve(player: CharacterBody2D) -> void:
	if player == null or not is_instance_valid(player):
		return
	var half_height := _capsule_half_height(player)
	if half_height <= 0.0:
		return
	var required := half_height * 2.0 + RunBalance.SQUEEZE_CLEARANCE_BUFFER
	for _attempt in RunBalance.SQUEEZE_MAX_CORRECTIONS:
		var clearance := _measure_vertical_clearance(player, half_height)
		if clearance >= required:
			return
		var nudge := _pick_nudge_direction(player, half_height)
		player.global_position += nudge
		if nudge.y < 0.0:
			player.velocity.y = minf(player.velocity.y, RunBalance.SQUEEZE_POP_VELOCITY)


static func _capsule_half_height(player: CharacterBody2D) -> float:
	var shape_node := player.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if shape_node == null or shape_node.shape is not CapsuleShape2D:
		return 0.0
	var capsule := shape_node.shape as CapsuleShape2D
	var scale_y := shape_node.scale.y
	return (capsule.height * 0.5 + capsule.radius) * scale_y


static func _measure_vertical_clearance(player: CharacterBody2D, half_height: float) -> float:
	var origin := player.global_position
	var top := origin + Vector2(0.0, -half_height)
	var bottom := origin + Vector2(0.0, half_height)
	var probe := half_height + 48.0
	var up_hit := _raycast(player, top, Vector2.UP, probe)
	var down_hit := _raycast(player, bottom, Vector2.DOWN, probe)
	var up_dist: float = up_hit.get("distance", probe) if not up_hit.is_empty() else probe
	var down_dist: float = down_hit.get("distance", probe) if not down_hit.is_empty() else probe
	return up_dist + down_dist


static func _pick_nudge_direction(player: CharacterBody2D, half_height: float) -> Vector2:
	var origin := player.global_position
	var probe := half_height + 48.0
	var space_up := _ray_distance(player, origin, Vector2.UP, probe)
	var space_down := _ray_distance(player, origin, Vector2.DOWN, probe)
	var nudge := RunBalance.SQUEEZE_NUDGE
	if space_up >= space_down:
		return Vector2(0.0, -nudge)
	return Vector2(0.0, nudge)


static func _ray_distance(player: CharacterBody2D, from: Vector2, direction: Vector2, max_length: float) -> float:
	var hit := _raycast(player, from, direction, max_length)
	if hit.is_empty():
		return max_length
	return hit.get("distance", max_length)


static func _raycast(
	player: CharacterBody2D,
	from: Vector2,
	direction: Vector2,
	max_length: float,
) -> Dictionary:
	var space := player.get_world_2d().direct_space_state
	if space == null:
		return {}
	var query := PhysicsRayQueryParameters2D.create(from, from + direction * max_length)
	query.collision_mask = player.collision_mask
	query.collide_with_areas = false
	query.collide_with_bodies = true
	query.exclude = [player.get_rid()]
	return space.intersect_ray(query)
