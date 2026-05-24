class_name PitHazard
extends EnvironmentalHazardBase
## Instant-kill zone for enemies/crates; damages the player. Resize `CollisionShape2D` in the editor.


func _player_damage_amount() -> int:
	return 35


func _uses_overlap_poll() -> bool:
	return true
