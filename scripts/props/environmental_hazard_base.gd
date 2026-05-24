class_name EnvironmentalHazardBase
extends Area2D
## Shared hazard logic. Place `pit_hazard.tscn` or `spike_hazard.tscn` directly in layout scenes.

const PLAYER_HIT_COOLDOWN := 1.1

var _player_cooldown: float = 0.0


func _ready() -> void:
	add_to_group("environmental_hazard")
	collision_layer = 0
	collision_mask = 6
	monitoring = true
	monitorable = false
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	_player_cooldown = maxf(_player_cooldown - delta, 0.0)
	if _uses_overlap_poll():
		for body in get_overlapping_bodies():
			_apply_to_body(body)


func _uses_overlap_poll() -> bool:
	return false


func _player_damage_amount() -> int:
	return 0


func _on_body_entered(body: Node2D) -> void:
	_apply_to_body(body)


func _apply_to_body(body: Node2D) -> void:
	if body.is_in_group("player"):
		_damage_player(body)
	elif body.is_in_group("enemy") and body.has_method("kill_from_environment"):
		body.kill_from_environment()
	elif body.is_in_group("crate") and body.has_method("take_damage"):
		body.take_damage(9999)


func _damage_player(player: CharacterBody2D) -> void:
	if _player_cooldown > 0.0:
		return
	if not player.has_method("take_damage"):
		return
	player.take_damage(_player_damage_amount())
	_player_cooldown = PLAYER_HIT_COOLDOWN
