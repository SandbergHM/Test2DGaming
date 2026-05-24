class_name SpellGrapple
extends Node2D
## Fires a short-range hook along aim; pulls the caster to the first world surface hit.

@export var max_range: float = 420.0
@export var pull_speed: float = 620.0
@export var cast_cooldown: float = 0.55

const WORLD_COLLISION_MASK := 1


func try_fire(direction: Vector2) -> bool:
	if direction.is_zero_approx():
		return false
	var player := get_tree().get_first_node_in_group("player") as CharacterBody2D
	if player == null or not player.has_method("begin_grapple"):
		return false
	if player.is_grappling():
		return false
	var hit := _raycast_world(global_position, direction.normalized())
	if hit.is_empty():
		return false
	var anchor: Vector2 = hit.position
	var offset := anchor - global_position
	if offset.length_squared() < 36.0:
		return false
	return player.begin_grapple(anchor, pull_speed)


func _raycast_world(from: Vector2, direction: Vector2) -> Dictionary:
	var space := get_world_2d().direct_space_state
	if space == null:
		return {}
	var query := PhysicsRayQueryParameters2D.create(from, from + direction * max_range)
	query.collide_with_areas = false
	query.collide_with_bodies = true
	query.collision_mask = WORLD_COLLISION_MASK
	query.hit_from_inside = false
	return space.intersect_ray(query)
