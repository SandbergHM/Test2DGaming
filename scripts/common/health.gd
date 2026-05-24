class_name Health
extends Node

## Emitted when health reaches zero.
signal died
## Emitted after any change to current or max health.
signal health_changed(current: int, maximum: int)
## Emitted with the damage amount actually applied.
signal damaged(amount: int)

@export var max_health: int = 100

var current_health: int = 0


func _ready() -> void:
	reset_to_max(max_health)


func reset_to_max(new_max: int = -1) -> void:
	if new_max > 0:
		max_health = new_max
	current_health = max_health
	health_changed.emit(current_health, max_health)


func set_max_health(new_max: int) -> void:
	max_health = new_max
	current_health = mini(current_health, max_health)
	health_changed.emit(current_health, max_health)


func heal(amount: int) -> void:
	if current_health <= 0:
		return
	current_health = mini(current_health + amount, max_health)
	health_changed.emit(current_health, max_health)


func take_damage(amount: int) -> void:
	if current_health <= 0 or amount <= 0:
		return
	var applied: int = mini(amount, current_health)
	current_health -= applied
	health_changed.emit(current_health, max_health)
	damaged.emit(applied)
	if current_health <= 0:
		died.emit()
