class_name SpikeHazard
extends EnvironmentalHazardBase
## Damages the player; kills enemies/crates on contact. Resize `CollisionShape2D` in the editor.


func _player_damage_amount() -> int:
	return 14
