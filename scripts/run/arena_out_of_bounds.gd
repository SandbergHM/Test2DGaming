class_name ArenaOutOfBounds
extends Node
## Punishes the player and kills enemies that leave the playable arena (void below or past walls).

var _spawn: Marker2D
var _enemies: Node2D
var _player_cooldown: float = 0.0


func configure(spawn: Marker2D, enemies: Node2D) -> void:
	_spawn = spawn
	_enemies = enemies


func _physics_process(delta: float) -> void:
	if _spawn == null:
		return
	_player_cooldown = maxf(_player_cooldown - delta, 0.0)
	_check_player()
	_check_enemies()


func _check_player() -> void:
	if _player_cooldown > 0.0:
		return
	var player := get_tree().get_first_node_in_group("player") as CharacterBody2D
	if player == null or not is_instance_valid(player):
		return
	if not _is_outside_arena(player.global_position):
		return
	_respawn_player(player)
	_player_cooldown = RunBalance.ARENA_FALL_RESPAWN_COOLDOWN


func _check_enemies() -> void:
	if _enemies == null:
		return
	for child in _enemies.get_children():
		if child is PhysicsEnemy and is_instance_valid(child):
			var enemy := child as PhysicsEnemy
			if enemy.health.current_health <= 0:
				continue
			if _is_outside_arena(enemy.global_position):
				enemy.kill_from_environment()


func _is_outside_arena(pos: Vector2) -> bool:
	if pos.y > RunBalance.ARENA_FALL_OUT_Y:
		return true
	return pos.x < RunBalance.ARENA_FALL_X_MIN or pos.x > RunBalance.ARENA_FALL_X_MAX


func _respawn_player(player: CharacterBody2D) -> void:
	var health: Health = player.get_node("Health") as Health
	if health.current_health <= 0:
		return
	var applied := mini(
		RunBalance.ARENA_FALL_DAMAGE,
		maxi(health.current_health - RunBalance.ARENA_FALL_MIN_HP, 0)
	)
	if applied > 0:
		health.take_damage(applied)
	player.global_position = _spawn.global_position
	player.velocity = Vector2.ZERO
