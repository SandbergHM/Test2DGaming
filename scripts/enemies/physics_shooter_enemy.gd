class_name PhysicsShooterEnemy
extends PhysicsEnemy

const EnemyProjectileScene := preload("res://scripts/enemies/enemy_projectile.gd")

enum ShootState { MOVE, WINDUP }

var _shoot_state: ShootState = ShootState.MOVE
var _shoot_cooldown: float = 1.0
var _shoot_windup_timer: float = 0.0
var _aim_direction: Vector2 = Vector2.RIGHT
var _aim_line: Line2D


func _physics_process(delta: float) -> void:
	_update_hit_flash(delta)
	if _definition == null:
		return
	_contact_cooldown = maxf(_contact_cooldown - delta, 0.0)
	_try_contact_damage_player()
	var player := _get_player()
	if player == null:
		return
	var offset: Vector2 = player.global_position - global_position
	var distance: float = offset.length()
	if distance > _definition.aggro_range:
		_cancel_shoot_windup()
		return
	var direction: Vector2 = offset / maxf(distance, 1.0)
	_shoot_cooldown = maxf(_shoot_cooldown - delta, 0.0)
	match _shoot_state:
		ShootState.WINDUP:
			_shooter_windup(delta, direction)
		_:
			_shooter_move(delta, direction, distance)


func _shooter_move(delta: float, direction: Vector2, distance: float) -> void:
	if (
		_shoot_cooldown <= 0.0
		and distance >= _definition.shoot_min_range
		and distance <= _definition.shoot_max_range
	):
		_begin_shoot_windup(direction)
		return
	if distance < _definition.shoot_min_range:
		apply_central_force(-direction * _definition.chase_force * mass * 0.9 * RunManager.get_room_enemy_force_mult())
	elif distance > _definition.shoot_max_range:
		_apply_chase(direction * 0.75)
	else:
		linear_velocity *= 0.92


func _begin_shoot_windup(direction: Vector2) -> void:
	_shoot_state = ShootState.WINDUP
	_shoot_windup_timer = _definition.shoot_windup
	_aim_direction = direction
	linear_velocity *= 0.25
	_ensure_aim_line()
	_aim_line.visible = true
	_aim_line.rotation = direction.angle()


func _cancel_shoot_windup() -> void:
	if _shoot_state != ShootState.WINDUP:
		return
	_shoot_state = ShootState.MOVE
	if _aim_line:
		_aim_line.visible = false


func _shooter_windup(delta: float, direction: Vector2) -> void:
	_shoot_windup_timer -= delta
	_aim_direction = direction
	linear_velocity *= 0.8
	if _aim_line:
		_aim_line.rotation = direction.angle()
		var pulse: float = 1.0 + 0.4 * (1.0 - _shoot_windup_timer / maxf(_definition.shoot_windup, 0.01))
		_aim_line.default_color = Color(1.0, 0.3 + 0.4 * pulse, 0.15, 0.9)
		_aim_line.scale = Vector2(pulse, 1.0)
	if _shoot_windup_timer <= 0.0:
		_fire_projectile()
		_shoot_state = ShootState.MOVE
		_shoot_cooldown = _definition.shoot_cooldown
		if _aim_line:
			_aim_line.visible = false


func _fire_projectile() -> void:
	var spawn_offset := _aim_direction * 22.0
	EnemyProjectileScene.spawn(
		global_position + spawn_offset,
		_aim_direction,
		_definition.shoot_projectile_speed,
		_definition.shoot_damage,
	)
	GameAudio.play_cast()


func _ensure_aim_line() -> void:
	if _aim_line:
		return
	_aim_line = Line2D.new()
	_aim_line.name = "ShootTelegraph"
	_aim_line.width = 2.5
	_aim_line.default_color = Color(1.0, 0.45, 0.15, 0.85)
	_aim_line.points = PackedVector2Array([Vector2.ZERO, Vector2(48, 0)])
	_aim_line.visible = false
	add_child(_aim_line)
