class_name ScreenShake
extends Camera2D

var _shake_time_left: float = 0.0
var _shake_strength: float = 0.0


func shake(strength: float, duration: float = 0.12) -> void:
	_shake_strength = maxf(_shake_strength, strength)
	_shake_time_left = maxf(_shake_time_left, duration)


func _process(delta: float) -> void:
	if _shake_time_left <= 0.0:
		offset = Vector2.ZERO
		return
	_shake_time_left -= delta
	var falloff: float = clampf(_shake_time_left / 0.12, 0.0, 1.0)
	offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * _shake_strength * falloff
	if _shake_time_left <= 0.0:
		_shake_strength = 0.0
		offset = Vector2.ZERO
